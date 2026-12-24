--!strict
-- Interfaz de la tienda (4.4/4.6, pantalla v2): solo CREA y DIBUJA la UI; no sabe nada del juego.
-- El ShopController decide qué mostrar y conecta los toques. El arranque no carga este módulo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudText = require(Shared:WaitForChild("HudText"))
local ShopRules = require(Shared:WaitForChild("ShopRules"))

local UiIcons = require(script.Parent.UiIcons)
local UiTheme = require(script.Parent.UiTheme)

local Colors = UiTheme.Colors

export type Tab = ShopRules.ItemKind
export type Card = {
	root: TextButton,
	face: Frame,
	stroke: UIStroke,
	scale: UIScale,
	action: TextLabel,
	actionFace: Frame,
	actionStroke: UIStroke,
	price: Frame,
	priceText: TextLabel,
	kind: ShopRules.ItemKind,
}
export type Refs = {
	gui: ScreenGui,
	openButton: TextButton,
	openGlow: Frame,
	openBadge: Frame,
	glowTween: Tween,
	panel: Frame,
	panelScale: UIScale,
	coins: TextLabel,
	status: TextLabel,
	close: TextButton,
	tabs: { [Tab]: UiTheme.Button },
	scroll: ScrollingFrame,
	comingSoon: Frame,
	cards: { [string]: Card },
	blocker: TextButton,
	confirm: Frame,
	confirmScale: UIScale,
	confirmSlot: Frame,
	confirmText: TextLabel,
	confirmPrice: TextLabel,
	confirmBuy: TextButton,
	confirmCancel: TextButton,
}

-- Descripción corta de cada habilidad (en la tarjeta).
local SKILL_TEXT: { [string]: string } = {
	Water = "Chorro que empuja a los zombies",
	Pusher = "Golpe inflable que empuja fuerte",
	Leap = "Salto largo para atrapar",
	Roar = "Grito que frena a los humanos",
}

-- Cuadrícula: ancho deseado de cada tarjeta (píxeles) y de 2 a 4 columnas.
local CARD_TARGET_WIDTH = 200
local MIN_COLUMNS = 2
local MAX_COLUMNS = 4
local GRID_GAP = 10 -- espacio entre tarjetas (píxeles)
local GRID_PAD = 8 -- margen dentro de la lista (píxeles)
local SCROLLBAR = 8 -- grosor de la barra de desplazamiento (píxeles)
local CARD_MIN_HEIGHT = 140
local CARD_MAX_HEIGHT = 250
local CARD_RATIO = 1.05 -- alto = ancho × esto (si cabe)

-- Capas (ZIndex entre hermanos de la ScreenGui).
local PANEL_Z = 1
local BLOCKER_Z = 5
local CONFIRM_Z = 6

local ShopPanel = {}

local function sideColor(side: ShopRules.Side): Color3
	return if side == "Humano" then Colors.Human else Colors.Zombie
end

-- Ícono grande de un artículo: el dibujo de la habilidad o la silueta de la skin.
function ShopPanel.buildItemIcon(id: string, item: ShopRules.ItemInfo): Frame
	if item.kind == "Skill" then
		return UiIcons.skill(id)
	end
	return UiIcons.person(UiTheme.darken(item.color, 0.15), item.side == "Zombie")
end

-- Fila "moneda + número".
local function coinRow(name: string, text: string, maxText: number): (Frame, TextLabel)
	return UiTheme.iconLabel(name, text, Colors.Gold, maxText, function(slot: Frame)
		UiIcons.coin().Parent = slot
	end)
end

