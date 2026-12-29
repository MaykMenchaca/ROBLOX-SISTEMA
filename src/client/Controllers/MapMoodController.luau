--!strict
-- MapMoodController: cambia la luz y el color del cielo mientras TU personaje (o a quien miras
-- desde el lobby) está en un mapa que trae la suya (Maps.LIST[id].mood). En el lobby y en el patio queda la luz de siempre.
-- También baja la luz durante el apagón: es el ÚNICO dueño de Lighting, así nada pelea con él.
-- Solo cambia esta pantalla.

local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local BlackoutRules = require(Shared:WaitForChild("BlackoutRules"))
local Config = require(Shared:WaitForChild("Config"))
local Maps = require(Shared:WaitForChild("Maps"))

local MapEventState = require(script.Parent.Parent.MapEventState)

local INTERVAL = 0.3 -- cada cuánto se revisa dónde estás (segundos)
local FADE = TweenInfo.new(0.8, Enum.EasingStyle.Sine)

local MapMoodController = {}

local base: Maps.Mood? = nil -- la luz con la que se guardó el lugar
local applied = "" -- id del mapa cuya luz está puesta ("" = la de siempre)
local dark = false -- la luz puesta es la del apagón

local baseSky: Sky? = nil -- el cielo con el que se guardó el lugar
local skies: { [string]: Sky } = {} -- un cielo por mapa, creado una sola vez

-- Cielo de un mapa (nil si usa el de siempre). Se empieza a descargar desde que se anuncia.
local function skyFor(id: string): Sky?
	local info = Maps.get(id)
	local faces = info and info.mood and info.mood.sky
	if not faces or skies[id] then
		return skies[id]
	end
	local sky = Instance.new("Sky")
	sky.Name = id
	sky.CelestialBodiesShown = false -- los soles ya vienen pintados
	sky.SkyboxFt, sky.SkyboxBk = faces.Ft, faces.Bk
	sky.SkyboxLf, sky.SkyboxRt = faces.Lf, faces.Rt
	sky.SkyboxUp, sky.SkyboxDn = faces.Up, faces.Dn
	skies[id] = sky
	task.spawn(function()
		ContentProvider:PreloadAsync({ sky })
	end)
	return sky
end

local function applySky(sky: Sky?)
	local normal = baseSky or Lighting:FindFirstChildOfClass("Sky")
	baseSky = normal
	local wanted = sky or normal
	for _, child in Lighting:GetChildren() do
		if child:IsA("Sky") and child ~= wanted then
			child.Parent = nil
		end
	end
	if wanted then
		wanted.Parent = Lighting
	end
end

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

-- El cuerpo que se está viendo: el tuyo o, si miras la ronda desde el lobby, el del otro jugador.
local function viewedRoot(): BasePart?
	local camera = Workspace.CurrentCamera
	local subject = camera and camera.CameraSubject
	if
		Players.LocalPlayer:GetAttribute(Attributes.WATCHING)
		and subject
		and subject:IsA("Humanoid")
	then
		return subject.RootPart
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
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
	if info then
		skyFor(id :: string)
	end
	local root = viewedRoot()
	local inMap = root ~= nil and root.Position.Z < Config.LOBBY_MIN_Z
	local wanted = if inMap and info and info.mood then id :: string else ""
	local event = MapEventState.get()
	local wantDark = inMap == true and event.kind == "Blackout" and event.stage == "Active"
	if wanted == applied and wantDark == dark then
		return
	end
	if wanted ~= applied then
		applySky(skyFor(wanted))
	end
	applied = wanted
	dark = wantDark
	local mood = if wanted ~= "" and info and info.mood then info.mood else normal
	apply(if dark then BlackoutRules.darken(mood) else mood, air)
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
