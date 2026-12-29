--!strict
-- StampedeService: dueño del modo Estampida (zonas seguras, colocación, reaparición y
-- cruces). Es el ÚNICO que escribe los atributos CrossNumber, CrossCount, CrossTarget y
-- CrossTargetPosition.
-- Es pasivo salvo Init: RoundService lo llama cuando toca jugar Estampida.
-- Todo se decide en el servidor; el cliente solo lee los atributos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local StampedeRules = require(ReplicatedStorage.Shared.StampedeRules)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local GrabService = require(script.Parent.GrabService)
local InfectionService = require(script.Parent.InfectionService)
local MapService = require(script.Parent.MapService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local RoundStatsService = require(script.Parent.RoundStatsService)

local rng = Random.new()

local zones: StampedeRules.Zones? = nil -- zonas de la ronda actual (nil = no hay Estampida)
local stripCenter = Vector3.zero -- punto medio entre las dos zonas (la franja)
local home: StampedeRules.ZoneName = "ZonaA" -- zona donde reaparecen los humanos
local arrived: { [Player]: true } = {} -- humanos que ya llegaron en el cruce actual
local currentTarget: StampedeRules.ZoneName? = nil -- zona destino (nil = sin cruce)
local guardThread: thread? = nil -- hilo del bucle del cruce

-- Lo que RoundService le presta a los cruces: su cuenta atrás (devuelve false si
-- `isOver` la cortó) y su chequeo de ganador.
export type CrossHooks = {
	countdown: (seconds: number, isOver: () -> boolean) -> boolean,
	isOver: () -> boolean,
}

local StampedeService = {}

-- ÚNICO lugar que escribe los atributos del cruce. El número va al final porque el
-- cliente reacciona a él y para entonces ya debe ver el destino correcto.
local function setCross(number: number, target: string, position: Vector3?)
	ReplicatedStorage:SetAttribute(Attributes.CROSS_TARGET, target)
	ReplicatedStorage:SetAttribute(Attributes.CROSS_TARGET_POSITION, position)
	ReplicatedStorage:SetAttribute(Attributes.CROSS_NUMBER, number)
end

local function nextNumber(min: number, max: number): number
	return rng:NextNumber(min, max)
end

-- Lleva al humano a un punto al azar de la zona. Devuelve el punto, o nil si no se movió.
local function placeHuman(player: Player, zone: StampedeRules.Zone): Vector3?
	local position = StampedeRules.randomPointIn(
		zone,
		Config.ZONE_SPAWN_INSET,
		Config.SPAWN_HEIGHT_OFFSET,
		nextNumber
	)
	if MapService.teleportTo(player, CFrame.new(position)) then
		return position
	end
	return nil
end

-- Lleva al zombie a la franja: un Spawn fuera de las zonas y lejos de los humanos.
local function placeZombie(player: Player, humanPositions: { Vector3 })
	MapService.teleportToMap(player, humanPositions, StampedeService.isInAnyZone)
	RoundStatsService.forgetPosition(player) -- el teletransporte no es "moverse"
end

-- Saca de las zonas a los zombies, hacia la franja y sin cambiar su orientación.
local function pushZombiesOut(current: StampedeRules.Zones)
	for _, player in Players:GetPlayers() do
		-- El zombie "Agarrando" está anclado: no se mueve.
		if
			InfectionService.getRol(player) ~= "Zombie"
			or PlayerStateService.get(player) == "Agarrando"
		then
			continue
		end
		local parts = CharacterQuery.getAlive(player)
		if not parts then
			continue
		end
		local position = parts.root.Position
		for _, zone in { current.ZonaA, current.ZonaB } do
			local out = StampedeRules.pushOut(zone, position, stripCenter, Config.ZONE_PUSH_MARGIN)
			if out then
				MapService.teleportTo(player, parts.character:GetPivot() + (out - position))
			end
		end
	end
end

-- Nadie cruza antes del silbato: devuelve a la zona de salida a los humanos que se salen.
-- Solo mira a los humanos: los recién convertidos ya son zombies y no se retienen.
local function holdHumans(zone: StampedeRules.Zone)
	for _, player in InfectionService.getHumans() do
		local parts = CharacterQuery.getAlive(player)
		if not parts then
			continue
		end
		local position = parts.root.Position
		local back = StampedeRules.pushIn(zone, position, Config.ZONE_PUSH_MARGIN)
		if back then
			MapService.teleportTo(player, parts.character:GetPivot() + (back - position))
		end
	end
end

-- Anota a los humanos vivos que están dentro de la zona destino (ya "llegaron").
local function sampleArrivals(zone: StampedeRules.Zone)
	for _, player in InfectionService.getHumans() do
		local parts = CharacterQuery.getAlive(player)
		if parts and StampedeRules.isInside(zone, parts.root.Position) then
			arrived[player] = true
		end
	end
end

-- ¿Ya llegaron todos los humanos que siguen en la ronda? Solo cuentan los que aún son humanos:
-- quien llegó, se salió de la zona y lo atraparon ya no.
local function everyoneArrived(): boolean
	local humans = InfectionService.getHumans()
	local count = 0
	for _, player in humans do
		if arrived[player] then
			count += 1
		end
	end
	return StampedeRules.everyoneArrived(#humans, count)
end

-- Una vuelta del bucle de guardia.
local function guardStep()
	local current = zones
	if not current then
		return
	end
	pushZombiesOut(current)
	if currentTarget then
		sampleArrivals(current[currentTarget])
	else
		-- Ventaja y descanso: `home` es la zona de salida del siguiente cruce.
		holdHumans(current[home])
	end
end

local function runGuard()
	while true do
		local ok, err = pcall(guardStep)
		if not ok then
			warn("[StampedeService] el bucle de guardia falló:", err)
		end
		task.wait(Config.STAMPEDE_GUARD_INTERVAL)
	end
end

-- Posiciones de los humanos vivos (para alejar de ellos a los zombies).
local function getHumanPositions(): { Vector3 }
	local positions: { Vector3 } = {}
	for _, player in InfectionService.getHumans() do
		local parts = CharacterQuery.getAlive(player)
		if parts then
			table.insert(positions, parts.root.Position)
		end
	end
	return positions
end

-- Cierra el cruce: se cortan los agarres y todo humano que no llegó se convierte.
local function resolveCross(targetName: StampedeRules.ZoneName, target: StampedeRules.Zone)
	GrabService.endRound()
	PlayerStateService.resetAll()
	home = targetName -- va primero: también vale si queda un solo humano (prueba en solitario)
	-- Con un solo humano, gana él: no se convierte aunque no haya llegado.
	if #InfectionService.getHumans() == 1 then
		return
	end
	sampleArrivals(target) -- última muestra

	-- Primero se convierte a todos; así la franja se elige lejos de los humanos que quedan.
	local failed: { Player } = {}
	for _, player in InfectionService.getHumans() do
		if not arrived[player] and InfectionService.convert(player) then
			RoundStatsService.recordConversion(nil, player)
			table.insert(failed, player)
		end
	end
	local humanPositions = getHumanPositions()
	for _, player in failed do
		placeZombie(player, humanPositions)
	end
	-- Los humanos que sí llegaron cobran el cruce.
	for _, player in InfectionService.getHumans() do
		if arrived[player] then
			RoundStatsService.recordCross(player)
		end
	end
end

-- ¿El mapa permite jugar Estampida? (tiene las dos zonas)
function StampedeService.isAvailable(): boolean
	if MapService.getZones() ~= nil then
		return true
	end
	warn("[StampedeService] No hay Workspace.Mapa.Zonas.ZonaA y ZonaB: se juega Infección.")
	return false
end

-- ¿Se está jugando Estampida ahora?
function StampedeService.isPlaying(): boolean
	return zones ~= nil
end

function StampedeService.isInAnyZone(position: Vector3): boolean
	if not zones then
		return false
	end
	return StampedeRules.isInside(zones.ZonaA, position)
		or StampedeRules.isInside(zones.ZonaB, position)
end

-- Prepara la ronda: lee las zonas, protege contra agarres y coloca a todos.
-- Devuelve false si el mapa no tiene las dos zonas.
function StampedeService.startRound(participants: { Player }): boolean
	StampedeService.endRound()
	local found = MapService.getZones()
	if not found then
		return false
	end
	zones = found
	stripCenter = found.ZonaA.cframe.Position:Lerp(found.ZonaB.cframe.Position, 0.5)
	home = "ZonaA"
	ReplicatedStorage:SetAttribute(Attributes.CROSS_COUNT, MapService.getCrossRules().count)
	GrabService.setSafeArea(StampedeService.isInAnyZone)

	-- Primero los humanos, para saber de quién alejar a los zombies.
	local humanPositions: { Vector3 } = {}
	for _, player in participants do
		if InfectionService.getRol(player) == "Humano" then
			local position = placeHuman(player, found.ZonaA)
			if position then
				table.insert(humanPositions, position)
			end
		end
	end
	for _, player in participants do
		if InfectionService.getRol(player) == "Zombie" then
			placeZombie(player, humanPositions)
		end
	end
	guardThread = task.spawn(runGuard)
	return true
end

-- Juega los cruces de la ronda. Cede (espera) hasta que terminan.
-- Devuelve true si se jugaron todos; false si `isOver` cortó antes.
function StampedeService.runCrosses(hooks: CrossHooks): boolean
	local current = zones
	if not current then
		return false
	end
	local rules = MapService.getCrossRules()
	for index = 1, rules.count do
		local targetName = StampedeRules.targetZone(index)
		local target = current[targetName]
		arrived = {}
		currentTarget = targetName
		setCross(index, targetName, target.cframe.Position)
		GrabService.enable()
		local seconds = StampedeRules.crossTime(index, rules.first, rules.step, rules.minimum)
		-- El cruce se corta si ya hay ganador o si ya llegaron todos (no se espera el reloj).
		local finished = hooks.countdown(seconds, function()
			return hooks.isOver() or everyoneArrived()
		end)
		if not finished and hooks.isOver() then
			return false
		end

		-- Prórroga: el reloj queda en 0 mientras se resuelven los agarres abiertos.
		local timeUpAt = os.clock()
		local lastOpenAt: number? = nil
		while true do
			local open = #GrabService.listSessions()
			if open > 0 then
				lastOpenAt = os.clock()
			end
			if
				StampedeRules.shouldEndCross(
					os.clock(),
					timeUpAt,
					open,
					lastOpenAt,
					Config.CROSS_GRACE_TIME,
					Config.CROSS_MAX_EXTENSION
				)
			then
				break
			end
			if hooks.isOver() then
				return false
			end
			task.wait(Config.STAMPEDE_GUARD_INTERVAL)
		end

		resolveCross(targetName, target)
		currentTarget = nil
		setCross(index, "", nil)
		if hooks.isOver() then
			return false
		end
		-- Descanso entre cruces (no después del último).
		if index < rules.count and not hooks.countdown(Config.CROSS_REST_TIME, hooks.isOver) then
			return false
		end
	end
	return true
end

-- Coloca a quien reaparece: humano en su zona de casa, zombie en la franja.
function StampedeService.respawn(player: Player)
	if not zones then
		return
	end
	local rol = InfectionService.getRol(player)
	if rol == "Humano" then
		placeHuman(player, zones[home])
	elseif rol == "Zombie" then
		placeZombie(player, getHumanPositions())
	end
end

-- Apaga el modo y limpia todo. Se puede llamar varias veces.
function StampedeService.endRound()
	if guardThread then
		task.cancel(guardThread)
		guardThread = nil
	end
	GrabService.setSafeArea(nil)
	zones = nil
	arrived = {}
	currentTarget = nil
	home = "ZonaA"
	setCross(0, "", nil)
end

function StampedeService.Init()
	setCross(0, "", nil)
end

function StampedeService.OnPlayerRemoving(player: Player)
	arrived[player] = nil
end

return StampedeService