local function createCard(
	id: string,
	item: ShopRules.ItemInfo,
	order: number,
	parent: Instance
): Card
	local root = Instance.new("TextButton")
	root.Name = id
	root.LayoutOrder = order
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Text = ""

	local scale = Instance.new("UIScale")
	scale.Name = "PressScale"
	scale.Parent = root

	UiTheme.shadow(root, UiTheme.Radius.Medium)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = Colors.Card
	face.BorderSizePixel = 0
	face.ZIndex = 1
	UiTheme.corner(face, UiTheme.Radius.Medium)
	local stroke = UiTheme.stroke(face)
	UiTheme.gradient(face, Color3.new(1, 1, 1), Color3.fromRGB(180, 185, 205))
	face.Parent = root

	-- Vista del artículo: fondo del color del artículo con su dibujo.
	local view = Instance.new("Frame")
	view.Name = "View"
	view.AnchorPoint = Vector2.new(0.5, 0)
	view.Position = UDim2.fromScale(0.5, 0.05)
	view.Size = UDim2.fromScale(0.9, 0.46)
	view.BackgroundColor3 = if item.kind == "Skin"
		then item.color
		else UiTheme.darken(item.color, 0.35)
	view.BorderSizePixel = 0
	UiTheme.corner(view, UiTheme.Radius.Small)
	UiTheme.gradient(view, Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 170))
	view.Parent = face

	local icon = ShopPanel.buildItemIcon(id, item)
	-- Debajo de la etiqueta del bando y del precio, para que no se encimen.
	icon.Size = UDim2.fromScale(0.6, 0.6)
	icon.Position = UDim2.fromScale(0.5, 0.64)
	icon.Parent = view

	-- Etiqueta del bando, arriba a la izquierda.
	local chip = Instance.new("Frame")
	chip.Name = "SideChip"
	chip.Position = UDim2.fromScale(0.04, 0.06)
	chip.Size = UDim2.fromScale(0.46, 0.24)
	chip.BackgroundColor3 = sideColor(item.side)
	chip.BorderSizePixel = 0
	UiTheme.corner(chip, UiTheme.Radius.Pill)
	UiTheme.stroke(chip, Colors.Outline, 2)
	chip.Parent = view
	local chipText = UiTheme.label(
		"Text",
		if item.side == "Humano" then "HUMANO" else "ZOMBIE",
		Colors.White,
		16
	)
	chipText.AnchorPoint = Vector2.new(0.5, 0.5)
	chipText.Position = UDim2.fromScale(0.5, 0.5)
	chipText.Size = UDim2.fromScale(0.86, 0.8)
	UiTheme.textOutline(chipText, Colors.Outline, 1.5)
	chipText.Parent = chip

	-- Precio con moneda, arriba a la derecha (se oculta si ya es tuyo).
	local priceHolder = Instance.new("Frame")
	priceHolder.Name = "Price"
	priceHolder.AnchorPoint = Vector2.new(1, 0)
	priceHolder.Position = UDim2.fromScale(0.96, 0.06)
	priceHolder.Size = UDim2.fromScale(0.44, 0.24)
	priceHolder.BackgroundColor3 = Colors.Outline
	priceHolder.BackgroundTransparency = 0.35
	priceHolder.BorderSizePixel = 0
	UiTheme.corner(priceHolder, UiTheme.Radius.Pill)
	priceHolder.Parent = view
	local priceRow, priceText = coinRow("Row", HudText.formatCoins(item.price), 18)
	priceRow.AnchorPoint = Vector2.new(0.5, 0.5)
	priceRow.Position = UDim2.fromScale(0.5, 0.5)
	priceRow.Size = UDim2.fromScale(0.86, 0.86)
	priceRow.Parent = priceHolder

	local name = UiTheme.label("Name", item.label, Colors.White, 24)
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.fromScale(0.5, 0.53)
	name.Size = UDim2.fromScale(0.92, 0.13)
	UiTheme.textOutline(name)
	name.Parent = face

	local descText = SKILL_TEXT[id]
		or (if item.side == "Humano" then "Aspecto de humano" else "Aspecto de zombie")
	local desc = UiTheme.label("Desc", descText, Colors.Muted, 16, UiTheme.Fonts.Body)
	desc.AnchorPoint = Vector2.new(0.5, 0)
	desc.Position = UDim2.fromScale(0.5, 0.665)
	desc.Size = UDim2.fromScale(0.92, 0.11)
	desc.Parent = face

	-- Botón de acción (Comprar, Equipar, Equipada ✓, Falta N).
	local actionFace = Instance.new("Frame")
	actionFace.Name = "Action"
	actionFace.AnchorPoint = Vector2.new(0.5, 1)
	actionFace.Position = UDim2.fromScale(0.5, 0.95)
	actionFace.Size = UDim2.fromScale(0.86, 0.15)
	actionFace.BackgroundColor3 = Colors.Green
	actionFace.BorderSizePixel = 0
	UiTheme.corner(actionFace, UiTheme.Radius.Pill)
	local actionStroke = UiTheme.stroke(actionFace, Colors.Outline, 2)
	UiTheme.shade(actionFace)
	actionFace.Parent = face
	local action = UiTheme.label("Text", "", Colors.White, 20)
	action.AnchorPoint = Vector2.new(0.5, 0.5)
	action.Position = UDim2.fromScale(0.5, 0.5)
	action.Size = UDim2.fromScale(0.9, 0.78)
	UiTheme.textOutline(action, Colors.Outline, 1.5)
	action.Parent = actionFace

	UiTheme.bindPress(root, scale)
	root.Parent = parent
	return {
		root = root,
		face = face,
		stroke = stroke,
		scale = scale,
		action = action,
		actionFace = actionFace,
		actionStroke = actionStroke,
		price = priceHolder,
		priceText = priceText,
		kind = item.kind,
	}
