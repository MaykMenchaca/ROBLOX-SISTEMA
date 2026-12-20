--!strict
-- Contador de monedas: solo muestra; no manda nada al servidor.
-- Lee el atributo Coins del jugador (lo pone el servidor). Es una píldora arriba al centro
-- (en la fila que comparte con la tarjeta de la fase); cuando sube, un "+N" vuela hacia ella.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local HudText = require(Shared:WaitForChild("HudText"))

local UiIcons = require(script.Parent.Parent.UiIcons)
local UiTheme = require(script.Parent.Parent.UiTheme)

local Colors = UiTheme.Colors

local PILL_ORDER = 2 -- a la derecha de la tarjeta de la fase
local PILL_SIZE = UDim2.fromScale(0.12, 0.8) -- fracción de la fila de arriba
local PILL_MIN_SIZE = Vector2.new(84, 0)
local PILL_MAX_SIZE = Vector2.new(124, math.huge)
local GAIN_DROP = 2.6 -- el "+N" sale a esta cantidad de "altos de fila" por debajo
local GAIN_SIZE = UDim2.fromOffset(140, 46)
local GAIN_RISE = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local GAIN_FLY = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local GAIN_HOLD = 0.35 -- segundos que el "+N" se queda quieto antes de volar
local COUNT_TWEEN = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local CoinsController = {}

local pill: Frame? = nil
local pillScale: UIScale? = nil
local amountLabel: TextLabel? = nil
local lastCoins: number? = nil -- último valor conocido; nil hasta la primera lectura
local shown = Instance.new("NumberValue") -- número que se ve (sube poco a poco)

local function setShown(value: number)
	local label = amountLabel
	if label then
		label.Text = HudText.formatCoins(value)
	end
end

-- El número sube contando hasta el valor real.
local function countTo(value: number)
	UiTheme.play(shown, COUNT_TWEEN, { Value = value })
end

-- "+N" que aparece debajo, se queda un momento y vuela hasta la píldora.
local function showGain(delta: number)
	local target = pill
	local scale = pillScale
	if not target or not scale then
		return
	end
	local gui = UiTheme.topScreenGui()
	local row = UiTheme.topRow()

	local gain = UiTheme.label("CoinGain", HudText.coinGain(delta), Colors.Gold, 32)
	gain.AnchorPoint = Vector2.new(0.5, 0.5)
	gain.Size = GAIN_SIZE
	-- La fila está en la misma ScreenGui: se convierte su posición a píxeles de la ScreenGui.
	local origin = gui.AbsolutePosition
	local rowCenter = row.AbsolutePosition - origin + row.AbsoluteSize / 2
	gain.Position = UDim2.fromOffset(rowCenter.X, rowCenter.Y + row.AbsoluteSize.Y * GAIN_DROP)
	UiTheme.textOutline(gain, Colors.Outline, 3)
	local gainScale = Instance.new("UIScale")
	gainScale.Scale = 0.4
	gainScale.Parent = gain
	gain.Parent = gui

	TweenService:Create(gainScale, GAIN_RISE, { Scale = 1 }):Play()
	task.delay(GAIN_HOLD, function()
		if not gain.Parent then
			return
		end
		local goal = target.AbsolutePosition - origin + target.AbsoluteSize / 2
		local fly = TweenService:Create(gain, GAIN_FLY, {
			Position = UDim2.fromOffset(goal.X, goal.Y),
			TextTransparency = 0.4,
		})
		TweenService:Create(gainScale, GAIN_FLY, { Scale = 0.5 }):Play()
		fly.Completed:Once(function()
			gain:Destroy()
			UiTheme.bounce(scale, 1.18)
			countTo(lastCoins or 0) -- siempre el valor más nuevo
		end)
		fly:Play()
	end)
end

local function refresh()
	local value = Players.LocalPlayer:GetAttribute(Attributes.COINS)
	local frame = pill
	if typeof(value) ~= "number" or not frame then
		return
	end

	frame.Visible = true
	-- La primera lectura no es una ganancia: solo se muestra "+N" si ya había un valor.
	local previous = lastCoins
	lastCoins = value
	if previous and value > previous then
		showGain(value - previous)
	elseif previous then
		countTo(value) -- gasto: baja contando
	else
		shown.Value = value
	end
end

function CoinsController.Init()
	local row = UiTheme.topRow()

	local root = Instance.new("Frame")
	root.Name = "CoinsPill"
	root.LayoutOrder = PILL_ORDER
	root.Size = PILL_SIZE
	root.BackgroundTransparency = 1
	root.Visible = false -- se enciende cuando llegan las monedas
	UiTheme.sizeLimit(root, PILL_MIN_SIZE, PILL_MAX_SIZE)
	local scale = Instance.new("UIScale")
	scale.Parent = root

	UiTheme.shadow(root, UiTheme.Radius.Pill)
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundColor3 = Colors.Panel
	face.BackgroundTransparency = UiTheme.PANEL_TRANSPARENCY
	face.BorderSizePixel = 0
	UiTheme.corner(face, UiTheme.Radius.Pill)
	UiTheme.stroke(face, Colors.GoldDark, UiTheme.STROKE)
	face.Parent = root

	-- La moneda asoma un poco por la izquierda, como en los juegos populares.
	local coin = UiIcons.coin()
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.new(0, -6, 0.5, 0)
	coin.Size = UDim2.fromScale(1.15, 1.15)
	coin.Parent = face

	local text = UiTheme.label("AmountLabel", "0", Colors.White, 22)
	text.AnchorPoint = Vector2.new(1, 0.5)
	text.Position = UDim2.fromScale(0.92, 0.5)
	text.Size = UDim2.fromScale(0.6, 0.78)
	text.TextXAlignment = Enum.TextXAlignment.Right
	UiTheme.textOutline(text, Colors.Outline, 2.5)
	text.Parent = face

	root.Parent = row
	pill = root
	pillScale = scale
	amountLabel = text
end

function CoinsController.Start()
	shown.Changed:Connect(setShown)
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.COINS):Connect(refresh)
	refresh() -- por si el servidor puso las monedas antes de conectar
end

return CoinsController
