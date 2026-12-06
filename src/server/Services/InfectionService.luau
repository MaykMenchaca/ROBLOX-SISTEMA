--!strict
-- InfectionService: único dueño del atributo "Rol" de cada jugador y del brillo del zombie.
-- Es un módulo pasivo: no hace nada hasta que RoundService llama startRound/enableTouch/endRound.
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
local roundTrove: TroveObject = Trove.new() -- brillos e hilo del toque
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
-- Solo la llama GrabService.
function InfectionService.convert(player: Player)
	if roles[player] ~= "Humano" then
		return
	end
	setRol(player, "Zombie", "Convertido")
	if player.Character then
		applyHighlight(player.Character)
	end
	updateLastSurvivor()
end

-- Devuelve la raíz del personaje solo si está vivo.
local function getAliveRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Revisa en el servidor si algún zombie vivo está cerca de algún humano vivo.
local function checkTouches()
	local humanRoots: { [Player]: BasePart } = {}
	local zombieRoots: { BasePart } = {}
	for player, rol in roles do
		local root = getAliveRoot(player)
		if root then
			if rol == "Zombie" then
				table.insert(zombieRoots, root)
			else
				humanRoots[player] = root
			end
		end
	end

	-- Primero se decide quién se infecta y después se convierte,
	-- para no cambiar los bandos mientras se recorren.
	local toConvert: { Player } = {}
	for human, humanRoot in humanRoots do
		for _, zombieRoot in zombieRoots do
			if (humanRoot.Position - zombieRoot.Position).Magnitude <= Config.INFECT_DISTANCE then
				table.insert(toConvert, human)
				break
			end
		end
	end
	for _, human in toConvert do
		InfectionService.convert(human)
	end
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

-- Empieza a revisar contactos (cuando termina la ventaja de los humanos).
function InfectionService.enableTouch()
	roundTrove:Add(task.spawn(function()
		while true do
			task.wait(Config.INFECT_CHECK_INTERVAL)
			-- pcall: un error inesperado no debe matar el hilo del toque.
			local ok, err = pcall(checkTouches)
			if not ok then
				warn("[El Zombie] checkTouches falló:", err)
			end
		end
	end))
end

-- Termina la ronda: quita brillos, para el hilo y limpia roles. Se puede llamar dos veces.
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