end

-- Elige columnas y tamaño de tarjeta según el ancho real (2 en teléfono, 3-4 en PC).
local function fitGrid(scroll: ScrollingFrame, grid: UIGridLayout)
	local width = scroll.AbsoluteSize.X - GRID_PAD * 2 - SCROLLBAR
	local height = scroll.AbsoluteSize.Y - GRID_PAD * 2
	if width <= 0 or height <= 0 then
		return
	end
	local columns = math.clamp(math.floor(width / CARD_TARGET_WIDTH), MIN_COLUMNS, MAX_COLUMNS)
	local cellWidth = math.floor((width - GRID_GAP * (columns - 1)) / columns)
	local cellHeight = math.floor(
		math.clamp(math.min(cellWidth * CARD_RATIO, height), CARD_MIN_HEIGHT, CARD_MAX_HEIGHT)
	)
	grid.CellSize = UDim2.fromOffset(cellWidth, cellHeight)
end

local function createOpenButton(gui: ScreenGui): (TextButton, Frame, Frame, Tween)
	local root = Instance.new("TextButton")
	root.Name = "OpenButton"
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Text = ""
	root.AnchorPoint = Vector2.new(0, 0.5)
	-- En pantallas táctiles va más arriba: debajo queda libre el candado de correr.
	root.Position = UDim2.fromScale(0.02, if UserInputService.TouchEnabled then 0.2 else 0.35)
	root.SizeConstraint = Enum.SizeConstraint.RelativeYY
	root.Size = UDim2.fromScale(0.14, 0.16)
	UiTheme.sizeLimit(root, Vector2.new(54, 61), Vector2.new(80, 91))

	local scale = Instance.new("UIScale")
	scale.Name = "PressScale"
	scale.Parent = root

	-- Brillo que late detrás cuando alcanza para algo nuevo.
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.new(1, 16, 1, 16)
	glow.BackgroundColor3 = Colors.Yellow
	glow.BackgroundTransparency = 1
	glow.BorderSizePixel = 0
	glow.ZIndex = 0 -- detrás de la sombra (1) y de la cara (2)
	glow.Visible = false
	UiTheme.corner(glow, UiTheme.Radius.Large)
	glow.Parent = root
	local glowTween =
		TweenService:Create(glow, UiTheme.Tweens.Pulse, { BackgroundTransparency = 0.85 })

	local shadow = UiTheme.shadow(root, UiTheme.Radius.Large)
	shadow.ZIndex = 1

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = Colors.Panel
	face.BorderSizePixel = 0
	face.ZIndex = 2
	UiTheme.corner(face, UiTheme.Radius.Large)
	UiTheme.stroke(face, Colors.Orange, 3)
	UiTheme.shade(face)
	face.Parent = root

	local bag = UiIcons.bag()
	bag.AnchorPoint = Vector2.new(0.5, 0)
	bag.Position = UDim2.fromScale(0.5, 0.08)
	bag.Size = UDim2.fromScale(0.7, 0.58)
	bag.Parent = face

	local text = UiTheme.label("Label", "TIENDA", Colors.White, 26)
	text.AnchorPoint = Vector2.new(0.5, 1)
	text.Position = UDim2.fromScale(0.5, 0.95)
	text.Size = UDim2.fromScale(0.92, 0.28)
	UiTheme.textOutline(text)
	text.Parent = face

	-- Globito "!" en la esquina (solo cuando late el brillo).
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.95, 0.05)
	badge.Size = UDim2.fromScale(0.32, 0.32)
	badge.BackgroundColor3 = Colors.Red
	badge.BorderSizePixel = 0
	badge.Visible = false
	badge.ZIndex = 3 -- encima de la bolsa y del brillo
	UiTheme.aspect(badge, 1)
	UiTheme.corner(badge, UiTheme.Radius.Round)
	UiTheme.stroke(badge, Colors.White, 2)
	badge.Parent = face
	local mark = UiTheme.label("Mark", "!", Colors.White, 28)
	mark.Size = UDim2.fromScale(1, 1)
	mark.Parent = badge

	UiTheme.bindPress(root, scale)
	root.Parent = gui
	return root, glow, badge, glowTween
