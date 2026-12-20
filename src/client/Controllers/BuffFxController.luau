--!strict
-- Efectos de los power-ups en este cliente: la burbuja del escudo (la ven todos) y el
-- contorno del Olfato (solo el zombie que lo toma). Igual que GrabFxController, escucha
-- atributos que pone el servidor y dibuja efectos locales que no se replican.
-- Cada jugador tiene un Trove para su burbuja; el jugador local, otro para el contorno.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local BuffRules = require(Shared:WaitForChild("BuffRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

type TroveObject = typeof(Trove.new())

-- Burbuja del escudo (solo dibujo: no protege de nada).
local BUBBLE_SIZE = 7 -- diámetro de la esfera (studs)
local BUBBLE_COLOR = Color3.fromRGB(120, 210, 255)
local BUBBLE_TRANSPARENCY = 0.3

-- Contorno del Olfato (verde, solo visible para el zombie que lo toma).
local SCENT_COLOR = Color3.fromRGB(90, 220, 110)
local SCENT_FILL_TRANSPARENCY = 0.75

-- Lo que seguimos de cada jugador para su burbuja.
type Watched = {
	player: Player,
	trove: TroveObject,
	bubbleTrove: TroveObject?,
	bubble: Part?,
	backup: thread?,
}

local BuffFxController = {}

local watchedByPlayer: { [Player]: Watched } = {}
local renderConn: RBXScriptConnection? = nil -- RenderStepped único mientras haya burbujas
local scentTrove: TroveObject? = nil -- contorno del Olfato del jugador local

-- Los atributos llegan como valores de cualquier tipo: se comprueban antes de usarlos.
local function readNumber(value: unknown): number?
	-- `value == value` descarta NaN.
	if typeof(value) == "number" and value == value then
		return value
	end
	return nil
end

-- UserId válido: número entero (el atributo ScentTarget trae el UserId del objetivo).
local function readUserId(value: unknown): number?
	local number = readNumber(value)
	if number == nil or number ~= math.floor(number) then
		return nil
	end
	return number
end

-- Devuelve la raíz del personaje de un jugador, o nil si aún no cargó.
local function getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Un solo RenderStepped mueve todas las burbujas con su dueño. Sin raíz, se esconde.
local function onBubbleFrame()
	for _, watched in watchedByPlayer do
		local bubble = watched.bubble
		if bubble then
			local root = getRoot(watched.player)
			if root then
				bubble.CFrame = root.CFrame
				bubble.LocalTransparencyModifier = 0
			else
				bubble.LocalTransparencyModifier = 1
			end
		end
	end
end

-- Conecta el RenderStepped si hay burbujas y lo desconecta cuando no queda ninguna.
local function refreshRender()
	local anyBubble = false
	for _, watched in watchedByPlayer do
		if watched.bubble then
			anyBubble = true
			break
		end
	end
	if anyBubble and not renderConn then
		renderConn = RunService.RenderStepped:Connect(onBubbleFrame)
	elseif not anyBubble and renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
end

-- Crea la burbuja (Part esférica local, sin choque). No decide nada del juego.
local function createBubble(watched: Watched)
	local part = Instance.new("Part")
	part.Name = "ShieldBubble"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(BUBBLE_SIZE, BUBBLE_SIZE, BUBBLE_SIZE)
	part.Material = Enum.Material.ForceField
	part.Color = BUBBLE_COLOR
	part.Transparency = BUBBLE_TRANSPARENCY
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = workspace

	local trove = Trove.new()
	trove:Add(part)
	watched.bubbleTrove = trove
	watched.bubble = part
	refreshRender()
end

-- Quita la burbuja de ese jugador. Llamarla dos veces no da error.
local function removeBubble(watched: Watched)
	local trove = watched.bubbleTrove
	watched.bubbleTrove = nil
	watched.bubble = nil
	watched.backup = nil
	if trove then
		trove:Clean()
	end
	refreshRender()
end

-- Respaldo por si no llega el cambio de atributo: al vencer revisa de nuevo. Si el
-- escudo se extendió (dos escudos seguidos), se rearma.
local function scheduleBackup(watched: Watched)
	local trove = watched.bubbleTrove
	if not trove then
		return
	end
	local untilValue = readNumber(watched.player:GetAttribute(Attributes.SHIELD_UNTIL))
	if not untilValue then
		return
	end
	local remaining = untilValue - workspace:GetServerTimeNow()
	if remaining <= 0 then
		return
	end

	local previous = watched.backup
	watched.backup = nil
	if previous then
		trove:Remove(previous) -- cancela el hilo anterior
	end

	local thread = task.delay(remaining, function()
		watched.backup = nil
		if
			BuffRules.isShielded(
				watched.player:GetAttribute(Attributes.SHIELD_UNTIL),
				workspace:GetServerTimeNow()
			)
		then
			scheduleBackup(watched)
		else
			removeBubble(watched)
		end
	end)
	watched.backup = thread
	trove:Add(thread)
end

-- Pone, actualiza o quita la burbuja de ese jugador según su ShieldUntil.
local function refreshBubble(watched: Watched)
	local shielded = BuffRules.isShielded(
		watched.player:GetAttribute(Attributes.SHIELD_UNTIL),
		workspace:GetServerTimeNow()
	)
	if not shielded then
		removeBubble(watched)
		return
	end
	if not watched.bubble then
		createBubble(watched)
	end
	scheduleBackup(watched)
end

-- Contorno del Olfato sobre el personaje de un jugador.
local function applyScentHighlight(trove: TroveObject, character: Model)
	-- Solo dibujo local: lo ve únicamente este zombie.
	local highlight = Instance.new("Highlight")
	highlight.Name = "ScentHighlight"
	highlight.Adornee = character
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.FillColor = SCENT_COLOR
	highlight.OutlineColor = SCENT_COLOR
	highlight.FillTransparency = SCENT_FILL_TRANSPARENCY
	highlight.OutlineTransparency = 0
	trove:Add(highlight)
	highlight.Parent = character
end

-- Quita el contorno del Olfato (si lo hay). Llamarla dos veces no da error.
local function clearScent()
	local trove = scentTrove
	scentTrove = nil
	if trove then
		trove:Clean()
	end
end

-- Al cambiar ScentTarget: número entero → contorno sobre ese jugador; nil o inválido → nada.
local function onScentTargetChanged()
	clearScent()
	local userId = readUserId(Players.LocalPlayer:GetAttribute(Attributes.SCENT_TARGET))
	if userId == nil then
		return
	end
	local target = Players:GetPlayerByUserId(userId)
	if not target then
		return
	end

	local trove = Trove.new()
	scentTrove = trove

	trove:Connect(target.CharacterAdded, function(character: Model)
		applyScentHighlight(trove, character)
	end)
	local character = target.Character
	if character then
		applyScentHighlight(trove, character)
	end
end

-- Sigue la burbuja del escudo de un jugador (presente o futuro).
local function track(player: Player)
	if watchedByPlayer[player] then
		return
	end
	local watched: Watched = {
		player = player,
		trove = Trove.new(),
		bubbleTrove = nil,
		bubble = nil,
		backup = nil,
	}
	watchedByPlayer[player] = watched

	watched.trove:Connect(player:GetAttributeChangedSignal(Attributes.SHIELD_UNTIL), function()
		refreshBubble(watched)
	end)

	-- Quien entra a mitad de ronda ya con escudo se dibuja desde el primer momento.
	refreshBubble(watched)
end

local function untrack(player: Player)
	local watched = watchedByPlayer[player]
	if not watched then
		return
	end
	watchedByPlayer[player] = nil

	removeBubble(watched)
	watched.trove:Destroy()
end

-- Sin trabajo: existe por simetría con los demás controladores.
function BuffFxController.Init() end

function BuffFxController.Start()
	-- Burbuja del escudo: todos los jugadores (los que están y los que lleguen).
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(untrack)
	for _, player in Players:GetPlayers() do
		track(player)
	end

	-- Olfato: solo el jugador local.
	Players.LocalPlayer
		:GetAttributeChangedSignal(Attributes.SCENT_TARGET)
		:Connect(onScentTargetChanged)
	onScentTargetChanged()
end

return BuffFxController
