--!strict
-- Botón grande de acción (FORCEJEAR, RESCATAR) que comparten varios controladores.
-- Módulo de apoyo: el arranque no lo carga como controlador.
-- Solo dibuja y avisa; no decide nada (quien lo usa decide qué pasa al pulsarlo).

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local UiTheme = require(script.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

export type Options = {
	name: string,
	title: string,
	color: Color3,
	position: UDim2,
	sizeFraction: number, -- lado del botón = fracción del alto de la pantalla
	keyHint: string?, -- tecla que se muestra en la esquina (solo con teclado)
	touchOnly: boolean?, -- true = solo se ve en pantallas táctiles
}

-- Tamaño del texto en píxeles. El mínimo es 12 porque en un teléfono pequeño
-- en horizontal "¡FORCEJEAR!" solo cabe a unos 14 px; con un mínimo más alto
-- el texto se saldría del botón.
local MIN_TEXT_SIZE = 12
local MAX_TEXT_SIZE = 48
local PADDING = 0.08 -- margen interior en cada lado (fracción del botón)
local BOUNCE_SCALE = 0.9 -- tamaño al pulsar (rebote)
local BOUNCE_TIME = 0.15 -- segundos que tarda en volver a su tamaño

local BOUNCE_TWEEN_INFO =
	TweenInfo.new(BOUNCE_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local ActionButton = {}

-- Crea el botón dentro de `parent` y lo devuelve. No conecta nada (eso es `bind`).
function ActionButton.create(parent: ScreenGui, options: Options): TextButton
	-- Cuadrado anclado por su esquina inferior derecha.
	-- RelativeYY: su lado es una fracción del ALTO de la pantalla.
	local button = Instance.new("TextButton")
	button.Name = options.name
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = options.position
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	button.Size = UDim2.fromScale(options.sizeFraction, options.sizeFraction)
	button.BackgroundColor3 = options.color
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.TextScaled = true
	button.Font = UiTheme.Fonts.Title
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextStrokeTransparency = 0.3
	button.Text = options.title
	button.Visible = if options.touchOnly then UserInputService.TouchEnabled else true

	-- Estilo de la pantalla v2: esquinas, borde oscuro y brillo arriba.
	UiTheme.corner(button, UDim.new(0.2, 0))
	UiTheme.stroke(button)
	UiTheme.shade(button)

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = button

	local textSize = Instance.new("UITextSizeConstraint")
	textSize.MinTextSize = MIN_TEXT_SIZE
	textSize.MaxTextSize = MAX_TEXT_SIZE
	textSize.Parent = button

	-- Margen interior para que el texto no toque los bordes redondeados.
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(PADDING, 0)
	padding.PaddingBottom = UDim.new(PADDING, 0)
	padding.PaddingLeft = UDim.new(PADDING, 0)
	padding.PaddingRight = UDim.new(PADDING, 0)
	padding.Parent = button

	-- Escala que usa el rebote al pulsar (1 = tamaño normal).
	local bounceScale = Instance.new("UIScale")
	bounceScale.Name = "BounceScale"
	bounceScale.Scale = 1
	bounceScale.Parent = button

	-- Pista pequeña de la tecla (solo si hay teclado).
	local keyHintText = options.keyHint
	if keyHintText then
		local keyHint = Instance.new("TextLabel")
		keyHint.Name = "KeyHint"
		keyHint.Position = UDim2.fromScale(0.06, 0.06)
		keyHint.Size = UDim2.fromScale(0.22, 0.22)
		keyHint.BackgroundTransparency = 1
		keyHint.TextScaled = true
		keyHint.Font = UiTheme.Fonts.Title
		keyHint.TextColor3 = Color3.new(1, 1, 1)
		keyHint.TextStrokeTransparency = 0.3
		keyHint.Text = keyHintText
		keyHint.Visible = UserInputService.KeyboardEnabled
		keyHint.Parent = button
	end

	button.Parent = parent
	return button
end

-- Enlaza el botón y las teclas a `onPress` mientras viva `trove`.
-- Al limpiar el trove se sueltan las teclas (por ejemplo, Espacio vuelve a saltar).
function ActionButton.bind(
	trove: TroveObject,
	button: TextButton,
	actionName: string,
	keys: { Enum.KeyCode },
	onPress: () -> ()
): ()
	-- Rebote pequeño para que se note la pulsación; luego avisa a quien lo usa.
	local function press()
		local bounceScale = button:FindFirstChild("BounceScale")
		if bounceScale and bounceScale:IsA("UIScale") then
			bounceScale.Scale = BOUNCE_SCALE
			TweenService:Create(bounceScale, BOUNCE_TWEEN_INFO, { Scale = 1 }):Play()
		end
		onPress()
	end

	local function handler(
		_: string,
		inputState: Enum.UserInputState,
		_: InputObject
	): Enum.ContextActionResult
		if inputState == Enum.UserInputState.Begin then
			press()
		end
		-- Sink: la tecla no le llega a nadie más (por ejemplo, al salto).
		return Enum.ContextActionResult.Sink
	end

	-- createTouchButton = false: usamos nuestro propio botón grande.
	ContextActionService:BindActionAtPriority(
		actionName,
		handler,
		false,
		Enum.ContextActionPriority.High.Value,
		table.unpack(keys)
	)
	trove:Add(function()
		ContextActionService:UnbindAction(actionName)
	end)
	trove:Connect(button.Activated, press)
end

return ActionButton