end

local function createHeader(face: Frame): (TextLabel, TextButton)
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromScale(0.025, 0.025)
	header.Size = UDim2.fromScale(0.95, 0.14)
	header.BackgroundTransparency = 1
	header.Parent = face

	-- Bolsa + "TIENDA", alineados con una lista horizontal.
	local titleGroup = Instance.new("Frame")
	titleGroup.Name = "TitleGroup"
	titleGroup.Size = UDim2.fromScale(0.5, 1)
	titleGroup.BackgroundTransparency = 1
	titleGroup.Parent = header
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = titleGroup

	local bag = UiIcons.bag()
	bag.LayoutOrder = 1
	bag.Parent = titleGroup
	local title = UiTheme.label("Title", "TIENDA", Colors.Yellow, 44)
	title.LayoutOrder = 2
	title.Size = UDim2.fromScale(0.6, 0.85)
	title.TextXAlignment = Enum.TextXAlignment.Left
	UiTheme.textOutline(title, Colors.Outline, 3)
	title.Parent = titleGroup

	-- Saldo: píldora con moneda.
	local balance = Instance.new("Frame")
	balance.Name = "Balance"
	balance.AnchorPoint = Vector2.new(1, 0.5)
	balance.Position = UDim2.new(0.86, -8, 0.5, 0)
	balance.Size = UDim2.fromScale(0.26, 0.78)
	balance.BackgroundColor3 = Colors.Outline
	balance.BackgroundTransparency = 0.3
	balance.BorderSizePixel = 0
	UiTheme.sizeLimit(balance, Vector2.new(110, 34), nil)
	UiTheme.corner(balance, UiTheme.Radius.Pill)
	UiTheme.stroke(balance, Colors.GoldDark, 2)
	balance.Parent = header
	local row, coins = coinRow("Row", "0", 32)
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.5)
	row.Size = UDim2.fromScale(0.86, 0.84)
	row.Parent = balance

	-- Botón X redondo (mínimo 44 px).
	local close = UiTheme.pillButton("Close", "X", Colors.Red, Colors.White, 30, true)
	close.root.AnchorPoint = Vector2.new(1, 0.5)
	close.root.Position = UDim2.fromScale(1, 0.5)
	close.root.Size = UDim2.fromScale(0.2, 0.92)
	UiTheme.aspect(close.root, 1)
	UiTheme.sizeLimit(close.root, Vector2.new(44, 44), nil)
	close.root.Parent = header
	return coins, close.root
end

