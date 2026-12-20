--!strict
-- Correr (lado del cliente): botón CORRER que se mantiene presionado (táctil) y la tecla
-- Shift (o L3 del mando). El cliente solo AVISA "empecé/terminé de pedir correr"
-- (RequestSprint con un booleano); la energía y si de verdad corre las decide el servidor.
-- Sin trabajo por cuadro: la visibilidad se revisa al cambiar un atributo o el personaje.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local ActionButton = require(script.Parent.Parent.ActionButton)
local TouchLayout = require(script.Parent.Parent.TouchLayout)
local UiTheme = require(script.Parent.Parent.UiTheme)

-- Constantes del botón CORRER.
local ACTION_NAME = "Sprint"
local BUTTON_TITLE = "CORRER"

-- Constantes de la barra de energía bajo el personaje.
local BAR_SIZE = UDim2.fromScale(3, 0.35) -- en studs
local BAR_OFFSET = Vector3.new(0, -3.3, 0)
local LOW_STAMINA = 0.25 -- por debajo, la barra se pone roja
local FULL_STAMINA = 0.999 -- a partir de aquí la barra se oculta
local ROOT_WAIT = 5

local SprintController = {}

local hud: ScreenGui? = nil
-- El remote llega después (lo crea el servidor); mientras sea nil, no se manda nada.
local sprintRemote: RemoteEvent? = nil
local held = false -- ¿se está pidiendo correr ahora?
local heldInput: InputObject? = nil -- el dedo o clic que mantiene el botón
local heldChanged: RBXScriptConnection? = nil -- vigila cuándo se suelta ese dedo
local staminaBar: BillboardGui? = nil
local staminaFill: Frame? = nil

-- El ÚNICO sitio que manda RequestSprint: solo si el valor cambió.
local function setHeld(on: boolean)
	if held == on then
		return
	end
	held = on
	local remote = sprintRemote
	if remote then
		remote:FireServer(on)
	end
end

-- Olvida el dedo del botón (y su vigilancia).
local function forgetInput()
	heldInput = nil
	local connection = heldChanged
	if connection then
		heldChanged = nil
		connection:Disconnect()
	end
end

-- Olvida todo sin avisar (el servidor ya llenó y paró).
local function resetHeld()
	held = false
	forgetInput()
end

