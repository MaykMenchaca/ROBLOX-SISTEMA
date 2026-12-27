--!strict
-- Rescate (lado del cliente): si eres Humano, estás Libre y tienes cerca a alguien
-- Atrapado, muestra un botón ¡RESCATAR! y un aro amarillo sobre ese atrapado.
-- El cliente solo PIDE rescatar (RequestRescue, sin argumentos) y MUESTRA el botón;
-- a quién se rescata, la distancia real y el impulso los decide el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local GrabRules = require(Shared:WaitForChild("GrabRules"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local ActionButton = require(script.Parent.Parent.ActionButton)
local HumanNpcTargets = require(script.Parent.Parent.HumanNpcTargets)
local ActionButtonFx = require(script.Parent.Parent.ActionButtonFx)
local UiIcons = require(script.Parent.Parent.UiIcons)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

-- Constantes del botón ¡RESCATAR!.
local ACTION_NAME = "Rescue"
local BUTTON_TITLE = "¡RESCATAR!"
local KEY_HINT = "E"
local BUTTON_SCREEN_FRACTION = 0.18 -- lado del botón = fracción del alto de la pantalla

-- Práctica (5.5): un muñeco atrapado que solo existe en esta pantalla. Mientras esté puesta,
-- el botón rescata al muñeco y no se le pide nada al servidor.
export type Practice = { character: Model, onRescue: () -> () }

local RescueController = {}

local hud: ScreenGui? = nil
local rescueButton: TextButton? = nil
-- Dibujo y efectos del botón (solo se ve cuando hay alguien a quien rescatar: siempre brilla).
local fx: ActionButtonFx.ActionButtonFx? = nil
-- El remote llega después (lo crea el servidor); mientras sea nil, los toques se ignoran.
local rescueRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras el botón se ve; nil = está oculto.
local visibleTrove: TroveObject? = nil
-- Aro amarillo: a qué personaje marca ahora y el Trove que lo borra.
local ringCharacter: Model? = nil
local ringTrove: TroveObject? = nil
local RING_COLOR = UiTheme.Colors.Yellow
local practice: Practice? = nil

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

-- ¿Está el muñeco de práctica al alcance? (la misma distancia que en la partida)
local function practiceInRange(target: Practice): boolean
	local myRoot = getRoot(Players.LocalPlayer.Character)
	local root = getRoot(target.character)
	return myRoot ~= nil
		and root ~= nil
		and (myRoot.Position - root.Position).Magnitude <= Config.RESCUE_DISTANCE
end

-- ¿A quién rescataría? El personaje del atrapado más cercano en rango o, si no hay, un humano
-- del mapa; nil = sin botón.
-- Solo lee atributos que pone el servidor y posiciones. No decide nada: si el
-- servidor dice que no, el toque simplemente no hace nada.
local function findTarget(): Model?
	local localPlayer = Players.LocalPlayer
	local practicing = practice
	if practicing then
		return if practiceInRange(practicing) then practicing.character else nil
	end
	if localPlayer:GetAttribute(Attributes.ROL) ~= "Humano" then
		return nil
	end
	if localPlayer:GetAttribute(Attributes.STATE) ~= "Libre" then
		return nil
	end

	local character = localPlayer.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local myRoot = getRoot(character)
	if not myRoot then
		return nil
	end

	-- Otros jugadores atrapados cuya barra todavía no se llenó.
	-- El `id` de cada candidato es su posición en `targets` (lista paralela).
	local now = workspace:GetServerTimeNow()
	local candidates: { GrabRules.Candidate } = {}
	local targets: { Player } = {}
	for _, other in Players:GetPlayers() do
		if other ~= localPlayer and other:GetAttribute(Attributes.STATE) == "Atrapado" then
			local endsAt = other:GetAttribute(Attributes.GRAB_ENDS_AT)
			if typeof(endsAt) == "number" and not GrabRules.isDecided(endsAt, now) then
				local root = getRoot(other.Character)
				if root then
					table.insert(targets, other)
					table.insert(candidates, { id = #targets, position = root.Position })
				end
			end
		end
	end
	-- Sin margen extra: la tolerancia por latencia la pone el servidor.
	local index = GrabRules.nearestInRange(myRoot.Position, candidates, Config.RESCUE_DISTANCE)
	if index == nil then
		return HumanNpcTargets.nearest(myRoot.Position, Config.RESCUE_DISTANCE)
	end
	return targets[index].Character
end

-- Pone el aro amarillo sobre `character` (o lo quita con nil). Solo rehace el aro si
-- el personaje cambia. Es el ÚNICO Highlight que crea el cliente.
local function setRing(character: Model?)
	if character == ringCharacter then
		return
	end
	local oldTrove = ringTrove
	ringTrove = nil
	ringCharacter = character
	if oldTrove then
		oldTrove:Destroy()
	end

	if not character then
		return
	end
	-- Se crea uno nuevo cada vez: un Highlight destruido no se puede reutilizar.
	local trove = Trove.new()
	local ring = Instance.new("Highlight")
	ring.Name = "RescueRing"
	ring.Adornee = character
	ring.FillTransparency = 1 -- sin relleno: solo el contorno
	ring.OutlineColor = RING_COLOR
	ring.OutlineTransparency = 0
	ring.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	trove:Add(ring)
	ring.Parent = character
	ringTrove = trove
end

-- El ÚNICO sitio que pide rescatar (lo usan el botón y el teclado/mando).
local function sendRescue()
	local remote = rescueRemote
	local effects = fx
	if effects then
		effects.press()
	end
	local practicing = practice
	if practicing then
		practicing.onRescue()
	elseif remote then
		-- Sin argumentos: el servidor elige a quién rescatar con sus propias posiciones.
		remote:FireServer()
	end
end

local function show()
	local trove = Trove.new()
	visibleTrove = trove

	-- Botón y teclas (E y X del mando) piden rescatar mientras se ve.
	local button = rescueButton
	if button then
		ActionButton.bind(
			trove,
			button,
			ACTION_NAME,
			{ Enum.KeyCode.E, Enum.KeyCode.ButtonX },
			sendRescue
		)
	end

	local effects = fx
	if effects then
		effects.setLook("glow")
		trove:Add(effects.reset)
		trove:Connect(RunService.Heartbeat, function()
			effects.step(os.clock())
		end)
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

-- Pone o quita (nil) el muñeco de práctica. Lo usa TutorialController.
function RescueController.setPractice(target: Practice?)
	practice = target
end

function RescueController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = UiTheme.screenGui("RescueHud", 1)
	screenGui.Enabled = false

	-- Botón ¡RESCATAR! grande y cuadrado a la derecha, POR ENCIMA del botón de saltar.
	-- RelativeYY: su lado es una fracción del ALTO de la pantalla.
	-- Visible en todos los dispositivos (en PC también se puede hacer clic).
	local button = ActionButton.create(screenGui, {
		name = "RescueButton",
		title = BUTTON_TITLE,
		color = UiTheme.Colors.Panel,
		position = UDim2.fromScale(0.95, 0.6),
		sizeFraction = BUTTON_SCREEN_FRACTION,
		keyHint = KEY_HINT,
	})

	screenGui.Parent = playerGui
	hud = screenGui
	rescueButton = button
	local ring, paintRing = UiIcons.lifeRing()
	fx = ActionButtonFx.create(button, {
		title = BUTTON_TITLE,
		accent = UiTheme.Colors.Orange,
		icon = ring,
		paintIcon = paintRing,
	})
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
	-- El aro sigue al botón: si el botón se oculta, el aro se va también.
	RunService.Heartbeat:Connect(function()
		local target = findTarget()
		if target and not visibleTrove then
			show()
		elseif not target and visibleTrove then
			hide()
		end
		setRing(target)
	end)
end

return RescueController