local function createTabs(face: Frame): { [Tab]: UiTheme.Button }
	local row = Instance.new("Frame")
	row.Name = "Tabs"
	row.Position = UDim2.fromScale(0.025, 0.185)
	row.Size = UDim2.fromScale(0.95, 0.1)
	row.BackgroundTransparency = 1
	row.Parent = face
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, 10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row

	local tabs: { [Tab]: UiTheme.Button } = {}
	for index, info in
		{ { kind = "Skill", text = "HABILIDADES" }, { kind = "Skin", text = "SKINS" } }
	do
		local tab =
			UiTheme.pillButton(`Tab{info.kind}`, info.text, Colors.Gray, Colors.White, 24, true)
		tab.root.LayoutOrder = index
		tab.root.Size = UDim2.fromScale(0.24, 1)
		UiTheme.sizeLimit(tab.root, Vector2.new(120, 32), nil)
		tab.root.Parent = row
		tabs[info.kind :: Tab] = tab
	end
	return tabs
end

local function createConfirm(
	gui: ScreenGui
): (Frame, UIScale, Frame, TextLabel, TextLabel, TextButton, TextButton)
	local confirm = UiTheme.panel("Confirm", Colors.Panel, 0.02)
	local root = confirm.root
	root.Visible = false
	root.Active = true -- tocar el texto no cancela la compra
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(0.62, 0.66)
	root.ZIndex = CONFIRM_Z
	UiTheme.sizeLimit(root, Vector2.new(260, 170), Vector2.new(380, 240))
	local scale = Instance.new("UIScale")
	scale.Parent = root
	root.Parent = gui
	local face = confirm.face

	local title = UiTheme.label("Title", "¿COMPRAR?", Colors.Yellow, 36)
	title.Position = UDim2.fromScale(0.05, 0.05)
	title.Size = UDim2.fromScale(0.9, 0.18)
	UiTheme.textOutline(title, Colors.Outline, 3)
	title.Parent = face

	-- Hueco del ícono del artículo (lo llena showConfirm).
	local slot = Instance.new("Frame")
	slot.Name = "ItemSlot"
	slot.Position = UDim2.fromScale(0.06, 0.28)
	slot.Size = UDim2.fromScale(0.3, 0.42)
	slot.BackgroundColor3 = Colors.Card
	slot.BorderSizePixel = 0
	UiTheme.aspect(slot, 1)
	UiTheme.corner(slot, UiTheme.Radius.Medium)
	UiTheme.stroke(slot, Colors.Outline, 2)
	slot.Parent = face

	local text = UiTheme.label("Text", "", Colors.White, 30)
	text.Position = UDim2.fromScale(0.4, 0.3)
	text.Size = UDim2.fromScale(0.55, 0.2)
	text.TextXAlignment = Enum.TextXAlignment.Left
	UiTheme.textOutline(text)
	text.Parent = face

	local priceRow, priceText = coinRow("Price", "0", 30)
	priceRow.Position = UDim2.fromScale(0.4, 0.52)
	priceRow.Size = UDim2.fromScale(0.4, 0.16)
	priceRow.Parent = face

	local buy = UiTheme.pillButton("Buy", "COMPRAR", Colors.Green, Colors.White, 28)
	buy.root.Position = UDim2.fromScale(0.06, 0.76)
	buy.root.Size = UDim2.fromScale(0.42, 0.18)
	buy.root.Parent = face

	local cancel = UiTheme.pillButton("Cancel", "CANCELAR", Colors.Gray, Colors.White, 28, true)
	cancel.root.Position = UDim2.fromScale(0.52, 0.76)
	cancel.root.Size = UDim2.fromScale(0.42, 0.18)
	cancel.root.Parent = face

	return root, scale, slot, text, priceText, buy.root, cancel.root
end

-- Letrero "Próximamente" que tapa la cuadrícula cuando una pestaña no tiene tarjetas.
local function createComingSoon(face: Frame, scroll: ScrollingFrame): Frame
	local comingSoon = Instance.new("Frame")
	comingSoon.Name = "ComingSoon"
	comingSoon.Position = scroll.Position
	comingSoon.Size = scroll.Size
	comingSoon.BackgroundTransparency = 1
	comingSoon.ZIndex = 2
	comingSoon.Visible = false
	comingSoon.Parent = face

	-- Título en la mitad de arriba y texto debajo.
	local title = UiTheme.label("Title", "PRÓXIMAMENTE", Colors.Yellow, 48)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.4)
	title.Size = UDim2.fromScale(0.9, 0.3)
	UiTheme.textOutline(title, Colors.Outline, 3)
	title.Parent = comingSoon

	local text =
		UiTheme.label("Text", "Skins nuevas en camino", Colors.White, 28, UiTheme.Fonts.Body)
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.72)
	text.Size = UDim2.fromScale(0.9, 0.2)
	text.Parent = comingSoon

	return comingSoon
