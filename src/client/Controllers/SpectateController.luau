--!strict
-- SpectateController: botón "VER LA RONDA" para quien espera en el lobby.
-- La cámara sigue a un jugador de la ronda; con las flechas cambias de jugador. Tu personaje se
-- queda quieto en el lobby mientras tanto. Todo se deshace en un solo lugar (`stop`): al pulsar
-- SALIR, al acabar la ronda, al entrar a jugar o al reaparecer. Así la cámara nunca se atora.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local Attributes = require(Shared:WaitForChild("Attributes"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local SpectateRules = require(Shared:WaitForChild("SpectateRules"))
local Trove = require(Packages:WaitForChild("Trove"))

local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

local Colors = UiTheme.Colors
local POLL_TIME = 0.25 -- cada cuánto se revisa a quién se mira (segundos)
local RESEND_TIME = 1 -- si no carga, cada cuánto se vuelve a pedir (segundos)
local BOTTOM = -14 -- separación de la orilla de abajo (píxeles)

local SpectateController = {}

local player = Players.LocalPlayer
local openButton: UiTheme.Button? = nil
local bar: Frame? = nil
local nameLabel: TextLabel? = nil
local watching: TroveObject? = nil -- lo que existe solo mientras miras
local targetId: number? = nil
local sentAt = 0

local function send(request: number | boolean)
	local folder = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER)
	local remote = folder and folder:FindFirstChild(RemoteNames.REQUEST_SPECTATE)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(request)
	end
end

local function canWatch(): boolean
	return SpectateRules.canWatch(
		ReplicatedStorage:GetAttribute(Attributes.PHASE),
		player:GetAttribute(Attributes.ROL)
	)
end

local function targetIds(): { number }
	local ids: { number } = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and SpectateRules.isTarget(other:GetAttribute(Attributes.ROL)) then
			table.insert(ids, other.UserId)
		end
	end
	return ids
end

local function humanoidOf(who: Player?): Humanoid?
	local character = who and who.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function choose(id: number)
	targetId = id
	sentAt = os.clock()
	send(id)
end

-- Pone la cámara en a quien miras. Se repite porque puede reaparecer o tardar en cargar.
local function follow()
	local target = if targetId then Players:GetPlayerByUserId(targetId) else nil
	if not target or not SpectateRules.isTarget(target:GetAttribute(Attributes.ROL)) then
		local id = SpectateRules.next(targetIds(), targetId, 1)
		if not id then
			return -- nadie a quien mirar: lo resuelve `update`
		end
		choose(id)
		target = Players:GetPlayerByUserId(id)
	end
	local label = nameLabel
	if not target or not label then
		return
	end
	local human = target:GetAttribute(Attributes.ROL) == "Humano"
	local humanoid = humanoidOf(target)
	local camera = Workspace.CurrentCamera
	-- Sin RootPart todavía no llega a esta pantalla: la cámara espera donde estaba.
	local ready = humanoid ~= nil and humanoid.RootPart ~= nil
	if not ready and target.Character and os.clock() - sentAt >= RESEND_TIME then
		choose(target.UserId) -- el servidor descarta mensajes si tocas las flechas muy rápido
	end
	if ready and camera and camera.CameraSubject ~= humanoid then
		camera.CameraSubject = humanoid
	end
	label.Text = if ready then target.DisplayName else "CARGANDO…"
	label.TextColor3 = if human then Colors.Human else Colors.Zombie
end

local function stop()
	local trove = watching
	if trove then
		watching = nil
		trove:Destroy()
	end
end

local function start()
	if watching or not canWatch() then
		return
	end
	local id = SpectateRules.next(targetIds(), nil, 1)
	if not id then
		return
	end
	local trove = Trove.new()
	watching = trove
	player:SetAttribute(Attributes.WATCHING, true)
	trove:Add(function()
		targetId = nil
		player:SetAttribute(Attributes.WATCHING, nil)
		send(false)
		local camera = Workspace.CurrentCamera
		local mine = humanoidOf(player)
		if camera and mine then
			camera.CameraSubject = mine
		end
	end)
	-- Tu personaje se queda quieto en el lobby (solo aquí: en el servidor no cambia nada).
	-- Un momento después: si estabas en la práctica, primero ella termina y te suelta.
	task.defer(function()
		local mine = humanoidOf(player)
		local root = mine and mine.RootPart
		if watching == trove and root and not root.Anchored then
			root.Anchored = true
			trove:Add(function()
				root.Anchored = false
			end)
		end
	end)
	choose(id)
	follow()
end

-- Muestra el botón o la barra, según lo que toque.
local function update()
	local possible = canWatch() and #targetIds() > 0
	if watching and not possible then
		stop()
	end
	if watching then
		follow()
	end
	if openButton then
		openButton.root.Visible = possible and watching == nil
	end
	if bar then
		bar.Visible = watching ~= nil
	end
end

-- Cambia al jugador siguiente (1) o al anterior (-1).
function SpectateController.step(direction: number)
	local id = SpectateRules.next(targetIds(), targetId, direction)
	if watching and id then
		if id ~= targetId then
			choose(id)
		end
		follow()
	end
end

-- Empieza a mirar la ronda (no hace nada si no se puede).
function SpectateController.open()
	start()
	update()
end

-- Vuelve a tu personaje.
function SpectateController.close()
	stop()
	update()
end

local function createUi()
	local gui = UiTheme.screenGui("Spectate", 3)

	local open = UiTheme.pillButton("Open", "VER LA RONDA", Colors.Turquoise, nil, 24)
	open.root.AnchorPoint = Vector2.new(0.5, 1)
	open.root.Position = UDim2.new(0.5, 0, 1, BOTTOM)
	open.root.Size = UDim2.fromOffset(210, 52)
	open.root.Visible = false
	open.root.Activated:Connect(SpectateController.open)
	open.root.Parent = gui
	openButton = open

	local panel = UiTheme.panel("Bar")
	local root = panel.root
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.new(0.5, 0, 1, BOTTOM)
	root.Size = UDim2.fromOffset(400, 56)
	root.Visible = false
	root.Parent = gui
	bar = root

	local name = UiTheme.label("TargetName", "", Colors.White, 26)
	name.AnchorPoint = Vector2.new(0, 0.5)
	name.Position = UDim2.new(0, 64, 0.5, 0)
	name.Size = UDim2.fromOffset(168, 34)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	UiTheme.textOutline(name)
	name.Parent = panel.face
	nameLabel = name

	for _, info in { { "Previous", "<", 8, -1 }, { "Next", ">", 236, 1 } } :: { any } do
		local arrow = UiTheme.pillButton(info[1], info[2], Colors.Turquoise, nil, 30)
		arrow.root.AnchorPoint = Vector2.new(0, 0.5)
		arrow.root.Position = UDim2.new(0, info[3], 0.5, 0)
		arrow.root.Size = UDim2.fromOffset(52, 42)
		arrow.root.Activated:Connect(function()
			SpectateController.step(info[4])
		end)
		arrow.root.Parent = panel.face
	end

	local exit = UiTheme.pillButton("Exit", "SALIR", Colors.Red, nil, 22)
	exit.root.AnchorPoint = Vector2.new(1, 0.5)
	exit.root.Position = UDim2.new(1, -8, 0.5, 0)
	exit.root.Size = UDim2.fromOffset(92, 42)
	exit.root.Activated:Connect(SpectateController.close)
	exit.root.Parent = panel.face

	gui.Parent = player:WaitForChild("PlayerGui")
end

function SpectateController.Init()
	createUi()
end

function SpectateController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(update)
	player:GetAttributeChangedSignal(Attributes.ROL):Connect(update)
	player.CharacterRemoving:Connect(SpectateController.close)
	task.spawn(function()
		while true do
			update()
			task.wait(POLL_TIME)
		end
	end)
end

return SpectateController
