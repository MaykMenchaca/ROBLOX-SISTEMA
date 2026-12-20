--!strict
-- Agarre (lado del cliente): cuando el servidor te pone "Atrapado", muestra un botón
-- FORCEJEAR y una barra que se llena hasta la conversión.
-- El cliente solo PIDE forcejear (RequestStruggle, sin argumentos) y MUESTRA la barra;
-- quién gana y cuánto atrasa cada toque lo decide el servidor.
-- La barra la dibuja ConversionBar con un tween (sin trabajo cada cuadro).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local ActionButton = require(script.Parent.Parent.ActionButton)
local AnimationPlayer = require(script.Parent.Parent.AnimationPlayer)
local ConversionBar = require(script.Parent.Parent.ConversionBar)
local UiTheme = require(script.Parent.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

-- Constantes de la UI del atrapado.
local ACTION_NAME = "Struggle"
local BUTTON_TITLE = "¡FORCEJEAR!"
local HINT_TEXT = "¡Te atraparon! Forcejea"
local BUTTON_SCREEN_FRACTION = 0.22 -- lado del botón táctil = fracción del alto de la pantalla

-- Barra arriba al centro, en píxeles fijos JUSTO debajo de la fila de arriba (fase y
-- monedas: 6 px de margen + 72 px de alto máximo), para que nunca la tapen en teléfonos bajos.
local BAR_TOP = 6 + 72 + 12
local BAR_HEIGHT = 18
local SCREEN_STYLE: ConversionBar.Style = {
	anchorPoint = Vector2.new(0.5, 0),
	position = UDim2.new(0.5, 0, 0, BAR_TOP),
	size = UDim2.new(0.6, 0, 0, BAR_HEIGHT),
}

local GrabController = {}

local hud: ScreenGui? = nil
local struggleButton: TextButton? = nil
-- El remote llega después (lo crea el servidor); mientras sea nil, los toques se ignoran.
local struggleRemote: RemoteEvent? = nil
-- Trove de lo que existe solo mientras estás atrapado; nil = no está activo.
local activeTrove: TroveObject? = nil

-- El ÚNICO sitio que pide forcejear (lo usan el botón táctil y el teclado/mando).
local function sendStruggle()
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
			local endsAt = Players.LocalPlayer:GetAttribute(Attributes.GRAB_ENDS_AT)
			if typeof(endsAt) == "number" then
				bar:update(endsAt)
			end
		end
		trove:Connect(
			Players.LocalPlayer:GetAttributeChangedSignal(Attributes.GRAB_ENDS_AT),
			updateBar
		)
		-- Llamada inicial: el State puede llegar antes o después que GrabEndsAt.
		updateBar()
	end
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

	-- Botón FORCEJEAR grande y cuadrado abajo a la derecha (móvil primero).
	-- Solo se ve en pantallas táctiles; con teclado o mando se usa Espacio o A.
	local button = ActionButton.create(screenGui, {
		name = "StruggleButton",
		title = BUTTON_TITLE,
		color = Color3.fromRGB(255, 170, 40),
		position = UDim2.fromScale(0.95, 0.9),
		sizeFraction = BUTTON_SCREEN_FRACTION,
		touchOnly = true,
	})

	screenGui.Parent = playerGui
	hud = screenGui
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
