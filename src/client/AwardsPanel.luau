--!strict
-- Dibuja el panel de premios del final de la ronda: quién ganó y 3 tarjetas de premio.
-- Estilo oscuro con neón: cada tarjeta lleva la cara del ganador, su número y "¡TÚ!" si lo ganaste.
-- Solo dibuja lo que recibe: no conecta eventos ni decide quién ganó.
-- No está en Controllers/, así que el arranque no lo carga solo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AwardRules = require(Shared:WaitForChild("AwardRules"))

local UiTheme = require(script.Parent.UiTheme)

local Colors = UiTheme.Colors

-- Color de neón de cada premio.
local COLORS: { [AwardRules.AwardKind]: Color3 } = table.freeze({
	Hero = Color3.fromRGB(70, 165, 255),
	BestZombie = Color3.fromRGB(120, 220, 70),
	LastSurvivor = Color3.fromRGB(255, 140, 40),
	Survivors = Color3.fromRGB(190, 110, 255),
})

local ICONS: { [AwardRules.AwardKind]: string } = table.freeze({
	Hero = "🦸",
	BestZombie = "🧟",
	LastSurvivor = "🏃",
	Survivors = "🎉",
})

-- Color del título según el bando que ganó.
local WINNER_COLORS: { [AwardRules.Winner]: Color3 } = table.freeze({
	Humanos = Colors.Human,
	Zombies = Colors.Zombie,
})

local SUBTITLE = "FIN DE LA RONDA"
local YOU_TEXT = "¡TÚ!"

-- Tamaños del texto: nunca tan chico que no se lea en un teléfono, ni gigante en PC.
local MIN_TEXT_SIZE = 12
local MAX_TEXT_SIZE = 36
local MAX_TITLE_SIZE = 54

-- Entrada: el panel rebota y las tarjetas llegan una tras otra.
local POP_INFO = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POP_FROM = 0.6
local CARD_DELAY = 0.12 -- segundos entre tarjeta y tarjeta
local BACKDROP_TRANSPARENCY = 0.45 -- oscurece el juego detrás del panel

local AwardsPanel = {}

