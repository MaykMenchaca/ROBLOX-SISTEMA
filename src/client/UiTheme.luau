--!strict
-- Tema visual común (pantalla v2): colores, fuentes, bordes, sombras y animaciones cortas.
-- Módulo de apoyo del cliente: solo dibuja; no sabe nada del juego. El arranque no lo carga.
-- Todos los componentes de la pantalla lo usan para que todo se vea del mismo estilo.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Botón con sombra: `root` recibe los toques, `face` es la parte de color.
export type Button = {
	root: TextButton,
	face: Frame,
	label: TextLabel,
	scale: UIScale,
	stroke: UIStroke,
	textStroke: UIStroke,
}
-- Panel con sombra: se mueve `root`; el contenido va dentro de `face`.
export type Panel = { root: Frame, face: Frame }

local UiTheme = {}

-- Paleta: fondos oscuros translúcidos y acentos de caricatura (RGB).
UiTheme.Colors = table.freeze({
	Panel = Color3.fromRGB(26, 28, 46),
	PanelLight = Color3.fromRGB(44, 48, 76),
	Card = Color3.fromRGB(52, 57, 90),
	Outline = Color3.fromRGB(14, 12, 26),
	Shadow = Color3.fromRGB(0, 0, 0),
	Yellow = Color3.fromRGB(255, 210, 50),
	Orange = Color3.fromRGB(255, 140, 40),
	Turquoise = Color3.fromRGB(40, 215, 200),
	Zombie = Color3.fromRGB(120, 220, 70),
	Human = Color3.fromRGB(70, 165, 255),
	Red = Color3.fromRGB(240, 80, 80),
	Green = Color3.fromRGB(70, 200, 95),
	Gray = Color3.fromRGB(115, 120, 140),
	Muted = Color3.fromRGB(190, 195, 215),
	White = Color3.new(1, 1, 1),
	DarkText = Color3.fromRGB(50, 32, 8),
	Gold = Color3.fromRGB(255, 200, 40),
	GoldDark = Color3.fromRGB(185, 115, 15),
})

-- Fuentes: títulos redondeados de caricatura y texto normal muy legible.
UiTheme.Fonts = table.freeze({
	Title = Enum.Font.FredokaOne,
	Body = Enum.Font.BuilderSansBold,
	Heavy = Enum.Font.BuilderSansExtraBold,
})

-- Radios de las esquinas (píxeles; Pill y Round en fracción del lado corto).
UiTheme.Radius = table.freeze({
	Small = UDim.new(0, 8),
	Medium = UDim.new(0, 12),
	Large = UDim.new(0, 18),
	Pill = UDim.new(0.5, 0),
	Round = UDim.new(1, 0),
})

-- Animaciones cortas (todas con TweenService).
UiTheme.Tweens = table.freeze({
	Fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Soft = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Pop = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	-- Latido suave que se repite para siempre (ida y vuelta).
	Pulse = TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
})

UiTheme.STROKE = 2 -- grosor del borde oscuro (píxeles)
UiTheme.SHADOW_OFFSET = 4 -- cuánto baja la sombra (píxeles)
UiTheme.SHADOW_TRANSPARENCY = 0.55
UiTheme.PANEL_TRANSPARENCY = 0.12
UiTheme.HOVER_SCALE = 1.05 -- tamaño con el ratón encima
UiTheme.PRESS_SCALE = 0.95 -- tamaño al pulsar
UiTheme.MIN_TEXT = 10 -- texto más chico permitido (píxeles)

-- Un tween vivo por objeto: uno nuevo cancela al anterior para que no peleen.
local activeTweens: { [Instance]: Tween } = setmetatable({}, { __mode = "k" }) :: any

-- Ventana de arriba compartida (fase y monedas); se crea la primera vez que se pide.
local topGui: ScreenGui? = nil
local topRowFrame: Frame? = nil

function UiTheme.play(instance: Instance, info: TweenInfo, goals: { [string]: any }): Tween
	local previous = activeTweens[instance]
	if previous then
		previous:Cancel()
	end
	local tween = TweenService:Create(instance, info, goals)
	activeTweens[instance] = tween
	tween:Play()
	return tween
end

function UiTheme.lighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

