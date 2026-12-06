--!strict
-- Agarre (lado del cliente): cuando el servidor te pone "Atrapado", muestra un botón
-- FORCEJEAR y una barra que se llena hasta la conversión.
-- El cliente solo PIDE forcejear (RequestStruggle, sin argumentos) y MUESTRA la barra;
-- quién gana y cuánto atrasa cada toque lo decide el servidor.
-- UI de prueba: la barra bonita y los efectos llegan en la subfase 3.5.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local GrabRules = require(Shared:WaitForChild("GrabRules"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

type TroveObject = typeof(Trove.new())

-- Constantes de la UI de prueba (la definitiva es de la 3.5).
local ACTION_NAME = "Struggle"
local BUTTON_TITLE = "¡FORCEJEAR!"
local HINT_TEXT = "¡Te atraparon! Forcejea"
local BUTTON_SCREEN_FRACTION = 0.28 -- lado del botón táctil = fracción del alto de la pantalla

local GrabController = {}

local hud: ScreenGui? = nil
local fill: Frame? = nil
local struggleButton: TextButton? = nil
-- El remote llega después (lo crea el servidor); mientras sea nil, los toques se ignoran.
local struggleRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras estás atrapado; nil = no está activo.
local activeTrove: TroveObject? = nil

-- Cuánto se llenó la barra (0 a 1) según la hora del servidor.
local function currentProgress(): number
	local endsAt = Players.LocalPlayer:GetAttribute(Attributes.GRAB_ENDS_AT)
	if typeof(endsAt) ~= "number" then
		return 0
	end
	return GrabRules.progress(endsAt, workspace:GetServerTimeNow(), Config.GRAB_CONVERSION_TIME)
end

-- El ÚNICO sitio que pide forcejear (lo usan el botón táctil y el teclado/mando).
local function sendStruggle()
	local remote = struggleRemote
	if remote then
		-- Sin argumentos: el servidor no lee nada de lo que mande el cliente.
		remote:FireServer()
	end
end

-- Se llama al pulsar Espacio o A del mando.
local function onAction(
	_: string,
	inputState: Enum.UserInputState,
	_: InputObject
): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin then
		sendStruggle()
	end
	-- Sink: la tecla se "consume" (Espacio no hace saltar mientras estás atrapado).
	return Enum.ContextActionResult.Sink
end

local function activate()
	local trove = Trove.new()
	activeTrove = trove

	-- createTouchButton = false: en pantallas táctiles usamos nuestro propio botón grande.
	ContextActionService:BindActionAtPriority(
		ACTION_NAME,
		onAction,
		false,
		Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.Space,
		Enum.KeyCode.ButtonA
	)
	trove:Add(function()
		ContextActionService:UnbindAction(ACTION_NAME)
	end)

	-- Botón táctil propio (solo visible en pantallas táctiles).
	local button = struggleButton
	if button then
		trove:Connect(button.Activated, sendStruggle)
	end

	local gui = hud
	if gui then
		gui.Enabled = true
		trove:Add(function()
			gui.Enabled = false
		end)
	end

	-- Cada cuadro actualiza la barra (solo muestra; no decide nada).
	trove:Connect(RunService.RenderStepped, function()
		local bar = fill
		if bar then
			bar.Size = UDim2.fromScale(currentProgress(), 1)
		end
	end)
end

-- Enciende o apaga el modo "atrapado" según el State que pone el servidor.
local function refresh()
	local isTrapped = Players.LocalPlayer:GetAttribute(Attributes.STATE) == "Atrapado"
	local trove = activeTrove
	if isTrapped and not trove then
		activate()
	elseif not isTrapped and trove then
		activeTrove = nil
		trove:Clean()
	end
end

function GrabController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "GrabHud"
	screenGui.ResetOnSpawn = false
	screenGui.Enabled = false

	-- Barra: fondo oscuro con esquinas redondeadas; todo en escala.
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.fromScale(0.5, 0.14)
	bar.Size = UDim2.fromScale(0.6, 0.04)
	bar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	bar.BorderSizePixel = 0
	bar.Parent = screenGui

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0.5, 0)
	barCorner.Parent = bar

	-- Relleno rojo claro que crece de 0 a 1 mientras dura el agarre.
	local barFill = Instance.new("Frame")
	barFill.Name = "Fill"
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = Color3.fromRGB(255, 110, 110)
	barFill.BorderSizePixel = 0
	barFill.Parent = bar

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.5, 0)
	fillCorner.Parent = barFill

	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.fromScale(0.5, 0.19)
	hint.Size = UDim2.fromScale(0.8, 0.06)
	hint.BackgroundTransparency = 1
	hint.TextScaled = true
	hint.Font = Enum.Font.BuilderSansBold
	hint.TextColor3 = Color3.new(1, 1, 1)
	hint.TextStrokeTransparency = 0.3
	hint.Text = HINT_TEXT
	hint.Parent = screenGui

	-- Texto legible en teléfonos y no gigante en PC.
	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = 14
	sizeConstraint.MaxTextSize = 36
	sizeConstraint.Parent = hint

	-- Botón FORCEJEAR grande y cuadrado abajo a la derecha (móvil primero).
	-- RelativeYY: su lado es una fracción del ALTO de la pantalla, así es igual de
	-- cómodo en teléfonos horizontales y verticales.
	local button = Instance.new("TextButton")
	button.Name = "StruggleButton"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.fromScale(0.95, 0.9)
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.Size = UDim2.fromScale(BUTTON_SCREEN_FRACTION, BUTTON_SCREEN_FRACTION)
	button.BackgroundColor3 = Color3.fromRGB(255, 170, 40)
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.TextScaled = true
	button.Font = Enum.Font.BuilderSansBold
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextStrokeTransparency = 0.3
	button.Text = BUTTON_TITLE
	button.Visible = UserInputService.TouchEnabled
	button.Parent = screenGui

	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0.2, 0)
	buttonCorner.Parent = button

	local buttonAspect = Instance.new("UIAspectRatioConstraint")
	buttonAspect.AspectRatio = 1
	buttonAspect.Parent = button

	local buttonTextSize = Instance.new("UITextSizeConstraint")
	buttonTextSize.MinTextSize = 18
	buttonTextSize.MaxTextSize = 48
	buttonTextSize.Parent = button

	screenGui.Parent = playerGui
	hud = screenGui
	fill = barFill
	struggleButton = button
end

function GrabController.Start()
	-- Start no espera: el remote se busca en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.REQUEST_STRUGGLE)
		if remote:IsA("RemoteEvent") then
			struggleRemote = remote
		else
			warn("[GrabController] RequestStruggle no es un RemoteEvent:", remote.ClassName)
		end
	end)

	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.STATE):Connect(refresh)
	refresh()
end

return GrabController
