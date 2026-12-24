--!strict
-- Agarre (lado del cliente): cuando el servidor te pone "Atrapado", muestra un botón
-- FORCEJEAR y una barra que se llena hasta la conversión.
-- El cliente solo PIDE forcejear (RequestStruggle, sin argumentos) y MUESTRA la barra;
-- quién gana y cuánto atrasa cada toque lo decide el servidor.
-- La barra la dibuja ConversionBar con un tween; el botón late solo mientras estás atrapado.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local ActionButton = require(script.Parent.Parent.ActionButton)
local ActionButtonFx = require(script.Parent.Parent.ActionButtonFx)
local AnimationPlayer = require(script.Parent.Parent.AnimationPlayer)
local ConversionBar = require(script.Parent.Parent.ConversionBar)
local UiIcons = require(script.Parent.Parent.UiIcons)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

-- Constantes de la UI del atrapado.
local ACTION_NAME = "Struggle"
local BUTTON_TITLE = "¡FORCEJEAR!"
local KEY_HINT = "ESPACIO"
local HINT_TEXT = "¡Forcejea y aguanta hasta que te rescaten!"
local BUTTON_SCREEN_FRACTION = 0.22 -- lado del botón = fracción del alto de la pantalla

-- Barra arriba al centro, en píxeles fijos JUSTO debajo de la fila de arriba (fase y
-- monedas: 6 px de margen + 72 px de alto máximo), para que nunca la tapen en teléfonos bajos.
local BAR_TOP = 6 + 72 + 12
local BAR_HEIGHT = 18
local SCREEN_STYLE: ConversionBar.Style = {
	anchorPoint = Vector2.new(0.5, 0),
	position = UDim2.new(0.5, 0, 0, BAR_TOP),
	size = UDim2.new(0.6, 0, 0, BAR_HEIGHT),
}

-- Práctica (5.5): un agarre de mentira que solo existe en esta pantalla. Mientras esté puesta,
-- los toques van a `onStruggle` y no se le pide nada al servidor.
type Practice = { onStruggle: () -> (), endsAt: number }

local GrabController = {}

local hud: ScreenGui? = nil
local struggleButton: TextButton? = nil
local fx: ActionButtonFx.ActionButtonFx? = nil -- dibujo y efectos del botón
-- El remote llega después (lo crea el servidor); mientras sea nil, los toques se ignoran.
local struggleRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras estás atrapado; nil = no está activo.
local activeTrove: TroveObject? = nil
local practice: Practice? = nil
-- Redibuja la barra mientras está activa (la práctica no tiene atributo que avise).
local redrawBar: (() -> ())? = nil

-- El ÚNICO sitio que pide forcejear (lo usan el botón táctil y el teclado/mando).
local function sendStruggle()
	local effects = fx
	if effects then
		effects.press()
	end
	local practicing = practice
	if practicing then
		practicing.onStruggle()
		return
	end
	local remote = struggleRemote
	if remote then
		-- Sin argumentos: el servidor no lee nada de lo que mande el cliente.
		remote:FireServer()
	end
end

local function activate()
	local trove = Trove.new()
	activeTrove = trove

	-- El cuerpo forcejea mientras dura el agarre; al soltarte se detiene (en el Trove).
	AnimationPlayer.play("HumanStruggle", true)
	trove:Add(function()
		AnimationPlayer.stop("HumanStruggle")
	end)

	-- Botón táctil y teclas (Espacio y A del mando) piden forcejear mientras estás atrapado.
	-- Mientras tanto Espacio no hace saltar (la tecla se "consume").
	local button = struggleButton
	if button then
		ActionButton.bind(
			trove,
			button,
			ACTION_NAME,
			{ Enum.KeyCode.Space, Enum.KeyCode.ButtonA },
			sendStruggle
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

		-- La barra existe solo mientras estás atrapado.
		local bar = ConversionBar.new(gui, SCREEN_STYLE)
		trove:Add(function()
			bar:destroy()
		end)

		-- Solo se actualiza cuando el servidor cambia GrabEndsAt (al agarrar y al forcejear).
		local function updateBar()
			local practicing = practice
			local endsAt = if practicing
				then practicing.endsAt
				else Players.LocalPlayer:GetAttribute(Attributes.GRAB_ENDS_AT)
			if typeof(endsAt) == "number" then
				bar:update(endsAt)
			end
		end
		trove:Connect(
			Players.LocalPlayer:GetAttributeChangedSignal(Attributes.GRAB_ENDS_AT),
			updateBar
		)
		redrawBar = updateBar
		trove:Add(function()
			redrawBar = nil
		end)
		-- Llamada inicial: el State puede llegar antes o después que GrabEndsAt.
		updateBar()
	end
end

-- Enciende o apaga el modo "atrapado" según el State que pone el servidor.
local function refresh()
	local isTrapped = practice ~= nil
		or Players.LocalPlayer:GetAttribute(Attributes.STATE) == "Atrapado"
	local trove = activeTrove
	if isTrapped and not trove then
		activate()
	elseif not isTrapped and trove then
		activeTrove = nil
		trove:Clean()
	end
end

-- Práctica: enciende la barra y el botón sin que nadie te haya agarrado de verdad.
function GrabController.startPractice(endsAt: number, onStruggle: () -> ())
	practice = { onStruggle = onStruggle, endsAt = endsAt }
	refresh()
end

-- Práctica: mueve el final de la barra (como hace el servidor en la partida).
function GrabController.updatePractice(endsAt: number)
	local practicing = practice
	if practicing then
		practicing.endsAt = endsAt
	end
	local redraw = redrawBar
	if redraw then
		redraw()
	end
end

function GrabController.stopPractice()
	practice = nil
	refresh()
end

function GrabController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = UiTheme.screenGui("GrabHud", 1)
	screenGui.Enabled = false

	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.new(0.5, 0, 0, BAR_TOP + BAR_HEIGHT + 8) -- debajo de la barra
	hint.Size = UDim2.new(0.8, 0, 0, 30)
	hint.BackgroundTransparency = 1
	hint.TextScaled = true
	hint.Font = UiTheme.Fonts.Title
	hint.TextColor3 = Color3.new(1, 1, 1)
	hint.TextStrokeTransparency = 0.3
	hint.Text = HINT_TEXT
	hint.Parent = screenGui

	-- Texto legible en teléfonos y no gigante en PC.
	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = 14
	sizeConstraint.MaxTextSize = 26
	sizeConstraint.Parent = hint

	-- Botón FORCEJEAR grande y redondo abajo a la derecha (móvil primero). En PC también se
	-- ve, con su tecla: así nadie tiene que adivinar qué presionar.
	local button = ActionButton.create(screenGui, {
		name = "StruggleButton",
		title = BUTTON_TITLE,
		color = UiTheme.Colors.Panel,
		position = UDim2.fromScale(0.95, 0.9),
		sizeFraction = BUTTON_SCREEN_FRACTION,
		keyHint = KEY_HINT,
	})

	screenGui.Parent = playerGui
	hud = screenGui
	struggleButton = button
	local chain, paintChain = UiIcons.brokenChain()
	fx = ActionButtonFx.create(button, {
		title = BUTTON_TITLE,
		accent = UiTheme.Colors.Orange,
		icon = chain,
		paintIcon = paintChain,
	})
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
