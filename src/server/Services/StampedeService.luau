--!strict
-- StampedeService: dueño del modo Estampida (zonas seguras, colocación, reaparición y
-- cruces). Es el ÚNICO que escribe los atributos CrossNumber, CrossTarget y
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

local rng = Random.new()

local zones: StampedeRules.Zones? = nil -- zonas de la ronda actual (nil = no hay Estampida)
-- selene: allow(unused_variable) -- la lee el bucle de cruces (Task 3)
local stripCenter = Vector3.zero -- punto medio entre las dos zonas (la franja)
local home: StampedeRules.ZoneName = "ZonaA" -- zona donde reaparecen los humanos
local arrived: { [Player]: true } = {} -- humanos que ya llegaron en el cruce actual
-- selene: allow(unused_variable) -- la lee el bucle de cruces (Task 3)
local currentTarget: StampedeRules.ZoneName? = nil -- zona destino (nil = sin cruce)
local guardThread: thread? = nil -- hilo del bucle del cruce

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
end

-- ¿El mapa permite jugar Estampida? (tiene las dos zonas)
function StampedeService.isAvailable(): boolean
	if MapService.getZones() ~= nil then
		return true
	end
	warn("[StampedeService] No hay Workspace.Mapa.Zonas.ZonaA y ZonaB: se juega Infección.")
	return false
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
		local humanPositions: { Vector3 } = {}
		for _, other in Players:GetPlayers() do
			local parts = CharacterQuery.getAlive(other)
			if parts and InfectionService.getRol(other) == "Humano" then
				table.insert(humanPositions, parts.root.Position)
			end
		end
		placeZombie(player, humanPositions)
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
