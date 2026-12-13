--!strict
-- InfectionService: único dueño del atributo "Rol" de cada jugador y del brillo del zombie.
-- Es un módulo pasivo: RoundService llama startRound/endRound; GrabService llama convert.
-- Toda la infección se decide aquí en el servidor; el cliente no manda nada.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Trove = require(ReplicatedStorage.Packages.Trove)

local MovementService = require(script.Parent.MovementService)

type TroveObject = typeof(Trove.new())

local HIGHLIGHT_NAME = "ZombieHighlight"

local roles: { [Player]: Types.Rol } = {}
local roundTrove: TroveObject = Trove.new() -- brillos
local playerTroves: { [Player]: TroveObject } = {}
local lastSurvivorName = ""

local InfectionService = {}

-- Único lugar que cambia el rol (tabla interna y atributo visible)
-- y que fija la base de velocidad según el bando.
local function setRol(player: Player, rol: Types.Rol?, base: Types.MovementBase?)
	roles[player] = rol
	player:SetAttribute(Attributes.ROL, rol)
	MovementService.setBase(player, base)
end

-- Pone el brillo verde al personaje del zombie (si ya lo tiene, no hace nada).
local function applyHighlight(character: Model)
	if character:FindFirstChild(HIGHLIGHT_NAME) then
		return
	end
	local highlight = Instance.new("Highlight")
	highlight.Name = HIGHLIGHT_NAME
	highlight.FillColor = Config.ZOMBIE_HIGHLIGHT_COLOR
	highlight.FillTransparency = 0.5
	highlight.OutlineColor = Color3.new(1, 1, 1)
	-- Occluded: los humanos no ven a los zombies a través de las paredes.
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = character
	roundTrove:Add(highlight)
end

-- Si queda exactamente un humano, guarda su nombre para mostrarlo.
local function updateLastSurvivor()
	local humans: { Player } = {}
	for player, rol in roles do
		if rol == "Humano" then
			table.insert(humans, player)
		end
	end
	if #humans == 1 then
		lastSurvivorName = humans[1].DisplayName
	end
end

-- Convierte a un humano en zombie (si no es humano, no hace nada).
-- Solo la llama GrabService. Devuelve true solo si de verdad convirtió.
function InfectionService.convert(player: Player): boolean
	if roles[player] ~= "Humano" then
		return false
	end
	setRol(player, "Zombie", "Convertido")
	if player.Character then
		applyHighlight(player.Character)
	end
	updateLastSurvivor()
	return true
end

-- Reparte los bandos: los de `zombies` son zombies, el resto de participantes son humanos.
function InfectionService.startRound(participants: { Player }, zombies: { Player })
	InfectionService.endRound()
	local isZombie: { [Player]: boolean } = {}
	for _, player in zombies do
		isZombie[player] = true
	end
	for _, player in participants do
		if isZombie[player] then
			setRol(player, "Zombie", "PacienteCero")
			if player.Character then
				applyHighlight(player.Character)
			end
		else
			setRol(player, "Humano", "Humano")
		end
	end
	updateLastSurvivor()
end

-- Termina la ronda: quita brillos y limpia roles. Se puede llamar dos veces.
function InfectionService.endRound()
	roundTrove:Clean()
	for player in roles do
		if player.Parent == Players then
			setRol(player, nil, nil)
		end
	end
	roles = {}
	lastSurvivorName = ""
end

function InfectionService.getRol(player: Player): Types.Rol?
	return roles[player]
end

-- Devuelve los humanos que siguen en el juego.
function InfectionService.getHumans(): { Player }
	local humans: { Player } = {}
	for player, rol in roles do
		if rol == "Humano" and player.Parent == Players then
			table.insert(humans, player)
		end
	end
	return humans
end

-- Devuelve (humanos, zombies) entre los jugadores que siguen en el juego.
function InfectionService.getCounts(): (number, number)
	local humans, zombies = 0, 0
	for player, rol in roles do
		if player.Parent == Players then
			if rol == "Zombie" then
				zombies += 1
			else
				humans += 1
			end
		end
	end
	return humans, zombies
end

function InfectionService.getLastSurvivorName(): string
	return lastSurvivorName
end

function InfectionService.OnPlayerAdded(player: Player)
	local trove = Trove.new()
	playerTroves[player] = trove
	-- Al reaparecer, el zombie conserva el brillo.
	trove:Connect(player.CharacterAdded, function(character: Model)
		if roles[player] == "Zombie" then
			applyHighlight(character)
		end
	end)
end

function InfectionService.OnPlayerRemoving(player: Player)
	roles[player] = nil
	updateLastSurvivor()
	local trove = playerTroves[player]
	if trove then
		playerTroves[player] = nil
		trove:Destroy()
	end
end

return InfectionService
