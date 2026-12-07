--!strict
-- Rescate (lado del cliente): si eres Humano, estás Libre y tienes cerca a alguien
-- Atrapado, muestra un botón ¡RESCATAR!.
-- El cliente solo PIDE rescatar (RequestRescue, sin argumentos) y MUESTRA el botón;
-- a quién se rescata, la distancia real y el impulso los decide el servidor.
-- UI de prueba: el aro y los efectos llegan en la subfase 3.5.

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
local ACTION_NAME = "Rescue"
local BUTTON_TITLE = "¡RESCATAR!"
local KEY_HINT = "E"
local BUTTON_SCREEN_FRACTION = 0.24 -- lado del botón = fracción del alto de la pantalla

local RescueController = {}

local hud: ScreenGui? = nil
local rescueButton: TextButton? = nil
-- El remote llega después (lo crea el servidor); mientras sea nil, los toques se ignoran.
local rescueRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras el botón se ve; nil = está oculto.
local visibleTrove: TroveObject? = nil

-- Devuelve la raíz (HumanoidRootPart) de un personaje, o nil si no existe.
local function getRoot(character: Model?): BasePart?
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- ¿Se debe ver el botón? Solo lee atributos que pone el servidor y posiciones.
-- No decide nada: si el servidor dice que no, el toque simplemente no hace nada.
local function shouldShow(): boolean
	local localPlayer = Players.LocalPlayer
	if localPlayer:GetAttribute(Attributes.ROL) ~= "Humano" then
		return false
	end
	if localPlayer:GetAttribute(Attributes.STATE) ~= "Libre" then
		return false
	end

	local character = localPlayer.Character
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	local myRoot = getRoot(character)
	if not myRoot then
		return false
	end

	-- Otros jugadores atrapados cuya barra todavía no se llenó.
	local now = workspace:GetServerTimeNow()
	local candidates: { GrabRules.Candidate } = {}
	for _, other in Players:GetPlayers() do
		if other ~= localPlayer and other:GetAttribute(Attributes.STATE) == "Atrapado" then
			local endsAt = other:GetAttribute(Attributes.GRAB_ENDS_AT)
			if typeof(endsAt) == "number" and not GrabRules.isDecided(endsAt, now) then
				local root = getRoot(other.Character)
				if root then
					table.insert(candidates, { id = other.UserId, position = root.Position })
				end
			end
		end
	end
	if #candidates == 0 then
		return false
	end

	-- Sin margen extra: la tolerancia por latencia la pone el servidor.
	return GrabRules.nearestInRange(myRoot.Position, candidates, Config.RESCUE_DISTANCE) ~= nil
end

-- El ÚNICO sitio que pide rescatar (lo usan el botón y el teclado/mando).
local function sendRescue()
	local remote = rescueRemote
	if remote then
		-- Sin argumentos: el servidor elige a quién rescatar con sus propias posiciones.
		remote:FireServer()
	end
end

-- Se llama al pulsar E o X del mando.
local function onAction(
	_: string,
	inputState: Enum.UserInputState,
	_: InputObject
): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin then
		sendRescue()
	end
	return Enum.ContextActionResult.Sink
end

local function show()
	local trove = Trove.new()
	visibleTrove = trove

	-- createTouchButton = false: usamos nuestro propio botón grande.
	ContextActionService:BindActionAtPriority(
		ACTION_NAME,
		onAction,
		false,
		Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.E,
		Enum.KeyCode.ButtonX
	)
	trove:Add(function()
		ContextActionService:UnbindAction(ACTION_NAME)
	end)

	local button = rescueButton
	if button then
		trove:Connect(button.Activated, sendRescue)
	end

	local gui = hud
	if gui then
		gui.Enabled = true
		trove:Add(function()
			gui.Enabled = false
		end)
	end
end

local function hide()
	local trove = visibleTrove
	if trove then
		visibleTrove = nil
		trove:Clean()
	end
end

function RescueController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RescueHud"
	screenGui.ResetOnSpawn = false
	screenGui.Enabled = false

	-- Botón ¡RESCATAR! grande y cuadrado a la derecha, POR ENCIMA del botón de saltar.
	-- RelativeYY: su lado es una fracción del ALTO de la pantalla.
	-- Visible en todos los dispositivos (en PC también se puede hacer clic).
	local button = Instance.new("TextButton")
	button.Name = "RescueButton"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.fromScale(0.95, 0.6)
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.Size = UDim2.fromScale(BUTTON_SCREEN_FRACTION, BUTTON_SCREEN_FRACTION)
	button.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.TextScaled = true
	button.Font = Enum.Font.BuilderSansBold
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextStrokeTransparency = 0.3
	button.Text = BUTTON_TITLE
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

	-- Pista pequeña de la tecla (solo si hay teclado).
	local keyHint = Instance.new("TextLabel")
	keyHint.Name = "KeyHint"
	keyHint.Position = UDim2.fromScale(0.06, 0.06)
	keyHint.Size = UDim2.fromScale(0.22, 0.22)
	keyHint.BackgroundTransparency = 1
	keyHint.TextScaled = true
	keyHint.Font = Enum.Font.BuilderSansBold
	keyHint.TextColor3 = Color3.new(1, 1, 1)
	keyHint.TextStrokeTransparency = 0.3
	keyHint.Text = KEY_HINT
	keyHint.Visible = UserInputService.KeyboardEnabled
	keyHint.Parent = button

	screenGui.Parent = playerGui
	hud = screenGui
	rescueButton = button
end

function RescueController.Start()
	-- Start no espera: el remote se busca en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.REQUEST_RESCUE)
		if remote:IsA("RemoteEvent") then
			rescueRemote = remote
		else
			warn("[RescueController] RequestRescue no es un RemoteEvent:", remote.ClassName)
		end
	end)

	-- Cada cuadro revisa si hay alguien a quien rescatar (solo muestra; no decide nada).
	RunService.Heartbeat:Connect(function()
		local visible = shouldShow()
		if visible and not visibleTrove then
			show()
		elseif not visible and visibleTrove then
			hide()
		end
	end)
end

return RescueController
