--!strict
-- Línea amarilla que lleva de tus pies hasta alguien (o hasta una parte del mapa), con una
-- flecha que rebota encima.
-- Módulo de apoyo: solo dibuja en este cliente. La usan la práctica y el aviso de rescate.
-- Todo lo que crea queda en el Trove que recibe; al limpiarlo desaparece.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local FxKit = require(script.Parent.FxKit)
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))
local UiTheme = require(script.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

local COLOR = UiTheme.Colors.Yellow
local WIDTH = 0.7 -- ancho de la línea (studs)
local FEET = Vector3.new(0, -2.3, 0) -- la línea va cerca del piso
local ARROW_SIZE = UDim2.fromScale(2.4, 2.4) -- studs
local ARROW_LOW = Vector3.new(0, 5.9, 0)
local ARROW_HIGH = Vector3.new(0, 7, 0)
local ARROW_TWEEN = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local GuideLine = {}

local function rootOf(character: Instance?): BasePart?
	if character and character:IsA("BasePart") then
		return character
	end
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

-- Dibuja la guía hacia `target`. Devuelve false si a alguno le falta el cuerpo.
function GuideLine.show(trove: TroveObject, target: Model | BasePart): boolean
	local from = rootOf(Players.LocalPlayer.Character)
	local to = rootOf(target)
	if not from or not to then
		return false
	end

	local start = Instance.new("Attachment")
	start.Name = "GuideStart"
	start.Position = FEET
	trove:Add(start)
	start.Parent = from

	local finish = Instance.new("Attachment")
	finish.Name = "GuideFinish"
	-- En una parte del mapa la línea llega a su centro, esté como esté girada.
	finish.Position = if to == target then Vector3.zero else FEET
	trove:Add(finish)
	finish.Parent = to

	local beam = FxKit.newBeam("GuideBeam", start, start, finish, 0)
	beam.Color = ColorSequence.new(COLOR)
	beam.Width0 = WIDTH * 0.5
	beam.Width1 = WIDTH
	-- Tenue junto a ti y más clara hacia donde hay que ir.
	beam.Transparency = NumberSequence.new(0.65, 0.1)
	beam.Segments = 1
	beam.Enabled = true

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GuideArrow"
	billboard.Adornee = to
	billboard.Size = ARROW_SIZE
	billboard.StudsOffsetWorldSpace = ARROW_LOW
	billboard.AlwaysOnTop = true -- se ve también tras las paredes
	billboard.LightInfluence = 0
	local arrow = UiTheme.label("Arrow", "▼", COLOR, 90)
	arrow.Size = UDim2.fromScale(1, 1)
	UiTheme.textOutline(arrow, UiTheme.Colors.Outline, 3)
	arrow.Parent = billboard
	trove:Add(billboard)
	billboard.Parent = to

	local bounce =
		TweenService:Create(billboard, ARROW_TWEEN, { StudsOffsetWorldSpace = ARROW_HIGH })
	trove:Add(function()
		bounce:Cancel()
	end)
	bounce:Play()
	return true
end

return GuideLine
