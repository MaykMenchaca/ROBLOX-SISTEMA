--!strict
-- Contador de monedas: solo muestra; no manda nada al servidor.
-- Lee el atributo Coins del jugador (lo pone el servidor) y, cuando sube, enseña un "+N".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local HudText = require(Shared:WaitForChild("HudText"))

local COIN_COLOR = Color3.fromRGB(255, 205, 60)
local TEXT_COLOR = Color3.new(1, 1, 1)
local BACKGROUND_COLOR = Color3.fromRGB(20, 20, 28)
local BACKGROUND_TRANSPARENCY = 0.35
-- Debajo del texto de fase del HudController (que ocupa de 0.03 a 0.12 del alto).
local PILL_POSITION = UDim2.fromScale(0.98, 0.13)
local PILL_SIZE = UDim2.fromScale(0.2, 0.065)
local PILL_MIN_SIZE = Vector2.new(110, 40)
local PILL_MAX_SIZE = Vector2.new(220, 64)
local TEXT_MIN_SIZE = 16
local TEXT_MAX_SIZE = 36
local GAIN_TWEEN = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local CoinsController = {}

local gui: ScreenGui? = nil
local pill: Frame? = nil
local amountLabel: TextLabel? = nil
local lastCoins: number? = nil -- último valor conocido; nil hasta la primera lectura

local function createText(name: string): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.BuilderSansBold
	text.Text = ""

	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = TEXT_MIN_SIZE
	sizeConstraint.MaxTextSize = TEXT_MAX_SIZE
	sizeConstraint.Parent = text
	return text
end

-- "+N" bajo la píldora: sube, se desvanece y se destruye.
local function showGain(delta: number)
	local parent = pill
	if not parent then
		return
	end
	local gain = createText("CoinGain")
	gain.AnchorPoint = Vector2.new(0.5, 0)
	gain.Position = UDim2.fromScale(0.5, 1.6)
	gain.Size = UDim2.fromScale(1, 0.8)
	gain.TextColor3 = COIN_COLOR
	gain.TextStrokeTransparency = 0.3
	gain.Text = HudText.coinGain(delta)
	gain.Parent = parent

	local tween = TweenService:Create(gain, GAIN_TWEEN, {
		Position = UDim2.fromScale(0.5, 1),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween.Completed:Once(function()
		gain:Destroy()
	end)
	tween:Play()
end

local function refresh()
	local value = Players.LocalPlayer:GetAttribute(Attributes.COINS)
	local screenGui = gui
	local label = amountLabel
	if typeof(value) ~= "number" or not screenGui or not label then
		return
	end

	screenGui.Enabled = true
	label.Text = HudText.formatCoins(value)
	-- La primera lectura no es una ganancia: solo se muestra "+N" si ya había un valor.
	local previous = lastCoins
	lastCoins = value
	if previous and value > previous then
		showGain(value - previous)
	end
end

function CoinsController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CoinsHud"
	screenGui.ResetOnSpawn = false
	screenGui.Enabled = false -- se enciende cuando llegan las monedas

	local frame = Instance.new("Frame")
	frame.Name = "CoinsPill"
	frame.AnchorPoint = Vector2.new(1, 0)
	frame.Position = PILL_POSITION
	frame.Size = PILL_SIZE
	frame.BackgroundColor3 = BACKGROUND_COLOR
	frame.BackgroundTransparency = BACKGROUND_TRANSPARENCY
	frame.BorderSizePixel = 0
	frame.Parent = screenGui

	local limits = Instance.new("UISizeConstraint")
	limits.MinSize = PILL_MIN_SIZE
	limits.MaxSize = PILL_MAX_SIZE
	limits.Parent = frame

	local frameCorner = Instance.new("UICorner")
	frameCorner.CornerRadius = UDim.new(0.5, 0)
	frameCorner.Parent = frame

	-- La moneda: un cuadrado (proporción 1) redondeado hasta ser un círculo.
	local coin = Instance.new("Frame")
	coin.Name = "CoinIcon"
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.fromScale(0.07, 0.5)
	coin.Size = UDim2.fromScale(0.7, 0.7)
	coin.BackgroundColor3 = COIN_COLOR
	coin.BorderSizePixel = 0
	coin.Parent = frame

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.DominantAxis = Enum.DominantAxis.Height
	aspect.AspectType = Enum.AspectType.ScaleWithParentSize
	aspect.Parent = coin

	local coinCorner = Instance.new("UICorner")
	coinCorner.CornerRadius = UDim.new(1, 0)
	coinCorner.Parent = coin

	local text = createText("AmountLabel")
	text.AnchorPoint = Vector2.new(1, 0.5)
	text.Position = UDim2.fromScale(0.92, 0.5)
	text.Size = UDim2.fromScale(0.6, 0.8)
	text.TextColor3 = TEXT_COLOR
	text.TextXAlignment = Enum.TextXAlignment.Right
	text.Parent = frame

	screenGui.Parent = playerGui
	gui = screenGui
	pill = frame
	amountLabel = text
end

function CoinsController.Start()
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.COINS):Connect(refresh)
	refresh() -- por si el servidor puso las monedas antes de conectar
end

return CoinsController
