--!strict
-- Dibuja el panel de premios del final de la ronda: un título y 3 tarjetas.
-- Solo dibuja lo que recibe: no conecta eventos ni decide quién ganó.
-- No está en Controllers/, así que el arranque no lo carga solo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AwardRules = require(Shared:WaitForChild("AwardRules"))

local UiTheme = require(script.Parent.UiTheme)

-- Color de fondo de cada premio.
local COLORS: { [AwardRules.AwardKind]: Color3 } = table.freeze({
	Hero = Color3.fromRGB(40, 120, 220),
	BestZombie = Color3.fromRGB(60, 170, 80),
	LastSurvivor = Color3.fromRGB(230, 130, 40),
	Survivors = Color3.fromRGB(150, 90, 210),
})

local ICONS: { [AwardRules.AwardKind]: string } = table.freeze({
	Hero = "🦸",
	BestZombie = "🧟",
	LastSurvivor = "🏃",
	Survivors = "🎉",
})

local PANEL_COLOR = UiTheme.Colors.Panel
local GOLD = UiTheme.Colors.Gold
local WIN_TEXT = "¡Ganaste este premio!"

-- Tamaños del texto: nunca tan chico que no se lea en un teléfono, ni gigante en PC.
local MIN_TEXT_SIZE = 12
local MAX_TEXT_SIZE = 40
local MAX_TITLE_SIZE = 48

-- Animación de entrada del panel.
local POP_INFO = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POP_FROM = 0.6

local AwardsPanel = {}

local function addCorner(parent: GuiObject)
	UiTheme.corner(parent, UiTheme.Radius.Large)
end

-- Crea un texto con el estilo común; "top" y "height" son fracciones del alto del padre.
local function addText(
	parent: GuiObject,
	name: string,
	text: string,
	top: number,
	height: number,
	maxSize: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = UDim2.fromScale(0.03, top)
	label.Size = UDim2.fromScale(0.94, height)
	label.BackgroundTransparency = 1
	label.Font = UiTheme.Fonts.Title
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	UiTheme.textOutline(label)
	label.Text = text

	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = MIN_TEXT_SIZE
	sizeConstraint.MaxTextSize = maxSize
	sizeConstraint.Parent = label

	label.Parent = parent
	return label
end

local function buildCard(card: AwardRules.AwardCard, localUserId: number): Frame
	local won = table.find(card.winnerIds, localUserId) ~= nil

	local frame = Instance.new("Frame")
	frame.Name = `Card_{card.kind}`
	frame.BackgroundColor3 = COLORS[card.kind]
	addCorner(frame)
	UiTheme.shade(frame)

	addText(frame, "Icon", ICONS[card.kind], 0, 0.22, MAX_TEXT_SIZE)
	addText(frame, "AwardTitle", AwardRules.title(card.kind), 0.22, 0.18, MAX_TEXT_SIZE)
	local names = addText(frame, "Names", AwardRules.namesText(card), 0.4, 0.26, MAX_TEXT_SIZE)
	names.TextWrapped = true
	local detail = AwardRules.scoreText(card.kind, card.score)
	addText(frame, "Detail", detail, 0.66, 0.16, MAX_TEXT_SIZE)
	local banner = addText(frame, "Banner", WIN_TEXT, 0.82, 0.16, MAX_TEXT_SIZE)
	banner.Visible = won

	-- Borde oscuro de caricatura; dorado y más grueso en las tarjetas que ganó este jugador.
	if won then
		UiTheme.stroke(frame, GOLD, 5)
	else
		UiTheme.stroke(frame)
	end

	return frame
end

-- Acomoda las tarjetas: una debajo de otra en vertical, lado a lado en horizontal.
function AwardsPanel.applyLayout(panel: Frame, portrait: boolean)
	local cards = panel:FindFirstChild("Cards")
	if not cards then
		return
	end
	local layout = cards:FindFirstChildOfClass("UIListLayout")
	if not layout then
		return
	end

	layout.FillDirection = if portrait
		then Enum.FillDirection.Vertical
		else Enum.FillDirection.Horizontal
	local cardSize = if portrait then UDim2.fromScale(1, 0.31) else UDim2.fromScale(0.31, 1)
	for _, child in cards:GetChildren() do
		if child:IsA("Frame") then
			child.Size = cardSize
		end
	end
end

function AwardsPanel.build(
	parent: ScreenGui,
	awards: AwardRules.RoundAwards,
	localUserId: number
): Frame
	local panel = Instance.new("Frame")
	panel.Name = "AwardsPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.9, 0.6)
	panel.BackgroundColor3 = PANEL_COLOR
	panel.BackgroundTransparency = 0.15
	panel.Active = false -- no bloquea los toques del juego
	addCorner(panel)
	UiTheme.stroke(panel)

	addText(panel, "Title", AwardRules.winnerTitle(awards.winner), 0, 0.18, MAX_TITLE_SIZE)

	local cards = Instance.new("Frame")
	cards.Name = "Cards"
	cards.AnchorPoint = Vector2.new(0.5, 1)
	cards.Position = UDim2.fromScale(0.5, 0.98)
	cards.Size = UDim2.fromScale(0.96, 0.78)
	cards.BackgroundTransparency = 1
	cards.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.02, 0)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = cards

	for index, card in awards.cards do
		local frame = buildCard(card, localUserId)
		frame.LayoutOrder = index
		frame.Parent = cards
	end

	-- Deja un tamaño válido desde el inicio; quien lo abre lo ajusta según la pantalla.
	AwardsPanel.applyLayout(panel, false)
	panel.Parent = parent
	return panel
end

-- Entrada con rebote. Devuelve el tween (ya en marcha) para poder cancelarlo al cerrar.
function AwardsPanel.pop(panel: Frame): Tween
	local scale = Instance.new("UIScale")
	scale.Name = "PopScale"
	scale.Scale = POP_FROM
	scale.Parent = panel

	local tween = TweenService:Create(scale, POP_INFO, { Scale = 1 })
	tween:Play()
	return tween
end

return AwardsPanel