end

function ShopPanel.create(
	parent: Instance,
	order: { string },
	items: { [string]: ShopRules.ItemInfo }
): Refs
	-- Por encima del HUD (DisplayOrder 2) y por debajo de los premios (10).
	local gui = UiTheme.screenGui("ShopHud", 5)

	local openButton, openGlow, openBadge, glowTween = createOpenButton(gui)

	-- Panel principal: casi toda la pantalla en teléfono, con tope en PC.
	local main = UiTheme.panel("Panel", Colors.Panel, 0.04)
	local panel = main.root
	panel.Visible = false
	panel.Active = true -- absorbe toques y arrastres: no mueven la cámara detrás
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.86, 0.92)
	panel.ZIndex = PANEL_Z
	UiTheme.sizeLimit(panel, nil, Vector2.new(740, 490))
	local panelScale = Instance.new("UIScale")
	panelScale.Parent = panel
	panel.Parent = gui
	local face = main.face

	local coins, close = createHeader(face)
	local tabs = createTabs(face)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Cards"
	scroll.Position = UDim2.fromScale(0.02, 0.3)
	scroll.Size = UDim2.fromScale(0.96, 0.6)
	scroll.BackgroundColor3 = Colors.Outline
	scroll.BackgroundTransparency = 0.6
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = SCROLLBAR
	scroll.ScrollBarImageColor3 = Colors.Yellow
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	UiTheme.corner(scroll, UiTheme.Radius.Medium)
	scroll.Parent = face

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, GRID_PAD)
	padding.PaddingBottom = UDim.new(0, GRID_PAD + UiTheme.SHADOW_OFFSET)
	padding.PaddingLeft = UDim.new(0, GRID_PAD)
	padding.PaddingRight = UDim.new(0, GRID_PAD + SCROLLBAR)
	padding.Parent = scroll

	local grid = Instance.new("UIGridLayout")
	grid.CellPadding = UDim2.fromOffset(GRID_GAP, GRID_GAP + UiTheme.SHADOW_OFFSET)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fitGrid(scroll, grid)
	end)
	fitGrid(scroll, grid)

	local cards: { [string]: Card } = {}
	for index, id in order do
		local item = items[id]
		if item then
			cards[id] = createCard(id, item, index, scroll)
		end
	end

	local comingSoon = createComingSoon(face, scroll)

	local status = UiTheme.label("Status", "", Colors.White, 26, UiTheme.Fonts.Heavy)
	status.Position = UDim2.fromScale(0.03, 0.91)
	status.Size = UDim2.fromScale(0.94, 0.075)
	UiTheme.textOutline(status)
	status.Parent = face

	-- Capa oscura detrás de la confirmación: frena los toques a las tarjetas.
	local blocker = Instance.new("TextButton")
	blocker.Name = "Blocker"
	blocker.Visible = false
	blocker.Active = true
	blocker.AutoButtonColor = false
	blocker.Text = ""
	blocker.BackgroundColor3 = Color3.new(0, 0, 0)
	blocker.BackgroundTransparency = 0.45
	blocker.BorderSizePixel = 0
	blocker.Size = UDim2.fromScale(1, 1)
	blocker.ZIndex = BLOCKER_Z
	blocker.Parent = gui

	local confirm, confirmScale, confirmSlot, confirmText, confirmPrice, confirmBuy, confirmCancel =
		createConfirm(gui)

	gui.Parent = parent
	return {
		gui = gui,
		openButton = openButton,
		openGlow = openGlow,
		openBadge = openBadge,
		glowTween = glowTween,
		panel = panel,
		panelScale = panelScale,
		coins = coins,
		status = status,
		close = close,
		tabs = tabs,
		scroll = scroll,
		comingSoon = comingSoon,
		cards = cards,
		blocker = blocker,
		confirm = confirm,
		confirmScale = confirmScale,
		confirmSlot = confirmSlot,
		confirmText = confirmText,
		confirmPrice = confirmPrice,
		confirmBuy = confirmBuy,
		confirmCancel = confirmCancel,
	}
