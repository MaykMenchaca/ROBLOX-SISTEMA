--!strict
-- MapMoodController: cambia la luz y el color del cielo mientras TU personaje (o a quien miras
-- desde el lobby) está en un mapa que trae la suya (Maps.LIST[id].mood). En el lobby y en el patio queda la luz de siempre.
-- También la cambia durante el apagón y la niebla: es el ÚNICO dueño de Lighting, así nada pelea con él.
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
local FogRules = require(Shared:WaitForChild("FogRules"))
local Maps = require(Shared:WaitForChild("Maps"))

local MapEventState = require(script.Parent.Parent.MapEventState)

local INTERVAL = 0.3 -- cada cuánto se revisa dónde estás (segundos)
local FADE = TweenInfo.new(0.8, Enum.EasingStyle.Sine)
local FOG_FADE = TweenInfo.new(2.5, Enum.EasingStyle.Sine) -- la niebla sube y se va despacio

-- La niebla cerrada también tapa el cielo: una caja que sigue a la cámara.
local VEIL_SIDE = 400 -- lado de la caja (studs); más allá la niebla ya tapa todo
local VEIL_HIDDEN = 0.06 -- cuánto se alcanza a ver la luna detrás (transparencia)
local NO_FOG: Maps.Fog = { color = Color3.new(), start = 0, finish = 100_000 }

-- Eventos que cambian la luz: de la luz del mapa a la del evento.
local EFFECTS: { [string]: (mood: Maps.Mood) -> Maps.Mood } = {
	Blackout = BlackoutRules.darken,
	Fog = FogRules.thicken,
}

local MapMoodController = {}

local base: Maps.Mood? = nil -- la luz con la que se guardó el lugar
local applied = "" -- id del mapa cuya luz está puesta ("" = la de siempre)
local effect = "" -- evento cuya luz está puesta ("" = ninguno)

local atmosphere: Atmosphere? = nil -- el aire del lugar; se quita mientras hay neblina
local veil: { BasePart } = {} -- paredes y techo que tapan el cielo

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

local function createVeil(): { BasePart }
	local half = VEIL_SIDE / 2
	local parts: { BasePart } = {}
	for _, offset in
		{
			Vector3.new(half, 0, 0),
			Vector3.new(-half, 0, 0),
			Vector3.new(0, 0, half),
			Vector3.new(0, 0, -half),
			Vector3.new(0, half, 0),
		}
	do
		local part = Instance.new("Part")
		part.Name = "FogVeil"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 1
		part.Size = Vector3.new(
			if offset.X ~= 0 then 1 else VEIL_SIDE - 1,
			if offset.Y ~= 0 then 1 else VEIL_SIDE,
			if offset.Z ~= 0 then 1 else VEIL_SIDE - 1
		)
		part:SetAttribute("Offset", offset)
		table.insert(parts, part)
	end
	return parts
end

local function followCamera()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	for _, part in veil do
		if part.Parent then
			part.Position = camera.CFrame.Position + part:GetAttribute("Offset") :: Vector3
		end
	end
end

-- Pone o quita la tapa del cielo, poco a poco.
local function fadeVeil(color: Color3?, fade: TweenInfo)
	if color and #veil == 0 then
		veil = createVeil()
	end
	for _, part in veil do
		if color then
			part.Color = color
			part.Parent = Workspace
		end
		if part.Parent then
			local tween = TweenService:Create(part, fade, {
				Transparency = if color then VEIL_HIDDEN else 1,
			})
			tween.Completed:Once(function(playbackState)
				if not color and playbackState == Enum.PlaybackState.Completed then
					part.Parent = nil
				end
			end)
			tween:Play()
		end
	end
	followCamera()
end

local function apply(mood: Maps.Mood, air: Atmosphere, fade: TweenInfo)
	-- La hora se cambia de golpe: animada, el sol cruzaría el cielo.
	Lighting.ClockTime = mood.clockTime
	TweenService:Create(Lighting, fade, {
		Brightness = mood.brightness,
		ExposureCompensation = mood.exposure,
		Ambient = mood.ambient,
		OutdoorAmbient = mood.outdoorAmbient,
	}):Play()
	TweenService:Create(air, fade, {
		Color = mood.airColor,
		Decay = mood.airDecay,
		Density = mood.airDensity,
		Haze = mood.airHaze,
	}):Play()

	-- Con aire (Atmosphere) Roblox ignora la neblina: solo uno de los dos está puesto.
	local fog = mood.fog
	air.Parent = if fog then nil else Lighting
	local target = fog or NO_FOG
	TweenService:Create(Lighting, if fog then fade else TweenInfo.new(0), {
		FogColor = target.color,
		FogStart = target.start,
		FogEnd = target.finish,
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
	local air = atmosphere or Lighting:FindFirstChildOfClass("Atmosphere")
	if not air then
		return
	end
	atmosphere = air
	followCamera()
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
	local wantedEffect = if inMap
			and event.stage == "Active"
			and EFFECTS[event.kind]
		then event.kind
		else ""
	if wanted == applied and wantedEffect == effect then
		return
	end
	-- Lento solo si la niebla sube o se va estando en el mapa; al entrar o salir, lo normal.
	local isFog = wanted == applied and (wantedEffect == "Fog" or effect == "Fog")
	local moved = wanted ~= applied
	if moved then
		applySky(skyFor(wanted))
	end
	applied = wanted
	effect = wantedEffect
	local mood = if wanted ~= "" and info and info.mood then info.mood else normal
	local change = EFFECTS[effect]
	local light = if change then change(mood) else mood
	local fade = if isFog then FOG_FADE else FADE
	apply(light, air, fade)
	-- Al salir del mapa a media niebla la tapa se quita de golpe: en el lobby se vería una caja.
	local veilColor = if effect == "Fog" and light.fog then light.fog.color else nil
	fadeVeil(veilColor, if moved and not veilColor then TweenInfo.new(0) else fade)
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
