--!strict
-- HUD: muestra la fase, el tiempo y el ganador. Solo lee atributos que pone el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local HudText = require(Shared:WaitForChild("HudText"))

local HudController = {}

local label: TextLabel? = nil
local resultsHidden = false -- true mientras se ve el panel de premios

local function readNumber(name: string): number
	local value = ReplicatedStorage:GetAttribute(name)
	if typeof(value) == "number" then
		return value
	end
	return 0
end

local function readString(name: string): string
	local value = ReplicatedStorage:GetAttribute(name)
	if typeof(value) == "string" then
		return value
	end
	return ""
end

local function render()
	local current = label
	if not current then
		return
	end
	local state: HudText.HudState = {
		phase = readString(Attributes.PHASE),
		timeLeft = readNumber(Attributes.TIME_LEFT),
		playerCount = readNumber(Attributes.PLAYER_COUNT),
		minPlayers = Config.MIN_PLAYERS,
		humansLeft = readNumber(Attributes.HUMANS_LEFT),
		winner = readString(Attributes.WINNER),
		lastSurvivor = readString(Attributes.LAST_SURVIVOR),
		mode = readString(Attributes.MODE),
		crossNumber = readNumber(Attributes.CROSS_NUMBER),
		maxCrosses = Config.STAMPEDE_MAX_CROSSES,
		crossTarget = readString(Attributes.CROSS_TARGET),
	}
	current.Text = HudText.build(state)
end

-- Esconde o muestra el texto del HUD (lo usa la pantalla de premios).
function HudController.setResultsHidden(hidden: boolean)
	resultsHidden = hidden
	local current = label
	if current then
		current.Visible = not hidden
	end
end

function HudController.Init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "Hud"
	screenGui.ResetOnSpawn = false

	local text = Instance.new("TextLabel")
	text.Name = "StatusLabel"
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.fromScale(0.5, 0.03)
	text.Size = UDim2.fromScale(0.9, 0.09)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.BuilderSansBold
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Text = ""
	text.Visible = not resultsHidden
	text.Parent = screenGui

	-- Limita el tamaño del texto para que se lea en teléfonos y no sea gigante en PC.
	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = 14
	sizeConstraint.MaxTextSize = 42
	sizeConstraint.Parent = text

	screenGui.Parent = playerGui
	label = text
end

function HudController.Start()
	render()
	ReplicatedStorage.AttributeChanged:Connect(render)
end

return HudController
