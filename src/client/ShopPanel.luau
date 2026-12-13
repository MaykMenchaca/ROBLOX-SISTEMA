--!strict
-- Interfaz de la tienda (4.4/4.6): solo CREA la UI, no sabe nada del juego.
-- El ShopController la dibuja y la conecta. El arranque no carga este módulo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopRules = require(Shared:WaitForChild("ShopRules"))

export type Card = { button: TextButton, action: TextLabel, stroke: UIStroke }
export type Refs = {
	gui: ScreenGui,
	openButton: TextButton,
	panel: Frame,
	coins: TextLabel,
	status: TextLabel,
	close: TextButton,
	cards: { [string]: Card },
	confirm: Frame,
	blocker: TextButton,
	confirmText: TextLabel,
	confirmBuy: TextButton,
	confirmCancel: TextButton,
}

-- Colores y tamaños (RGB y fracciones de pantalla).
local FONT = Enum.Font.BuilderSansBold
local OPEN_COLOR = Color3.fromRGB(255, 205, 60)
local DARK_TEXT = Color3.fromRGB(40, 30, 10)
local PANEL_COLOR = Color3.fromRGB(28, 30, 44)
local CARD_COLOR = Color3.fromRGB(46, 50, 70)
local ACTION_COLOR = Color3.fromRGB(30, 33, 48)
local GOLD = Color3.fromRGB(255, 205, 60)
local WHITE = Color3.new(1, 1, 1)
local BUY_COLOR = Color3.fromRGB(60, 190, 90)
local CANCEL_COLOR = Color3.fromRGB(110, 115, 130)
local CLOSE_COLOR = Color3.fromRGB(215, 70, 70)
local TEXT_MIN = 12
local TEXT_MAX = 28
local CONFIRM_Z = 20

local ShopPanel = {}

-- Tamaños de las ventanas (los usa el controlador para animarlas).
ShopPanel.PANEL_OPEN_SIZE = UDim2.fromScale(0.92, 0.86)
ShopPanel.PANEL_START_SIZE = UDim2.fromScale(0.7, 0.6)
ShopPanel.CONFIRM_OPEN_SIZE = UDim2.fromScale(0.7, 0.5)
ShopPanel.CONFIRM_START_SIZE = UDim2.fromScale(0.5, 0.3)

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(radius, 0)
	c.Parent = parent
end

local function sizeLimit(parent: GuiObject, minSize: Vector2?, maxSize: Vector2?)
	local limit = Instance.new("UISizeConstraint")
	if minSize then
		limit.MinSize = minSize
	end
	if maxSize then
		limit.MaxSize = maxSize
	end
	limit.Parent = parent
end

local function textLimit(parent: GuiObject, minSize: number, maxSize: number)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = minSize
	limit.MaxTextSize = maxSize
	limit.Parent = parent
end