local function isPressInput(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function onButtonInput(input: InputObject)
	if not isPressInput(input) or input.UserInputState ~= Enum.UserInputState.Begin then
		return
	end
	if heldInput then
		return -- ya hay un dedo manteniéndolo
	end
	heldInput = input
	setHeld(true)
	-- Se suelta cuando ESE dedo termina, aunque ya no esté sobre el botón.
	heldChanged = input.Changed:Connect(function()
		if input.UserInputState == Enum.UserInputState.End and heldInput == input then
			forgetInput()
			setHeld(false) -- aquí sí se avisa: el jugador soltó el botón
		end
	end)
end

local function onKey(
	_: string,
	inputState: Enum.UserInputState,
	_: InputObject
): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin then
		setHeld(true)
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		setHeld(false)
	end
	return Enum.ContextActionResult.Sink
end

-- ¿Debe verse el botón? Personaje vivo, no atrapado y fuera de los resultados.
local function shouldShow(): boolean
	local player = Players.LocalPlayer
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	if player:GetAttribute(Attributes.STATE) == "Atrapado" then
		return false
	end
	return ReplicatedStorage:GetAttribute(Attributes.PHASE) ~= "Results"
end

local function refresh()
	local gui = hud
	if not gui then
		return
	end
	local visible = shouldShow()
	if gui.Enabled and not visible then
		resetHeld() -- el servidor ya paró; no se manda nada
	end
	gui.Enabled = visible
end

local function place(button: TextButton, screenGui: ScreenGui)
	if screenGui.AbsoluteSize.Y <= 0 then
		return
	end
	local pos, size = TouchLayout.sprintRect(screenGui)
	button.SizeConstraint = Enum.SizeConstraint.RelativeXY
	button.Size = UDim2.fromOffset(size.X, size.Y)
	button.Position = UDim2.fromOffset(pos.X + size.X, pos.Y + size.Y)
end

-- Muestra la energía actual en la barra (se oculta si está llena o sin personaje).
local function updateStaminaBar()
	local bar, fill = staminaBar, staminaFill
	if not bar or not fill then
		return
	end
	local value = Players.LocalPlayer:GetAttribute(Attributes.STAMINA)
	if typeof(value) ~= "number" or value ~= value then
		bar.Enabled = false
		return
	end
	local stamina = math.clamp(value, 0, 1)
	TweenService:Create(
		fill,
		TweenInfo.new(Config.SPRINT_TICK, Enum.EasingStyle.Linear),
		{ Size = UDim2.fromScale(stamina, 1) }
	):Play()
	fill.BackgroundColor3 = if stamina < LOW_STAMINA
		then UiTheme.Colors.Red
		else UiTheme.Colors.Yellow
	bar.Enabled = stamina < FULL_STAMINA and bar.Adornee ~= nil
end

-- Crea la barra una sola vez; se pega al personaje en onCharacter.
local function createStaminaBar(playerGui: Instance)
	local bar = Instance.new("BillboardGui")
	bar.Name = "StaminaBar"
	bar.ResetOnSpawn = false
	bar.AlwaysOnTop = true
	bar.LightInfluence = 0
	bar.Size = BAR_SIZE
	bar.StudsOffset = BAR_OFFSET
	bar.Enabled = false

	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = UiTheme.Colors.Panel
	back.BorderSizePixel = 0
	back.Parent = bar
	UiTheme.corner(back, UiTheme.Radius.Pill)
	UiTheme.stroke(back)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = UiTheme.Colors.Yellow
	fill.BorderSizePixel = 0
	fill.Parent = back
	UiTheme.corner(fill, UiTheme.Radius.Pill)

	bar.Parent = playerGui
	staminaBar = bar
	staminaFill = fill
end

function SprintController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = UiTheme.screenGui("SprintHud", 3)
	screenGui.Enabled = false

	local button = ActionButton.create(screenGui, {
		name = "SprintButton",
		title = BUTTON_TITLE,
		color = UiTheme.Colors.Orange,
		position = UDim2.fromScale(0.7, 0.9),
		sizeFraction = 0.2,
		touchOnly = true,
	})
	-- Se recoloca si cambia el tamaño de la pantalla (girar el teléfono).
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		place(button, screenGui)
	end)
	screenGui.Parent = playerGui
	place(button, screenGui)
	button.InputBegan:Connect(onButtonInput)

	hud = screenGui
	createStaminaBar(playerGui)
end

function SprintController.Start()
	-- Start no espera: el remote se busca en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.REQUEST_SPRINT)
		if remote:IsA("RemoteEvent") then
			sprintRemote = remote
		else
			warn("[SprintController] RequestSprint no es un RemoteEvent:", remote.ClassName)
		end
	end)

	-- Shift y L3 siempre enlazados (en el lobby también se corre).
	ContextActionService:BindActionAtPriority(
		ACTION_NAME,
		onKey,
		false,
		Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.LeftShift,
		Enum.KeyCode.ButtonL3
	)

	-- Si se pierde el End de la tecla (Alt-Tab o escribir en el chat), se suelta y se avisa.
	local function release()
		forgetInput()
		setHeld(false)
	end
	UserInputService.WindowFocusReleased:Connect(release)
	UserInputService.TextBoxFocused:Connect(release)

	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(Attributes.STAMINA):Connect(updateStaminaBar)
	player:GetAttributeChangedSignal(Attributes.STATE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(refresh)

	-- Pega la barra al personaje (con su propia espera, en otro hilo).
	local function attachBar(character: Model)
		local bar = staminaBar
		if not bar then
			return
		end
		bar.Adornee = nil
		bar.Enabled = false
		local root = character:WaitForChild("HumanoidRootPart", ROOT_WAIT)
		if root and root:IsA("BasePart") and player.Character == character then
			bar.Adornee = root
			updateStaminaBar()
		end
	end

	local function onCharacter(character: Model)
		resetHeld() -- al reaparecer, el servidor ya llenó y paró
		task.spawn(attachBar, character) -- la espera de la raíz no frena el resto
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(refresh)
		end
		refresh()
	end
	player.CharacterAdded:Connect(onCharacter)
	local existing = player.Character
	if existing then
		task.spawn(onCharacter, existing)
	end
	refresh()
end

return SprintController
