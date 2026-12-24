--!strict
-- MapMoodController: cambia la luz y el color del cielo mientras TU personaje está en un mapa
-- que trae la suya (Maps.LIST[id].mood). En el lobby y en el patio queda la luz de siempre.
-- Solo cambia esta pantalla.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local Maps = require(Shared:WaitForChild("Maps"))

local INTERVAL = 0.3 -- cada cuánto se revisa dónde estás (segundos)
local FADE = TweenInfo.new(0.8, Enum.EasingStyle.Sine)

local MapMoodController = {}

local base: Maps.Mood? = nil -- la luz con la que se guardó el lugar
local applied = "" -- id del mapa cuya luz está puesta ("" = la de siempre)

local function readBase(air: Atmosphere): Maps.Mood
	return {
		clockTime = Lighting.ClockTime,
		brightness = Lighting.Brightness,
		exposure = Lighting.ExposureCompensation,
		ambient = Lighting.Ambient,
		outdoorAmbient = Lighting.OutdoorAmbient,
		airColor = air.Color,
		airDecay = air.Decay,
		airDensity = air.Density,
		airHaze = air.Haze,
	}
end

local function apply(mood: Maps.Mood, air: Atmosphere)
	-- La hora se cambia de golpe: animada, el sol cruzaría el cielo.
	Lighting.ClockTime = mood.clockTime
	TweenService:Create(Lighting, FADE, {
		Brightness = mood.brightness,
		ExposureCompensation = mood.exposure,
		Ambient = mood.ambient,
		OutdoorAmbient = mood.outdoorAmbient,
	}):Play()
	TweenService:Create(air, FADE, {
		Color = mood.airColor,
		Decay = mood.airDecay,
		Density = mood.airDensity,
		Haze = mood.airHaze,
	}):Play()
end

local function update()
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if not air then
		return
	end
	local normal = base or readBase(air)
	base = normal

	local id = ReplicatedStorage:GetAttribute(Attributes.MAP)
	local info = Maps.get(id)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local inMap = root and root:IsA("BasePart") and root.Position.Y < Config.LOBBY_MIN_Y
	local wanted = if inMap and info and info.mood then id :: string else ""
	if wanted == applied then
		return
	end
	applied = wanted
	apply(if wanted ~= "" and info and info.mood then info.mood else normal, air)
end

function MapMoodController.Start()
	task.spawn(function()
		while true do
			update()
			task.wait(INTERVAL)
		end
	end)
end

return MapMoodController