function UiTheme.darken(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

function UiTheme.corner(parent: GuiObject, radius: UDim?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UiTheme.Radius.Medium
	c.Parent = parent
	return c
end

-- Borde alrededor de la caja (no del texto).
function UiTheme.stroke(parent: GuiObject, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color or UiTheme.Colors.Outline
	s.Thickness = thickness or UiTheme.STROKE
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

-- Contorno del texto (estilo caricatura).
function UiTheme.textOutline(parent: GuiObject, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = color or UiTheme.Colors.Outline
	s.Thickness = thickness or 2
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

-- Degradado vertical. Multiplica el color de fondo: blanco arriba = sin cambio.
function UiTheme.gradient(parent: Instance, top: Color3, bottom: Color3): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = parent
	return g
end

-- Brillo típico de botón: arriba igual, abajo un poco más oscuro.
function UiTheme.shade(parent: Instance): UIGradient
	return UiTheme.gradient(parent, Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 215))
end

function UiTheme.sizeLimit(
	parent: GuiObject,
	minSize: Vector2?,
	maxSize: Vector2?
): UISizeConstraint
	local limit = Instance.new("UISizeConstraint")
	if minSize then
		limit.MinSize = minSize
	end
	if maxSize then
		limit.MaxSize = maxSize
	end
	limit.Parent = parent
	return limit
end

function UiTheme.textLimit(
	parent: GuiObject,
	minSize: number,
	maxSize: number
): UITextSizeConstraint
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = minSize
	limit.MaxTextSize = maxSize
	limit.Parent = parent
	return limit
end

function UiTheme.aspect(parent: GuiObject, ratio: number): UIAspectRatioConstraint
	local a = Instance.new("UIAspectRatioConstraint")
	a.AspectRatio = ratio
	a.Parent = parent
	return a
end

-- Texto escalado con límites: se lee en teléfono y no es gigante en PC.
function UiTheme.label(
	name: string,
	text: string,
	color: Color3,
	maxSize: number,
	font: Enum.Font?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Font = font or UiTheme.Fonts.Title
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	UiTheme.textLimit(label, UiTheme.MIN_TEXT, maxSize)
	return label
end

-- Sombra simulada: copia oscura del tamaño del padre, un poco más abajo y detrás.
function UiTheme.shadow(parent: GuiObject, radius: UDim?): Frame
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Position = UDim2.fromOffset(0, UiTheme.SHADOW_OFFSET)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.BackgroundColor3 = UiTheme.Colors.Shadow
	shadow.BackgroundTransparency = UiTheme.SHADOW_TRANSPARENCY
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 0
	UiTheme.corner(shadow, radius)
	shadow.Parent = parent
	return shadow
end

-- Panel oscuro con borde, degradado y sombra.
function UiTheme.panel(name: string, color: Color3?, transparency: number?, radius: UDim?): Panel
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0

	UiTheme.shadow(root, radius or UiTheme.Radius.Large)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = color or UiTheme.Colors.Panel
	face.BackgroundTransparency = transparency or UiTheme.PANEL_TRANSPARENCY
	face.BorderSizePixel = 0
	face.ZIndex = 1
	UiTheme.corner(face, radius or UiTheme.Radius.Large)
	UiTheme.stroke(face)
	UiTheme.gradient(face, Color3.new(1, 1, 1), Color3.fromRGB(175, 180, 200))
	face.Parent = root
	return { root = root, face = face }
end

-- Animación de pasar el ratón y pulsar (escala 1.05 / 0.95). En pantallas táctiles no hay "encima".
function UiTheme.bindPress(button: GuiButton, scale: UIScale)
	local hovering = false
	local function settle()
		UiTheme.play(scale, UiTheme.Tweens.Pop, {
			Scale = if hovering then UiTheme.HOVER_SCALE else 1,
		})
	end
	button.MouseEnter:Connect(function()
		if not UserInputService.MouseEnabled then
			return
		end
		hovering = true
		UiTheme.play(scale, UiTheme.Tweens.Fast, { Scale = UiTheme.HOVER_SCALE })
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		settle()
	end)
	button.MouseButton1Down:Connect(function()
		UiTheme.play(scale, UiTheme.Tweens.Fast, { Scale = UiTheme.PRESS_SCALE })
	end)
	button.MouseButton1Up:Connect(settle)
	button.Activated:Connect(settle)
	-- Si el dedo se suelta fuera del botón, MouseButton1Up no llega: vuelve igual.
	button.InputEnded:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			settle()
		end
	end)
end

-- Pinta un botón. Relleno = la acción principal; `outlined` = fondo oscuro con borde de neón
-- (cerrar, cancelar, saltar y todo lo secundario).
function UiTheme.setButtonColor(
	button: Button,
	color: Color3,
	textColor: Color3?,
	outlined: boolean?
)
	local finalText = textColor or UiTheme.Colors.White
	button.face.BackgroundColor3 = if outlined then UiTheme.Colors.Panel else color
	button.stroke.Color = if outlined then color else UiTheme.lighten(color, 0.45)
	button.label.TextColor3 = finalText
	-- El texto oscuro va sin contorno: con él se empasta y no se lee.
	button.textStroke.Enabled = finalText ~= UiTheme.Colors.DarkText
end

-- Botón tipo píldora: borde de neón, sombra y texto con contorno.
function UiTheme.pillButton(
	name: string,
	text: string,
	color: Color3,
	textColor: Color3?,
	maxText: number?,
	outlined: boolean?
): Button
	local root = Instance.new("TextButton")
	root.Name = name
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Text = ""

	local scale = Instance.new("UIScale")
	scale.Name = "PressScale"
	scale.Parent = root

	UiTheme.shadow(root, UiTheme.Radius.Pill)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BorderSizePixel = 0
	face.ZIndex = 1
	UiTheme.corner(face, UiTheme.Radius.Pill)
	local stroke = UiTheme.stroke(face)
	UiTheme.shade(face)
	face.Parent = root

	local label = UiTheme.label("Label", text, UiTheme.Colors.White, maxText or 30)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.86, 0.72)
	local textStroke = UiTheme.textOutline(label)
	label.Parent = face

	UiTheme.bindPress(root, scale)
	local button: Button = {
		root = root,
		face = face,
		label = label,
		scale = scale,
		stroke = stroke,
		textStroke = textStroke,
	}
	UiTheme.setButtonColor(button, color, textColor, outlined)
	return button
end

-- Bolita oscura con la tecla (PC), en la esquina de un botón redondo. Si el nombre es largo
-- (ESPACIO) es una pastilla centrada arriba.
function UiTheme.keyBubble(label: TextLabel, accent: Color3): UIStroke
	local long = #label.Text > 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(if long then 0.5 else 0.12, if long then 0.02 else 0.12)
	label.Size = UDim2.fromScale(if long then 0.6 else 0.26, if long then 0.22 else 0.26)
	label.BackgroundColor3 = UiTheme.Colors.Outline
	label.BackgroundTransparency = 0
	label.BorderSizePixel = 0
	label.ZIndex = 6
	UiTheme.corner(label, UiTheme.Radius.Pill)
	local stroke = UiTheme.stroke(label, accent, 2)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.18, 0)
	padding.PaddingBottom = UDim.new(0.18, 0)
	padding.Parent = label
	return stroke
end

-- Fila con un ícono cuadrado a la izquierda y un texto (precio, conteos).
-- `drawIcon` recibe el hueco cuadrado y dibuja dentro.
function UiTheme.iconLabel(
	name: string,
	text: string,
	color: Color3,
	maxText: number,
	drawIcon: (slot: Frame) -> ()
): (Frame, TextLabel)
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0

	-- Lista horizontal: el texto empieza justo después del ícono.
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = row

	local slot = Instance.new("Frame")
	slot.Name = "IconSlot"
	slot.LayoutOrder = 1
	slot.Size = UDim2.fromScale(1, 0.9)
	slot.BackgroundTransparency = 1
	UiTheme.aspect(slot, 1)
	slot.Parent = row
	drawIcon(slot)

	local label = UiTheme.label("Text", text, color, maxText)
	label.LayoutOrder = 2
	label.Size = UDim2.fromScale(0.7, 0.9)
	label.TextXAlignment = Enum.TextXAlignment.Left
	UiTheme.textOutline(label)
	label.Parent = row
	return row, label
end

-- Entrada con rebote desde `from` (0.6 = empieza al 60 %).
function UiTheme.pop(scale: UIScale, from: number?): Tween
	scale.Scale = from or 0.6
	return UiTheme.play(scale, UiTheme.Tweens.Pop, { Scale = 1 })
end

-- Rebote corto hacia afuera (premio, compra).
function UiTheme.bounce(scale: UIScale, size: number?): Tween
	scale.Scale = size or 1.15
	return UiTheme.play(scale, UiTheme.Tweens.Pop, { Scale = 1 })
end

-- ScreenGui estándar: respeta la barra superior de Roblox y las muescas del teléfono.
function UiTheme.screenGui(name: string, displayOrder: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = displayOrder
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	return gui
end

-- Fila de arriba al centro que comparten la tarjeta de la fase y la píldora de monedas.
-- Va DENTRO de la barra de Roblox, en el espacio libre junto a sus botones, para no tapar
-- la vista del juego. Se ordenan con LayoutOrder y nunca se enciman.
function UiTheme.topRow(): Frame
	local existing = topRowFrame
	if existing then
		return existing
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = UiTheme.screenGui("TopHud", 2)
	gui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets

	local row = Instance.new("Frame")
	row.Name = "Row"
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.5)
	row.Size = UDim2.new(1, -8, 1, -12)
	row.BackgroundTransparency = 1
	UiTheme.sizeLimit(row, Vector2.new(0, 36), Vector2.new(math.huge, 44))
	row.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 10)
	layout.Parent = row

	gui.Parent = playerGui
	topGui = gui
	topRowFrame = row
	return row
end

-- La ScreenGui de la fila de arriba (para efectos que vuelan hacia ella).
function UiTheme.topScreenGui(): ScreenGui
	UiTheme.topRow()
	local gui = topGui
	assert(gui, "topRow crea la ScreenGui")
	return gui
end

return UiTheme
