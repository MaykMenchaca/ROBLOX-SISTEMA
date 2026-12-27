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
local HumanNpcTargets = require(script.Parent.Parent.HumanNpcTargets)
local AnimationPlayer = require(script.Parent.Parent.AnimationPlayer)
local ActionButtonFx = require(script.Parent.Parent.ActionButtonFx)
local UiIcons = require(script.Parent.Parent.UiIcons)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

-- Constantes del botón AGARRAR.
local ACTION_NAME = "Grab"
local BUTTON_TITLE = "AGARRAR"
local KEY_HINT = "E"
local BUTTON_SCREEN_FRACTION = 0.18 -- lado del botón = fracción del alto de la pantalla
local LOOK_INTERVAL = 0.1 -- cada cuánto se revisa el brillo (segundos)

local Colors = UiTheme.Colors

local GrabButtonController = {}

local hud: ScreenGui? = nil
local grabButton: TextButton? = nil
-- Dibujo y efectos del botón.
local fx: ActionButtonFx.ActionButtonFx? = nil
-- El remote llega después (lo crea el servidor); mientras sea nil, los toques se ignoran.
local grabRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras el botón se ve; nil = está oculto.
local visibleTrove: TroveObject? = nil
-- Tiempo acumulado desde la última revisión del brillo.
local lookElapsed = math.huge
-- Hora (os.clock) hasta la que el botón muestra su espera.
local waitUntil = 0
-- Marca verde sobre el humano al alcance y el personaje que la lleva.
local mark: Highlight? = nil
local markedCharacter: Model? = nil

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

-- A quién se agarraría ahora: el jugador humano más cercano o, si no hay, un humano del mapa.
-- Solo lee atributos y posiciones (solo visual).
local function findTarget(): Model?
	local localPlayer = Players.LocalPlayer
	local myRoot = getRoot(localPlayer.Character)
	if not myRoot then
		return nil
	end
	local targets: { Player } = {}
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
				table.insert(targets, other)
				table.insert(candidates, { id = #targets, position = root.Position })
			end
		end
	end
	local index = GrabRules.nearestInRange(myRoot.Position, candidates, Config.GRAB_DISTANCE)
	if index then
		return targets[index].Character
	end
	return HumanNpcTargets.nearest(myRoot.Position, Config.GRAB_DISTANCE)
end

-- Marca en verde al humano que se agarraría ahora (solo lo ve este zombie); nil = quita la marca.
-- Occluded: no se ve a través de paredes, así no sirve para espiar.
local function setTargetMark(character: Model?)
	if character == markedCharacter then
		return
	end
	markedCharacter = character
	if mark then
		mark:Destroy()
		mark = nil
	end
	if character then
		local highlight = Instance.new("Highlight")
		highlight.Name = "GrabTargetMark"
		highlight.Adornee = character
		highlight.FillColor = Colors.Zombie
		highlight.FillTransparency = 0.75
		highlight.OutlineColor = Colors.Yellow
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = character
		mark = highlight
	end
end

-- Muestra la espera en el botón. Solo es visual: el servidor lleva la espera real.
local function startWait(seconds: number)
	waitUntil = os.clock() + seconds
	local effects = fx
	if effects then
		effects.recharge(seconds)
	end
end

-- El ÚNICO sitio que pide agarrar (lo usan el botón y el teclado/mando).
local function sendGrab()
	local remote = grabRemote
	if not remote then
		return
	end
	local effects = fx
	if effects and os.clock() >= waitUntil then
		effects.press()
		local localPlayer = Players.LocalPlayer
		if localPlayer:GetAttribute(Attributes.STATE) == "Libre" and not findTarget() then
			-- Nadie al alcance: mano que se sacude y espera corta (la de verdad la lleva el servidor).
			effects.miss()
			startWait(Config.GRAB_MISS_COOLDOWN)
		end
	end
	-- Sin argumentos: el servidor elige a quién agarrar con sus propias posiciones.
	remote:FireServer()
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
		lookElapsed = math.huge -- al volver a mostrarse se revisa en el primer cuadro
		waitUntil = 0
		setTargetMark(nil)
		local effects = fx
		if effects then
			effects.reset()
		end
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
		color = Colors.Panel,
		position = UDim2.fromScale(0.95, 0.6),
		sizeFraction = BUTTON_SCREEN_FRACTION,
		keyHint = KEY_HINT,
	})

	screenGui.Parent = playerGui
	hud = screenGui
	grabButton = button
	local hand, paintHand = UiIcons.zombieHand()
	fx = ActionButtonFx.create(button, {
		title = BUTTON_TITLE,
		accent = Colors.Zombie,
		icon = hand,
		paintIcon = function(iconColor: Color3)
			paintHand(iconColor)
		end,
	})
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
	local wasGrabbing = false
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.STATE):Connect(function()
		if Players.LocalPlayer:GetAttribute(Attributes.STATE) == "Agarrando" then
			wasGrabbing = true
			AnimationPlayer.play("ZombieGrab", true)
		else
			if wasGrabbing and visibleTrove then
				startWait(Config.GRAB_COOLDOWN) -- al terminar un agarre hay que esperar
			end
			wasGrabbing = false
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
		local effects = fx
		if not visible or not effects then
			return
		end
		effects.step(os.clock())

		-- El brillo se revisa ~10 veces por segundo, no en cada cuadro.
		lookElapsed += dt
		if lookElapsed < LOOK_INTERVAL then
			return
		end
		lookElapsed = 0

		if Players.LocalPlayer:GetAttribute(Attributes.STATE) ~= "Libre" then
			setTargetMark(nil)
			effects.setLook("blocked")
		else
			local target = findTarget()
			setTargetMark(target)
			effects.setLook(if target then "glow" else "idle")
		end
	end)
end

return GrabButtonController
