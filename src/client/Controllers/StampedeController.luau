--!strict
-- Estampida en pantalla: silbato, cartel del cruce y flecha sobre la zona destino.
-- Este controlador solo muestra; no manda nada al servidor. Todo llega por atributos
-- que pone el servidor, y no hace trabajo por cuadro.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local HudText = require(Shared:WaitForChild("HudText"))
local Sounds = require(Shared:WaitForChild("Sounds"))

-- Colores de las zonas (los mismos del piso del mapa).
local ZONE_COLORS: { [string]: Color3 } = {
	ZonaA = Color3.fromRGB(90, 170, 230), -- azul
	ZonaB = Color3.fromRGB(250, 190, 70), -- naranja
}
local ARROW_HEIGHT = Vector3.new(0, 10, 0) -- altura de la flecha sobre el centro de la zona (studs)
local ARROW_SIZE = UDim2.fromOffset(160, 130) -- píxeles: se ve igual de grande desde lejos
local ARROW_TIP_SIZE = 44 -- lado del cuadrado girado que hace de punta (píxeles)

local StampedeController = {}

local banner: TextLabel? = nil
local bannerCount = 0 -- cuántos carteles van: así uno viejo no esconde al nuevo

local arrowAttachment: Attachment? = nil
local arrowGui: BillboardGui? = nil
local arrowLabel: TextLabel? = nil
local arrowTip: Frame? = nil

local whistle: Sound? = nil

local function readTarget(): string
	local value = ReplicatedStorage:GetAttribute(Attributes.CROSS_TARGET)
	if typeof(value) == "string" then
		return value
	end
	return ""
end

local function createBanner(playerGui: Instance)
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "StampedeHud"
	screenGui.ResetOnSpawn = false

	local text = Instance.new("TextLabel")
	text.Name = "Banner"
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.28)
	text.Size = UDim2.fromScale(0.85, 0.12)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.BuilderSansExtraBold
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0
	text.Text = ""
	text.Visible = false
	text.Parent = screenGui

	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = 18
	sizeConstraint.MaxTextSize = 64
	sizeConstraint.Parent = text

	screenGui.Parent = playerGui
	banner = text
end

local function createArrow(playerGui: Instance)
	-- Un Attachment en el terreno sirve de "punto en el mundo"; solo existe en este cliente.
	local attachment = Instance.new("Attachment")
	attachment.Name = "CrossArrow"
	attachment.Parent = workspace.Terrain

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CrossArrow"
	billboard.Adornee = attachment
	billboard.AlwaysOnTop = true
	billboard.Size = ARROW_SIZE
	billboard.Enabled = false
	-- Sin esto Roblox la borraría de PlayerGui al reaparecer.
	billboard.ResetOnSpawn = false

	local text = Instance.new("TextLabel")
	text.Name = "Here"
	text.Size = UDim2.new(1, 0, 0, 50)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.BuilderSansExtraBold
	text.TextStrokeTransparency = 0
	text.Text = "¡AQUÍ!"
	text.Parent = billboard

	-- Punta de la flecha: un cuadrado girado 45 grados.
	local tip = Instance.new("Frame")
	tip.Name = "Tip"
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.new(0.5, 0, 0, 90)
	tip.Size = UDim2.fromOffset(ARROW_TIP_SIZE, ARROW_TIP_SIZE)
	tip.Rotation = 45
	tip.BorderSizePixel = 0
	tip.Parent = billboard

	billboard.Parent = playerGui
	arrowAttachment = attachment
	arrowGui = billboard
	arrowLabel = text
	arrowTip = tip
end

-- La flecha se ve solo si hay destino y el jugador local es humano.
local function updateArrow()
	local attachment, billboard = arrowAttachment, arrowGui
	local text, tip = arrowLabel, arrowTip
	if not attachment or not billboard or not text or not tip then
		return
	end
	local color = ZONE_COLORS[readTarget()]
	local position = ReplicatedStorage:GetAttribute(Attributes.CROSS_TARGET_POSITION)
	local isHuman = Players.LocalPlayer:GetAttribute(Attributes.ROL) == "Humano"
	if not color or not isHuman or typeof(position) ~= "Vector3" then
		billboard.Enabled = false
		return
	end
	attachment.WorldPosition = position + ARROW_HEIGHT
	text.TextColor3 = color
	tip.BackgroundColor3 = color
	billboard.Enabled = true
end

-- Silbato y cartel al empezar un cruce (el servidor pone el destino antes que el número).
local function onCrossNumberChanged()
	local current = banner
	local zone = HudText.zoneLabel(readTarget())
	if not current or zone == "" then
		return
	end
	if whistle then
		SoundService:PlayLocalSound(whistle)
	end
	bannerCount += 1
	local myBanner = bannerCount
	current.Text = `¡SILBATO! ¡A la zona {zone}!`
	current.Visible = true
	task.delay(Config.CROSS_BANNER_TIME, function()
		if bannerCount == myBanner then
			current.Visible = false
		end
	end)
end

function StampedeController.Init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	createBanner(playerGui)
	createArrow(playerGui)

	local info = Sounds.Whistle
	if info.id ~= "" then
		local sound = Instance.new("Sound")
		sound.Name = "Whistle"
		sound.SoundId = info.id
		sound.Volume = info.volume
		sound.Parent = SoundService
		whistle = sound
	end
end

function StampedeController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.CROSS_NUMBER)
		:Connect(onCrossNumberChanged)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.CROSS_TARGET):Connect(updateArrow)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.CROSS_TARGET_POSITION)
		:Connect(updateArrow)
	Players.LocalPlayer:GetAttributeChangedSignal(Attributes.ROL):Connect(updateArrow)
	-- Por si el jugador entra con un cruce ya en marcha.
	updateArrow()
end

return StampedeController