end

-- Muestra solo las tarjetas de una pestaña y resalta la pestaña elegida.
-- `hidden` = ids que este jugador no puede ver (artículos de prueba sin acceso de amigo).
function ShopPanel.setTab(refs: Refs, tab: Tab, hidden: { [string]: boolean })
	for kind, button in refs.tabs do
		if kind == tab then
			UiTheme.setButtonColor(button, Colors.Yellow, Colors.DarkText)
		else
			UiTheme.setButtonColor(button, Colors.Gray, Colors.White, true)
		end
	end
	local visibles = 0
	for id, card in refs.cards do
		local show = card.kind == tab and not hidden[id]
		card.root.Visible = show
		if show then
			visibles += 1
		end
	end
	refs.comingSoon.Visible = visibles == 0
	refs.scroll.CanvasPosition = Vector2.zero
end

-- Dibuja el estado de una tarjeta. `missing` = monedas que faltan (solo en CantAfford).
function ShopPanel.drawCard(card: Card, state: ShopRules.CardState, missing: number)
	local text: string
	local color: Color3
	if state == "Buy" then
		text = "COMPRAR"
		color = Colors.Green
	elseif state == "CantAfford" then
		text = `FALTAN {HudText.formatCoins(missing)}`
		color = Colors.Gray
	elseif state == "Equip" then
		text = "EQUIPAR"
		color = Colors.Turquoise
	elseif state == "Equipped" then
		text = "EQUIPADA ✓"
		color = Colors.Gold
	else
		text = "QUITAR"
		color = Colors.Orange
	end
	if card.action.Text ~= text then
		card.action.Text = text
	end
	-- Relleno = se puede tocar para algo; solo borde = informa (falta dinero o ya la llevas).
	local info = state == "CantAfford" or state == "Equipped"
	card.actionFace.BackgroundColor3 = if info then Colors.Panel else color
	card.actionStroke.Color = if info then color else UiTheme.lighten(color, 0.45)
	local owned = state == "Equip" or state == "Equipped" or state == "Unequip"
	card.price.Visible = not owned
	card.priceText.TextColor3 = if state == "CantAfford" then Colors.Red else Colors.Gold
	local equipped = state == "Equipped" or state == "Unequip"
	card.stroke.Color = if equipped then Colors.Gold else Colors.Outline
	card.stroke.Thickness = if equipped then 4 else UiTheme.STROKE
	card.face.BackgroundColor3 = if state == "CantAfford" then Colors.PanelLight else Colors.Card
end

-- Llena la ventana de confirmación con el artículo.
function ShopPanel.showConfirm(refs: Refs, id: string, item: ShopRules.ItemInfo)
	-- Borra solo el dibujo anterior (los Frames); el borde y la proporción se quedan.
	for _, child in refs.confirmSlot:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	refs.confirmSlot.BackgroundColor3 = if item.kind == "Skin"
		then item.color
		else UiTheme.darken(item.color, 0.35)
	local icon = ShopPanel.buildItemIcon(id, item)
	icon.Size = UDim2.fromScale(0.8, 0.8)
	icon.Parent = refs.confirmSlot
	refs.confirmText.Text = item.label
	refs.confirmPrice.Text = HudText.formatCoins(item.price)
end

-- Enciende o apaga el brillo que late en el botón TIENDA.
function ShopPanel.setGlow(refs: Refs, on: boolean)
	if refs.openGlow.Visible == on then
		return
	end
	refs.openGlow.Visible = on
	refs.openBadge.Visible = on
	if on then
		refs.openGlow.BackgroundTransparency = 0.35
		refs.glowTween:Play()
	else
		refs.glowTween:Cancel()
	end
end

return ShopPanel
