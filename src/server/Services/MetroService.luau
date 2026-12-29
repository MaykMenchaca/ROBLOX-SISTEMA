--!strict
-- MetroService: Mostro Metro. Las paradas son zonas con la etiqueta "MetroStop" y el número
-- "StopId". El horario sale de la hora del servidor (MetroRules): puertas cerradas, aviso y
-- abiertas. Al cerrarse, quien esté dentro aparece en la parada siguiente (la última lleva a la 1).
-- El servidor decide quién viaja mirando su posición; el cliente no pide nada, solo ve el
-- letrero y la pantalla de viaje (MetroController). Un viaje nunca convierte a nadie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local MetroRules = require(ReplicatedStorage.Shared.MetroRules)
local Pieces = require(ReplicatedStorage.Shared.Pieces)
local TransportRules = require(ReplicatedStorage.Shared.TransportRules)
local ZoneRules = require(ReplicatedStorage.Shared.ZoneRules)
local Trove = require(ReplicatedStorage.Packages.Trove)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local GrabService = require(script.Parent.GrabService)
local MapService = require(script.Parent.MapService)
local MovementService = require(script.Parent.MovementService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local RoundStatsService = require(script.Parent.RoundStatsService)

type TroveObject = typeof(Trove.new())

local TICK = 0.1 -- cada cuánto se mira el horario (segundos)
local MODIFIER_ID = "Metro" -- quieto mientras viaja (MovementService)
local ZONE_MARGIN = Vector3.new(6, 6, 6) -- lo que pudo deslizarse mientras se tapaba la pantalla

local MetroService = {}

local rides: { [Player]: TroveObject } = {} -- viajes en marcha
local lastPhase: MetroRules.Phase = "Closed"

local function phaseNow(): MetroRules.Phase
	local offset = Pieces.number(ReplicatedStorage, Attributes.METRO_OFFSET, 0)
	local phase = MetroRules.at(Workspace:GetServerTimeNow() + offset, Config.METRO_TIMES)
	return phase
end

-- Paradas del mapa puesto, por número. Si dos repiten número, cuenta la primera.
local function getStops(): { [number]: BasePart }
	local stops: { [number]: BasePart } = {}
	for _, part in Pieces.inMap(Pieces.TAGS.METRO_STOP) do
		local id = Pieces.number(part, "StopId", 0)
		if part:IsA("BasePart") and id > 0 and not stops[id] then
			stops[id] = part
		end
	end
	return stops
end

-- Escribe en cada parada a cuál lleva: con eso el cliente dibuja el letrero.
local function updateStops(): ({ [number]: BasePart }, { [number]: number })
	local stops = getStops()
	local ids: { number } = {}
	for id in stops do
		table.insert(ids, id)
	end
	local nextOf = MetroRules.nextStops(ids)
	for id, part in stops do
		-- Es una zona, no una pared: no choca ni estorba a los rayos del agarre.
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part:SetAttribute(Attributes.METRO_NEXT, nextOf[id])
	end
	return stops, nextOf
end

local function canRide(player: Player): boolean
	return TransportRules.canUse(PlayerStateService.get(player))
		and not GrabService.isInSession(player)
end

local function endRide(player: Player)
	local trove = rides[player]
	if trove then
		rides[player] = nil
		trove:Destroy()
	end
end

-- Lleva a un pasajero. Espera a que se tape su pantalla y a que reciba la otra parada; después
-- revisa todo otra vez, porque en ese rato lo pudieron agarrar o pudo acabar la ronda.
local function ride(
	player: Player,
	character: Model,
	from: BasePart,
	to: BasePart,
	stopId: number,
	target: CFrame
)
	local trove = rides[player]
	local startedAt = os.clock()
	pcall(player.RequestStreamAroundAsync, player, target.Position, Config.METRO_STREAM_TIMEOUT)
	task.wait(math.max(0, startedAt + Config.METRO_FADE - os.clock()))
	if rides[player] ~= trove then
		return
	end
	local parts = CharacterQuery.getAlive(player)
	local mapa = Workspace:FindFirstChild("Mapa")
	if
		parts
		and parts.character == character
		and mapa
		and to:IsDescendantOf(mapa)
		and to:GetAttribute("StopId") == stopId
		and canRide(player)
		and ZoneRules.contains(from.CFrame, from.Size + ZONE_MARGIN, parts.root.Position)
		and MapService.teleportTo(player, target)
	then
		RoundStatsService.forgetPosition(player) -- el viaje no cuenta como "se movió"
	end
	endRide(player)
end

-- Se cierran las puertas: salen todos los que están en una parada.
local function depart()
	local stops, nextOf = updateStops()
	local seats: { [number]: number } = {} -- cuántos van a cada parada, para no encimarlos
	for _, player in Players:GetPlayers() do
		local parts = CharacterQuery.getAlive(player)
		if not parts or rides[player] or not canRide(player) then
			continue
		end
		for id, stop in stops do
			local stopId = nextOf[id]
			if
				not stopId
				or not ZoneRules.contains(stop.CFrame, stop.Size, parts.root.Position)
			then
				continue
			end
			local seat = (seats[stopId] or 0) + 1
			seats[stopId] = seat
			local to = stops[stopId]
			local floor = Vector3.new(0, Config.SPAWN_HEIGHT_OFFSET - to.Size.Y / 2, 0)
			local target = to.CFrame * CFrame.new(MetroRules.seat(seat, to.Size) + floor)

			local trove = Trove.new()
			rides[player] = trove
			player:SetAttribute(Attributes.METRO_RIDE, stopId)
			-- Con tope de tiempo: si algo falla, nadie se queda congelado.
			MovementService.add(
				player,
				MODIFIER_ID,
				{ walkOverride = 0, jumpOverride = 0 },
				Config.METRO_STREAM_TIMEOUT + 2
			)
			trove:Add(function()
				player:SetAttribute(Attributes.METRO_RIDE, nil)
				MovementService.remove(player, MODIFIER_ID)
			end)
			task.spawn(ride, player, parts.character, stop, to, stopId, target)
			break
		end
	end
end

local function tick()
	local phase = phaseNow()
	local previous = lastPhase
	lastPhase = phase
	if previous == "Open" and phase == "Closed" then
		depart()
	end
end

-- Solo pruebas (DevCommands): adelanta el horario para que el aviso empiece ya.
-- Devuelve false si el mapa puesto no tiene al menos dos paradas.
function MetroService.callNow(): boolean
	local _, nextOf = updateStops()
	if next(nextOf) == nil then
		return false
	end
	ReplicatedStorage:SetAttribute(
		Attributes.METRO_OFFSET,
		MetroRules.offsetToWarning(Workspace:GetServerTimeNow(), Config.METRO_TIMES)
	)
	return true
end

function MetroService.Init()
	ReplicatedStorage:SetAttribute(Attributes.METRO_OFFSET, 0)
end

function MetroService.Start()
	updateStops()
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MAP):Connect(updateStops)
	task.spawn(function()
		while true do
			local ok, err = pcall(tick)
			if not ok then
				warn("[MetroService] el metro falló:", err)
			end
			task.wait(TICK)
		end
	end)
end

function MetroService.OnPlayerRemoving(player: Player)
	endRide(player)
end

return MetroService
