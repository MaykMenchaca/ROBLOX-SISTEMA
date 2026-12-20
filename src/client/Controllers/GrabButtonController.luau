--!strict
-- Botón AGARRAR (lado del cliente): si eres Zombie y la ronda está en marcha, muestra un
-- botón grande (tecla E en PC). Brilla cuando hay un humano libre al alcance.
-- El cliente solo PIDE agarrar (RequestGrab, sin argumentos) y MUESTRA el brillo;
-- a quién se agarra, la distancia real y los tiempos de espera los decide el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local BuffRules = require(Shared:WaitForChild("BuffRules"))
local Config = require(Shared:WaitForChild("Config"))
local GrabRules = require(Shared:WaitForChild("GrabRules"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local ActionButton = require(script.Parent.Parent.ActionButton)
local AnimationPlayer = require(script.Parent.Parent.AnimationPlayer)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

-- Constantes del botón AGARRAR.
local ACTION_NAME = "Grab"
local BUTTON_TITLE = "AGARRAR"
local KEY_HINT = "E"
local BUTTON_SCREEN_FRACTION = 0.18 -- lado del botón = fracción del alto de la pantalla
local GLOW_STROKE = 5 -- grosor del borde cuando hay objetivo (píxeles)
local GLOW_BOUNCE = 1.12 -- rebote al encenderse
local LOOK_INTERVAL = 0.1 -- cada cuánto se revisa el brillo (segundos)

local Colors = UiTheme.Colors
local COLOR_IDLE = UiTheme.darken(Colors.Zombie, 0.35) -- sin objetivo
local COLOR_GLOW = Colors.Zombie -- con objetivo
local COLOR_BLOCKED = Colors.Gray -- no estás Libre

local GrabButtonController = {}

local hud: ScreenGui? = nil
local grabButton: TextButton? = nil
local buttonStroke: UIStroke? = nil
local bounceScale: UIScale? = nil
-- El remote llega después (lo crea el servidor); mientras sea nil, los toques se ignoran.
local grabRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras el botón se ve; nil = está oculto.
local visibleTrove: TroveObject? = nil
-- Último aspecto escrito (para tocar propiedades solo cuando cambian).
local lastLook: string? = nil
-- Tiempo acumulado desde la última revisión del brillo.
local lookElapsed = 0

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

-- ¿Debe verse el botón? Zombie, ronda en marcha y personaje vivo.
local function shouldShow(): boolean
	local localPlayer = Players.LocalPlayer
	if localPlayer:GetAttribute(Attributes.ROL) ~= "Zombie" then
		return false
	end
	if ReplicatedStorage:GetAttribute(Attributes.PHASE) ~= "Round" then
		return false
	end
	local character = localPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return humanoid ~= nil and humanoid.Health > 0
end

-- ¿Hay un humano libre al alcance? Solo lee atributos y posiciones (solo visual).
local function hasTarget(): boolean
	local localPlayer = Players.LocalPlayer
	local myRoot = getRoot(localPlayer.Character)
	if not myRoot then
		return false
	end
	local candidates: { GrabRules.Candidate } = {}
	for _, other in Players:GetPlayers() do
		if
			other ~= localPlayer
			and other:GetAttribute(Attributes.ROL) == "Humano"
			and other:GetAttribute(Attributes.STATE) == "Libre"
			and not BuffRules.isShielded(
				other:GetAttribute(Attributes.SHIELD_UNTIL),
				workspace:GetServerTimeNow()
			)
		then
			local root = getRoot(other.Character)
			if root then
				table.insert(candidates, { id = #candidates + 1, position = root.Position })
			end
		end
	end
	if #candidates == 0 then
		return false
	end
	return GrabRules.nearestInRange(myRoot.Position, candidates, Config.GRAB_DISTANCE) ~= nil
end

-- Pinta el botón según el aspecto ("glow", "idle" o "blocked"); solo si cambió.
local function applyLook(look: string)
	if look == lastLook then
		return
	end
	lastLook = look
	local button = grabButton
	local stroke = buttonStroke
	if not button or not stroke then
		return
	end
	if look == "glow" then
		button.BackgroundColor3 = COLOR_GLOW
		stroke.Color = Colors.Yellow
		stroke.Thickness = GLOW_STROKE
		local scale = bounceScale
		if scale then
			UiTheme.bounce(scale, GLOW_BOUNCE) -- solo al encenderse
		end
	else
		button.BackgroundColor3 = if look == "blocked" then COLOR_BLOCKED else COLOR_IDLE
		stroke.Color = Colors.Outline
		stroke.Thickness = UiTheme.STROKE
	end
end

-- El ÚNICO sitio que pide agarrar (lo usan el botón y el teclado/mando).
local function sendGrab()
	local remote = grabRemote
	if remote then
		-- Sin argumentos: el servidor elige a quién agarrar con sus propias posiciones.
		remote:FireServer()
	end
end

local function show()
	local trove = Trove.new()
	visibleTrove = trove

	local button = grabButton
	if button then
		ActionButton.bind(
			trove,
			button,
			ACTION_NAME,
			{ Enum.KeyCode.E, Enum.KeyCode.ButtonX },
			sendGrab
		)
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
		lastLook = nil -- al volver a mostrarse se repinta (y rebota si hay objetivo)
		trove:Clean()
	end
end

function GrabButtonController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = UiTheme.screenGui("GrabHud", 1)
	screenGui.Enabled = false

	-- Mismo sitio que RESCATAR: nunca se ven a la vez (uno es Zombie, el otro Humano).
	local button = ActionButton.create(screenGui, {
		name = "GrabButton",
		title = BUTTON_TITLE,
		color = COLOR_IDLE,
		position = UDim2.fromScale(0.95, 0.6),
		sizeFraction = BUTTON_SCREEN_FRACTION,
		keyHint = KEY_HINT,
	})

	screenGui.Parent = playerGui
	hud = screenGui
	grabButton = button
	buttonStroke = button:FindFirstChildOfClass("UIStroke")
	local scale = button:FindFirstChild("BounceScale")
	if scale and scale:IsA("UIScale") then
		bounceScale = scale
	end
end

function GrabButtonController.Start()
	-- Start no espera: el remote se busca en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.REQUEST_GRAB)
		if remote:IsA("RemoteEvent") then
			grabRemote = remote
		else
			warn("[GrabButtonController] RequestGrab no es un RemoteEvent:", remote.ClassName)
		end
	end)

	-- El zombie sacude a su víctima mientras dura el agarre (id vacío = no pasa nada).
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.STATE):Connect(function()
		if Players.LocalPlayer:GetAttribute(Attributes.STATE) == "Agarrando" then
			AnimationPlayer.play("ZombieGrab", true)
		else
			AnimationPlayer.stop("ZombieGrab")
		end
	end)

	RunService.Heartbeat:Connect(function(dt: number)
		local visible = shouldShow()
		if visible and not visibleTrove then
			show()
		elseif not visible and visibleTrove then
			hide()
		end
		if not visible then
			return
		end

		-- El brillo se revisa ~10 veces por segundo, no en cada cuadro.
		lookElapsed += dt
		if lookElapsed < LOOK_INTERVAL and lastLook ~= nil then
			return
		end
		lookElapsed = 0

		if Players.LocalPlayer:GetAttribute(Attributes.STATE) ~= "Libre" then
			applyLook("blocked")
		elseif hasTarget() then
			applyLook("glow")
		else
			applyLook("idle")
		end
	end)
end

return GrabButtonController