-- Texto escalado con límites (se lee en teléfono y no se pasa en pantallas grandes).
local function makeLabel(name: string, text: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = FONT
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	textLimit(label, TEXT_MIN, TEXT_MAX)
	return label
end

local function makeButton(name: string, text: string, bg: Color3, textColor: Color3): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoButtonColor = true
	button.BackgroundColor3 = bg
	button.BorderSizePixel = 0
	button.Font = FONT
	button.Text = text
	button.TextColor3 = textColor
	button.TextScaled = true
	textLimit(button, TEXT_MIN, TEXT_MAX)
	corner(button, 0.2)
	return button
end

local function createCard(id: string, item: ShopRules.ItemInfo, order: number, parent: Frame): Card
	local button = Instance.new("TextButton")
	button.Name = id
	button.LayoutOrder = order
	button.Text = ""
	button.AutoButtonColor = true
	button.BackgroundColor3 = CARD_COLOR
	button.BorderSizePixel = 0
	corner(button, 0.1)

	-- Borde dorado: se ve solo cuando la tarjeta está equipada.
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Enabled = false
	stroke.Parent = button

	-- Franja de color del artículo, con el bando y el tipo.
	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundColor3 = item.color
	strip.BorderSizePixel = 0
	strip.Size = UDim2.fromScale(1, 0.34)
	strip.Parent = button
	corner(strip, 0.2)

	-- Las esquinas de abajo de la franja quedan rectas: se tapan con una tira del mismo color.
	local stripFill = Instance.new("Frame")
	stripFill.Name = "StripFill"
	stripFill.BackgroundColor3 = item.color
	stripFill.BorderSizePixel = 0
	stripFill.Position = UDim2.fromScale(0, 0.5)
	stripFill.Size = UDim2.fromScale(1, 0.5)
	stripFill.Parent = strip

	local sideText = if item.side == "Humano" then "HUMANO" else "ZOMBIE"
	local kindText = if item.kind == "Skin" then "SKIN" else "HABILIDAD"
	local tag = makeLabel("Tag", `{sideText} · {kindText}`, WHITE)
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.Position = UDim2.fromScale(0.5, 0.5)
	tag.Size = UDim2.fromScale(0.9, 0.55)
	tag.TextStrokeTransparency = 0.4
	tag.ZIndex = 2
	tag.Parent = strip

	local name = makeLabel("Name", item.label, WHITE)
	name.Position = UDim2.fromScale(0.05, 0.38)
	name.Size = UDim2.fromScale(0.9, 0.26)
	name.Parent = button

	-- Precio o acción, dentro de una píldora oscura.
	local action = makeLabel("Action", "", WHITE)
	action.BackgroundTransparency = 0
	action.BackgroundColor3 = ACTION_COLOR
	action.Position = UDim2.fromScale(0.08, 0.69)
	action.Size = UDim2.fromScale(0.84, 0.25)
	corner(action, 0.3)
	action.Parent = button

	button.Parent = parent
	return { button = button, action = action, stroke = stroke }
end

function ShopPanel.create(
	parent: Instance,
	order: { string },
	items: { [string]: ShopRules.ItemInfo }
): Refs
	local gui = Instance.new("ScreenGui")
	gui.Name = "ShopHud"
	gui.ResetOnSpawn = false

	-- Botón TIENDA: a la izquierda, encima del joystick y lejos de los botones de la derecha.
	local openButton = makeButton("OpenButton", "TIENDA", OPEN_COLOR, DARK_TEXT)
	openButton.AnchorPoint = Vector2.new(0, 0.5)
	openButton.Position = UDim2.fromScale(0.015, 0.45)
	openButton.SizeConstraint = Enum.SizeConstraint.RelativeYY
	openButton.Size = UDim2.fromScale(0.2, 0.11)
	sizeLimit(openButton, Vector2.new(96, 48), nil)
	local openStroke = Instance.new("UIStroke")
	openStroke.Color = Color3.fromRGB(150, 100, 20)
	openStroke.Thickness = 3
	openStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	openStroke.Parent = openButton
	openButton.Parent = gui

	-- Panel principal.
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Visible = false
	panel.Active = true -- absorbe toques y arrastres: no mueven la cámara detrás
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = ShopPanel.PANEL_OPEN_SIZE
	panel.BackgroundColor3 = PANEL_COLOR
	panel.BorderSizePixel = 0
	sizeLimit(panel, nil, Vector2.new(900, 560))
	corner(panel, 0.04)
	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = GOLD
	panelStroke.Thickness = 3
	panelStroke.Parent = panel
	panel.Parent = gui

	local title = makeLabel("Title", "TIENDA", GOLD)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromScale(0.03, 0.025)
	title.Size = UDim2.fromScale(0.3, 0.13)
	title.Parent = panel

	local coins = makeLabel("Coins", "0", GOLD)
	coins.AnchorPoint = Vector2.new(1, 0)
	coins.BackgroundTransparency = 0.3
	coins.BackgroundColor3 = ACTION_COLOR
	coins.Position = UDim2.fromScale(0.86, 0.03)
	coins.Size = UDim2.fromScale(0.3, 0.12)
	corner(coins, 0.4)
	coins.Parent = panel

	-- Botón X cuadrado (mínimo 48 px).
	local close = makeButton("Close", "X", CLOSE_COLOR, WHITE)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(0.985, 0.025)
	close.SizeConstraint = Enum.SizeConstraint.RelativeYY
	close.Size = UDim2.fromScale(0.13, 0.13)
	sizeLimit(close, Vector2.new(48, 48), nil)
	close.Parent = panel

	-- Cuadrícula de 4 columnas x 3 filas.
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromScale(0.03, 0.18)
	grid.Size = UDim2.fromScale(0.94, 0.64)
	grid.Parent = panel

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(0.235, 0.31)
	layout.CellPadding = UDim2.fromScale(0.02, 0.035)
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	local cards: { [string]: Card } = {}
	for index, id in order do
		local item = items[id]
		if item then
			cards[id] = createCard(id, item, index, grid)
		end
	end

	local status = makeLabel("Status", "", WHITE)
	status.Position = UDim2.fromScale(0.03, 0.85)
	status.Size = UDim2.fromScale(0.94, 0.11)
	status.Parent = panel

	-- Capa transparente detrás de la confirmación: frena los toques a las tarjetas.
	local blocker = Instance.new("TextButton")
	blocker.Name = "Blocker"
	blocker.Visible = false
	blocker.Active = true
	blocker.AutoButtonColor = false
	blocker.Text = ""
	blocker.BackgroundTransparency = 1
	blocker.BorderSizePixel = 0
	blocker.Size = UDim2.fromScale(1, 1)
	blocker.ZIndex = CONFIRM_Z - 1
	blocker.Parent = gui

	-- Confirmación de compra, encima de todo.
	local confirm = Instance.new("Frame")
	confirm.Name = "Confirm"
	confirm.Visible = false
	confirm.Active = true -- tocar el texto no cancela la compra
	confirm.AnchorPoint = Vector2.new(0.5, 0.5)
	confirm.Position = UDim2.fromScale(0.5, 0.5)
	confirm.Size = ShopPanel.CONFIRM_OPEN_SIZE
	confirm.BackgroundColor3 = PANEL_COLOR
	confirm.BorderSizePixel = 0
	confirm.ZIndex = CONFIRM_Z
	sizeLimit(confirm, Vector2.new(300, 170), Vector2.new(560, 320))
	corner(confirm, 0.08)
	local confirmStroke = Instance.new("UIStroke")
	confirmStroke.Color = GOLD
	confirmStroke.Thickness = 3
	confirmStroke.Parent = confirm
	confirm.Parent = gui

	local confirmText = makeLabel("Text", "", WHITE)
	confirmText.Position = UDim2.fromScale(0.05, 0.08)
	confirmText.Size = UDim2.fromScale(0.9, 0.46)
	confirmText.ZIndex = CONFIRM_Z + 1
	confirmText.Parent = confirm

	local confirmBuy = makeButton("Buy", "COMPRAR", BUY_COLOR, WHITE)
	confirmBuy.Position = UDim2.fromScale(0.05, 0.62)
	confirmBuy.Size = UDim2.fromScale(0.42, 0.3)
	confirmBuy.ZIndex = CONFIRM_Z + 1
	confirmBuy.Parent = confirm

	local confirmCancel = makeButton("Cancel", "CANCELAR", CANCEL_COLOR, WHITE)
	confirmCancel.Position = UDim2.fromScale(0.53, 0.62)
	confirmCancel.Size = UDim2.fromScale(0.42, 0.3)
	confirmCancel.ZIndex = CONFIRM_Z + 1
	confirmCancel.Parent = confirm

	gui.Parent = parent
	return {
		gui = gui,
		openButton = openButton,
		panel = panel,
		coins = coins,
		status = status,
		close = close,
		cards = cards,
		confirm = confirm,
		blocker = blocker,
		confirmText = confirmText,
		confirmBuy = confirmBuy,
		confirmCancel = confirmCancel,
	}
end

return ShopPanel