-- Texto con el estilo común; posición y tamaño en fracciones del padre.
local function addText(
	parent: GuiObject,
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	maxSize: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = UiTheme.Fonts.Title
	label.TextScaled = true
	label.TextColor3 = Colors.White
	UiTheme.textOutline(label)
	label.Text = text
	UiTheme.textLimit(label, MIN_TEXT_SIZE, maxSize)
	label.Parent = parent
	return label
end

-- Foto redonda de la cara del primer ganador; sin ganador, el ícono del premio en gris.
local function addAvatar(card: Frame, info: AwardRules.AwardCard, color: Color3): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Avatar"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	holder.BackgroundColor3 = Colors.PanelLight
	holder.BorderSizePixel = 0
	UiTheme.corner(holder, UiTheme.Radius.Round)
	UiTheme.aspect(holder, 1)
	local ring = UiTheme.stroke(holder, color, 4)
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local userId = info.winnerIds[1]
	if userId and userId > 0 then
		local photo = Instance.new("ImageLabel")
		photo.Name = "Photo"
		photo.Size = UDim2.fromScale(1, 1)
		photo.BackgroundTransparency = 1
		photo.Image = `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
		UiTheme.corner(photo, UiTheme.Radius.Round)
		photo.Parent = holder
	end

	-- Ícono del premio: en la esquina si hay foto, grande en el centro si no.
	local hasPhoto = userId ~= nil and userId > 0
	local icon = Instance.new("TextLabel")
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = if hasPhoto then UDim2.fromScale(0.86, 0.84) else UDim2.fromScale(0.5, 0.5)
	icon.Size = if hasPhoto then UDim2.fromScale(0.42, 0.42) else UDim2.fromScale(0.62, 0.62)
	icon.BackgroundTransparency = 1
	icon.TextScaled = true
	icon.Text = ICONS[info.kind]
	icon.TextTransparency = if #info.winnerIds == 0 then 0.5 else 0
	icon.ZIndex = 3
	icon.Parent = holder

	holder.Parent = card
	return holder
end

local function buildCard(info: AwardRules.AwardCard, localUserId: number): Frame
	local won = table.find(info.winnerIds, localUserId) ~= nil
	local empty = #info.winnerIds == 0
	local color = COLORS[info.kind]

	local card = Instance.new("Frame")
	card.Name = `Card_{info.kind}`
	card.BackgroundColor3 = Colors.Panel
	card.BorderSizePixel = 0
	UiTheme.corner(card, UiTheme.Radius.Large)
	UiTheme.gradient(card, Colors.White, Color3.fromRGB(170, 170, 190))
	UiTheme.stroke(
		card,
		if won then Colors.Gold else UiTheme.darken(color, 0.2),
		if won then 5 else 3
	)

	-- Franja de color arriba con el nombre del premio.
	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundColor3 = color
	strip.BorderSizePixel = 0
	UiTheme.corner(strip, UiTheme.Radius.Large)
	UiTheme.shade(strip)
	strip.Parent = card
	addText(
		strip,
		"AwardTitle",
		AwardRules.title(info.kind),
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromScale(0.9, 0.7),
		MAX_TEXT_SIZE
	)

	addAvatar(card, info, color)

	local names = addText(
		card,
		"Names",
		AwardRules.namesText(info),
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromScale(0.9, 0.2),
		MAX_TEXT_SIZE
	)
	names.TextWrapped = true
	if empty then
		names.TextColor3 = Colors.Muted
		names.Font = UiTheme.Fonts.Body
	end

	-- Píldora con el puntaje (solo Héroe y Mejor zombie tienen número).
	local detail = AwardRules.scoreText(info.kind, info.score)
	if detail ~= "" then
		local pill = Instance.new("Frame")
		pill.Name = "Score"
		pill.AnchorPoint = Vector2.new(0.5, 0.5)
		pill.BackgroundColor3 = Colors.Outline
		pill.BackgroundTransparency = 0.2
		pill.BorderSizePixel = 0
		UiTheme.corner(pill, UiTheme.Radius.Pill)
		UiTheme.stroke(pill, color, 2)
		pill.Parent = card
		local score = addText(
			pill,
			"Detail",
			detail,
			UDim2.fromScale(0.5, 0.5),
			UDim2.fromScale(0.86, 0.72),
			MAX_TEXT_SIZE
		)
		score.TextColor3 = color
	end

	-- Etiqueta "¡TÚ!" inclinada en la esquina de los premios que ganó este jugador.
	if won then
		local badge = Instance.new("Frame")
		badge.Name = "YouBadge"
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.fromScale(0.93, 0.01)
		badge.Size = UDim2.fromScale(0.22, 0.12)
		badge.Rotation = 12
		badge.BackgroundColor3 = Colors.Gold
		badge.BorderSizePixel = 0
		badge.ZIndex = 4
		UiTheme.corner(badge, UiTheme.Radius.Pill)
		UiTheme.stroke(badge, Colors.Outline, 2)
		badge.Parent = card
		local you = addText(
			badge,
			"You",
			YOU_TEXT,
			UDim2.fromScale(0.5, 0.5),
			UDim2.fromScale(0.8, 0.8),
			MAX_TEXT_SIZE
		)
		you.TextColor3 = Colors.DarkText
		you.ZIndex = 5
		local outline = you:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Enabled = false
		end
	end

	-- Escala para la entrada escalonada (la anima `pop`).
	local scale = Instance.new("UIScale")
	scale.Name = "PopScale"
	scale.Parent = card
	return card
end

-- Coloca las piezas de una tarjeta: alta (lado a lado) o ancha (una debajo de otra).
local function layoutCard(card: Frame, portrait: boolean)
	local strip = card:FindFirstChild("Strip") :: Frame?
	local avatar = card:FindFirstChild("Avatar") :: Frame?
	local names = card:FindFirstChild("Names") :: TextLabel?
	local score = card:FindFirstChild("Score") :: Frame?
	if not strip or not avatar or not names then
		return
	end
	if portrait then
		strip.Position = UDim2.fromScale(0.3, 0)
		strip.Size = UDim2.fromScale(0.7, 0.32)
		avatar.Position = UDim2.fromScale(0.13, 0.5)
		avatar.Size = UDim2.fromScale(0.72, 0.72)
		names.Position = UDim2.fromScale(0.64, if score then 0.53 else 0.65)
		names.Size = UDim2.fromScale(0.66, 0.26)
		if score then
			score.Position = UDim2.fromScale(0.64, 0.82)
			score.Size = UDim2.fromScale(0.5, 0.24)
		end
	else
		strip.Position = UDim2.fromScale(0, 0)
		strip.Size = UDim2.fromScale(1, 0.18)
		avatar.Position = UDim2.fromScale(0.5, 0.42)
		avatar.Size = UDim2.fromScale(0.36, 0.36)
		names.Position = UDim2.fromScale(0.5, if score then 0.7 else 0.76)
		names.Size = UDim2.fromScale(0.9, 0.15)
		if score then
			score.Position = UDim2.fromScale(0.5, 0.87)
			score.Size = UDim2.fromScale(0.72, 0.15)
		end
	end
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

	panel.Size = if portrait then UDim2.fromScale(0.94, 0.72) else UDim2.fromScale(0.86, 0.66)
	layout.FillDirection = if portrait
		then Enum.FillDirection.Vertical
		else Enum.FillDirection.Horizontal
	local cardSize = if portrait then UDim2.fromScale(1, 0.31) else UDim2.fromScale(0.31, 1)
	for _, child in cards:GetChildren() do
		if child:IsA("Frame") then
			child.Size = cardSize
			layoutCard(child, portrait)
		end
	end
end

function AwardsPanel.build(
	parent: ScreenGui,
	awards: AwardRules.RoundAwards,
	localUserId: number
): Frame
	-- Velo oscuro detrás: el panel resalta sobre el juego. No bloquea los toques.
	local backdrop = Instance.new("Frame")
	backdrop.Name = "AwardsPanel"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Colors.Shadow
	backdrop.BackgroundTransparency = BACKDROP_TRANSPARENCY
	backdrop.BorderSizePixel = 0
	backdrop.Active = false

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.53)
	panel.BackgroundTransparency = 1
	panel.Active = false
	panel.Parent = backdrop

	local winnerColor = WINNER_COLORS[awards.winner] or Colors.Yellow
	local subtitle = addText(
		panel,
		"Subtitle",
		SUBTITLE,
		UDim2.fromScale(0.5, 0.03),
		UDim2.fromScale(0.5, 0.06),
		22
	)
	subtitle.TextColor3 = Colors.Muted
	local title = addText(
		panel,
		"Title",
		AwardRules.winnerTitle(awards.winner),
		UDim2.fromScale(0.5, 0.12),
		UDim2.fromScale(0.9, 0.13),
		MAX_TITLE_SIZE
	)
	title.TextColor3 = winnerColor
	local titleOutline = title:FindFirstChildOfClass("UIStroke")
	if titleOutline then
		titleOutline.Thickness = 3
	end

	-- Raya de neón bajo el título, del color del bando ganador.
	local line = Instance.new("Frame")
	line.Name = "Line"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromScale(0.5, 0.205)
	line.Size = UDim2.fromScale(0.4, 0.008)
	line.BackgroundColor3 = winnerColor
	line.BorderSizePixel = 0
	UiTheme.corner(line, UiTheme.Radius.Pill)
	line.Parent = panel

	local cards = Instance.new("Frame")
	cards.Name = "Cards"
	cards.AnchorPoint = Vector2.new(0.5, 1)
	cards.Position = UDim2.fromScale(0.5, 1)
	cards.Size = UDim2.fromScale(1, 0.74)
	cards.BackgroundTransparency = 1
	cards.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.035, 0)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = cards

	for index, info in awards.cards do
		local card = buildCard(info, localUserId)
		card.LayoutOrder = index
		card.Parent = cards
	end

	-- Deja un tamaño válido desde el inicio; quien lo abre lo ajusta según la pantalla.
	AwardsPanel.applyLayout(panel, false)
	backdrop.Parent = parent
	-- Quien cierra destruye el panel; el velo se va con él.
	panel.Destroying:Connect(function()
		backdrop:Destroy()
	end)
	return panel
end

-- Entrada con rebote del panel y de cada tarjeta, una tras otra. Devuelve el tween del panel
-- (ya en marcha) para poder cancelarlo al cerrar.
function AwardsPanel.pop(panel: Frame): Tween
	local scale = Instance.new("UIScale")
	scale.Name = "PopScale"
	scale.Scale = POP_FROM
	scale.Parent = panel

	local cards = panel:FindFirstChild("Cards")
	if cards then
		for _, card in cards:GetChildren() do
			local cardScale = card:FindFirstChild("PopScale")
			if card:IsA("Frame") and cardScale and cardScale:IsA("UIScale") then
				cardScale.Scale = 0
				local info = TweenInfo.new(
					POP_INFO.Time,
					POP_INFO.EasingStyle,
					POP_INFO.EasingDirection,
					0,
					false,
					card.LayoutOrder * CARD_DELAY
				)
				TweenService:Create(cardScale, info, { Scale = 1 }):Play()
			end
		end
	end

	local tween = TweenService:Create(scale, POP_INFO, { Scale = 1 })
	tween:Play()
	return tween
end

return AwardsPanel
