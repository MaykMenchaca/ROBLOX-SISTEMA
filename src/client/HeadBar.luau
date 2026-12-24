--!strict
-- Barra de conversión sobre la cabeza de un atrapado, con su "¡!" rojo.
-- Módulo de apoyo: solo dibuja. La usan GrabFxController (partida) y TutorialController
-- (práctica). Todo lo que crea queda en el Trove que recibe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local ConversionBar = require(script.Parent.ConversionBar)

type TroveObject = typeof(Trove.new())

-- Tamaños en studs: el BillboardGui crece y encoge con la distancia.
local GUI_SIZE = UDim2.fromScale(4, 0.9)
local STUDS_OFFSET = Vector3.new(0, 2.5, 0)
local ALERT_TEXT = "¡!"
local ALERT_COLOR = Color3.fromRGB(235, 70, 70)
local BAR_STYLE: ConversionBar.Style = {
	anchorPoint = Vector2.new(0, 0.5),
	position = UDim2.fromScale(0.2, 0.5),
	size = UDim2.fromScale(0.8, 0.6),
}
-- "Pop" al aparecer: la barra crece de 0 a su tamaño con un pequeño rebote.
local POP_TWEEN_INFO = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local HeadBar = {}

-- Crea la barra (vacía hasta el primer `update`) sobre `adornee`.
function HeadBar.new(trove: TroveObject, adornee: BasePart, playerGui: Instance): ConversionBar.Bar
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GrabBar"
	billboard.Adornee = adornee
	billboard.Size = GUI_SIZE
	billboard.StudsOffset = STUDS_OFFSET
	billboard.AlwaysOnTop = true -- se ve también tras las paredes
	billboard.MaxDistance = Config.GRAB_BAR_MAX_DISTANCE
	billboard.LightInfluence = 0
	billboard.ResetOnSpawn = false
	trove:Add(billboard)

	-- Contenedor transparente: el UIScale hace el "pop" de todo a la vez.
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Size = UDim2.fromScale(1, 1)
	content.BackgroundTransparency = 1
	content.Parent = billboard

	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = content

	-- "¡!" rojo a la izquierda de la barra: avisa de que alguien está atrapado.
	local alert = Instance.new("TextLabel")
	alert.Name = "Alert"
	alert.Size = UDim2.fromScale(0.18, 1)
	alert.BackgroundTransparency = 1
	alert.TextScaled = true
	alert.Font = Enum.Font.BuilderSansBold
	alert.TextColor3 = ALERT_COLOR
	alert.TextStrokeTransparency = 0.3
	alert.Text = ALERT_TEXT
	alert.Parent = content

	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = 12
	sizeConstraint.Parent = alert

	local bar = ConversionBar.new(content, BAR_STYLE)
	trove:Add(function()
		bar:destroy()
	end)

	billboard.Parent = playerGui
	TweenService:Create(scale, POP_TWEEN_INFO, { Scale = 1 }):Play()
	return bar
end

return HeadBar
