--!strict
-- MapEventService: dueño del evento de cada mapa (campo `event` de Maps): apagón, marea, niebla o viento.
-- Escoge el momento durante la ronda, avisa EVENT_WARNING segundos antes, lo corre y deja todo
-- como estaba: al terminar, si la ronda acaba a la mitad o si se cambia de mapa.
-- El evento vive en 3 atributos de ReplicatedStorage (MapEvent, MapEventStartsAt y
-- MapEventEndsAt); con ellos cada cliente dibuja la luz, el agua y los avisos.
-- Ningún evento convierte a nadie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local MapEventRules = require(ReplicatedStorage.Shared.MapEventRules)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Pieces = require(ReplicatedStorage.Shared.Pieces)
local TideRules = require(ReplicatedStorage.Shared.TideRules)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local DoorService = require(script.Parent.DoorService)
local MapService = require(script.Parent.MapService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local RoundStatsService = require(script.Parent.RoundStatsService)
local SprintService = require(script.Parent.SprintService)

local GUARD_INTERVAL = 0.25 -- cada cuánto se revisa quién está en el agua (segundos)

local rng = Random.new()
local runner: thread? = nil -- hilo que espera y corre los eventos (nil = no hay)
local running = false -- hay un evento anunciado o en marcha
local roundKey = "" -- mapa de la ronda en marcha ("" = sin ronda)
local wetSince: { [Player]: number } = {} -- desde cuándo está en el agua (os.clock)

local MapEventService = {}

-- Superficies de agua del mapa puesto que suben con la marea.
local function tidePlates(): { TideRules.Plate }
	local plates: { TideRules.Plate } = {}
	for _, part in Pieces.inMap(Pieces.TAGS.TIDE_WATER) do
		if part:IsA("BasePart") then
			local low = Pieces.number(part, "LowY", 0)
			local plate =
				TideRules.plate(part.CFrame, part.Size, low, Pieces.number(part, "HighY", low))
			if plate.rise > 0 then
				table.insert(plates, plate)
			end
		end
	end
	return plates
end

-- Evento del mapa puesto, solo si el modelo trae las piezas que necesita.
local function currentEvent(): MapEventRules.EventInfo?
	local info = Maps.get(MapService.getCurrentId())
	local event = info and info.event
	if not event then
		return nil
	end
	local ready: boolean
	if event.kind == "Tide" then
		ready = #tidePlates() > 0
	elseif event.kind == "Fog" then
		ready = true -- la niebla no necesita piezas
	elseif event.kind == "Wind" then
		ready = #Pieces.inMap(Pieces.TAGS.WIND_ZONE) > 0
	else
		ready = #Pieces.inMap(Pieces.TAGS.EVENT_LIGHT) > 0
			or DoorService.hasGroup(Pieces.EVENT_GROUP)
	end
	return if ready then event else nil
end

-- Saca del agua a quien lleva TIDE_GRACE segundos dentro. Normalmente su cliente ya lo regresó a
-- piso firme (FallReturnController); esto es para quien no lo haga.
local function guardTide(plates: { TideRules.Plate }, startsAt: number, endsAt: number)
	local level = TideRules.level(Workspace:GetServerTimeNow(), startsAt, endsAt, Config.TIDE_RAMP)
	for _, player in Players:GetPlayers() do
		local parts = CharacterQuery.getAlive(player)
		local state = PlayerStateService.get(player)
		local wet = false
		-- Al que está en un agarre no se le mueve: se espera a que lo suelten.
		if parts and state ~= "Agarrando" and state ~= "Atrapado" then
			for _, plate in plates do
				wet = wet or TideRules.touches(plate, level, parts.root.Position)
			end
		end
		if not wet then
			wetSince[player] = nil
			continue
		end
		local since = wetSince[player] or os.clock()
		wetSince[player] = since
		if os.clock() - since >= Config.TIDE_GRACE then
			wetSince[player] = nil
			MapService.teleportToMap(player, nil, function(position: Vector3): boolean
				local standing = position + Vector3.new(0, Config.SPAWN_HEIGHT_OFFSET, 0)
				return not TideRules.isDry(plates, 1, standing)
			end)
			RoundStatsService.forgetPosition(player)
		end
	end
end

-- Susto del apagón: a todos los que están en el mapa se les va la energía una vez.
local function scare()
	for _, player in Players:GetPlayers() do
		local parts = CharacterQuery.getAlive(player)
		if parts and parts.root.Position.Z < Config.LOBBY_MIN_Z then
			SprintService.exhaust(player, Config.BLACKOUT_EXHAUST_TIME)
		end
	end
end

-- ÚNICO final de un evento. Se puede llamar aunque no haya ninguno.
local function finishEvent()
	if not running then
		return
	end
	running = false
	table.clear(wetSince)
	ReplicatedStorage:SetAttribute(Attributes.MAP_EVENT, "")
	DoorService.closeGroup(Pieces.EVENT_GROUP)
end

-- Aviso, evento y limpieza. Espera hasta que termina.
local function playEvent(event: MapEventRules.EventInfo)
	running = true
	local startsAt = Workspace:GetServerTimeNow() + Config.EVENT_WARNING
	local endsAt = startsAt + event.duration
	-- El nombre va al final: el cliente reacciona a él y ya debe tener las horas.
	ReplicatedStorage:SetAttribute(Attributes.MAP_EVENT_STARTS_AT, startsAt)
	ReplicatedStorage:SetAttribute(Attributes.MAP_EVENT_ENDS_AT, endsAt)
	ReplicatedStorage:SetAttribute(Attributes.MAP_EVENT, event.kind)
	task.wait(Config.EVENT_WARNING)

	DoorService.openGroup(Pieces.EVENT_GROUP, event.duration)
	if event.kind == "Blackout" then
		scare()
	end
	local plates = if event.kind == "Tide" then tidePlates() else {}
	while Workspace:GetServerTimeNow() < endsAt do
		if #plates > 0 then
			local ok, err = pcall(guardTide, plates, startsAt, endsAt)
			if not ok then
				warn("[MapEventService] la guardia de la marea falló:", err)
			end
		end
		task.wait(GUARD_INTERVAL)
	end
	finishEvent()
end

-- Hilo de una ronda: calma, evento, calma, evento… hasta que `stop` lo cancela.
local function roundLoop()
	while true do
		local info = Maps.get(MapService.getCurrentId())
		local every = if info and info.event then info.event.every else 30
		task.wait(MapEventRules.nextDelay(every, rng:NextNumber()))
		local event = currentEvent()
		local timeLeft = ReplicatedStorage:GetAttribute(Attributes.TIME_LEFT)
		if
			event
			and typeof(timeLeft) == "number"
			and MapEventRules.fits(
				timeLeft,
				Config.EVENT_WARNING,
				event.duration,
				Config.EVENT_END_MARGIN
			)
		then
			playEvent(event)
		end
	end
end

local function stop()
	local thread = runner
	if thread then
		runner = nil
		task.cancel(thread)
	end
	finishEvent()
end

local function startRoundLoop()
	stop()
	if roundKey ~= "" then
		runner = task.defer(roundLoop)
	end
end

-- Al cambiar fase, modo o mapa: corta lo que haya y, si empieza una ronda, vuelve a contar.
-- Solo en Infección: la Estampida ya tiene sus cruces.
local function refresh()
	local inRound = ReplicatedStorage:GetAttribute(Attributes.PHASE) == "Round"
		and ReplicatedStorage:GetAttribute(Attributes.MODE) == "Infection"
	local key = if inRound then MapService.getCurrentId() else ""
	if key ~= roundKey then
		roundKey = key
		startRoundLoop()
	end
end

-- Solo pruebas (DevCommands): corre ya el evento del mapa puesto, haya ronda o no.
-- Devuelve false si el mapa no tiene evento o le faltan las piezas.
function MapEventService.force(): boolean
	local event = currentEvent()
	if not event then
		return false
	end
	stop()
	runner = task.defer(function()
		playEvent(event)
		if roundKey ~= "" then
			roundLoop()
		else
			runner = nil
		end
	end)
	return true
end

-- Solo pruebas (DevCommands): corta el evento. Los siguientes de la ronda siguen su curso.
function MapEventService.cancel()
	startRoundLoop()
end

-- El agua no choca ni cuenta como piso: solo se ve.
local function setupWater(instance: Instance)
	if instance:IsA("BasePart") then
		instance.Anchored = true
		instance.CanCollide = false
		instance.CanTouch = false
		instance.CanQuery = false
	end
end

function MapEventService.Init()
	ReplicatedStorage:SetAttribute(Attributes.MAP_EVENT, "")
end

function MapEventService.Start()
	Pieces.watch(Pieces.TAGS.TIDE_WATER, setupWater, function() end)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MODE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MAP):Connect(function()
		stop() -- también un evento de prueba, que corre sin ronda
		roundKey = ""
		refresh()
	end)
	refresh()
end

function MapEventService.OnPlayerRemoving(player: Player)
	wetSince[player] = nil
end

return MapEventService
