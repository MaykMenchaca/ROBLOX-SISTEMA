--!strict
-- FxKit: piezas que comparten los efectos de las habilidades (HitFx y SkillFx).
-- Módulo de apoyo del cliente: solo arma emisores, líneas de luz, sonidos y animaciones cortas.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sounds = require(Shared:WaitForChild("Sounds"))

type Voices = { sounds: { Sound }, next: number }

local GROUND_RAY = Vector3.new(0, -14, 0) -- hasta dónde se busca el piso (studs)
local FEET_OFFSET = Vector3.new(0, -2.8, 0) -- de la raíz del personaje a sus pies (sin piso cerca)
local GROUND_LIFT = Vector3.new(0, 0.25, 0) -- para que el efecto no se hunda en el piso
local PITCH_MIN, PITCH_MAX = 0.94, 1.08 -- cada vez suena un poco distinto
local VOICES = 2 -- veces que un mismo sonido suelto puede sonar a la vez

local rng = Random.new()
local voicesByName: { [string]: Voices } = {}

local FxKit = {}

-- Hojas de 4x4 cuadros hechas en Blender (scripts/arte). Van en gris: el color lo pone el efecto.
FxKit.TEXTURE_FLASH = "rbxassetid://77317695348239"
FxKit.TEXTURE_RING = "rbxassetid://80033160011536"
FxKit.TEXTURE_SMOKE = "rbxassetid://131072931150510"
FxKit.TEXTURE_SPARK = "rbxasset://textures/particles/sparkles_main.dds" -- viene con Roblox

function FxKit.newEmitter(name: string, texture: string, lifetime: number): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = texture
	emitter.Enabled = false -- solo suelta partículas con :Emit
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(lifetime)
	emitter.Speed = NumberRange.new(0)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	return emitter
end

-- Hace que el emisor pase los 16 cuadros una sola vez durante la vida de la partícula.
function FxKit.flipbook(emitter: ParticleEmitter)
	emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
end

-- Nube de humo suave que sale hacia todos lados.
function FxKit.newSmoke(lifetime: number): ParticleEmitter
	local smoke = FxKit.newEmitter("Smoke", FxKit.TEXTURE_SMOKE, lifetime)
	FxKit.flipbook(smoke)
	smoke.Lifetime = NumberRange.new(lifetime * 0.8, lifetime)
	smoke.Speed = NumberRange.new(4, 7)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Drag = 4
	smoke.Size = NumberSequence.new(2.2, 4)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-40, 40)
	smoke.LightEmission = 0
	smoke.LightInfluence = 0.25
	smoke.Transparency = NumberSequence.new(0.35, 0.7)
	return smoke
end

-- Línea de luz (apagada) entre dos puntos. `curve` distinto de 0 la dobla en arco.
function FxKit.newBeam(
	name: string,
	parent: Instance,
	from: Attachment,
	to: Attachment,
	curve: number
): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.CurveSize0 = curve
	beam.CurveSize1 = curve
	beam.Segments = 16
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Enabled = false
	beam.Parent = parent
	return beam
end

-- Pieza que solo sirve para efectos: no choca, no la detectan rayos ni toques.
function FxKit.newPart(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one * 0.1
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- Largo de los brazos de una curva de Bézier que imita un arco de círculo.
function FxKit.arcCurve(angle: number, radius: number): number
	return 4 / 3 * math.tan(angle / 4) * radius
end

-- ¿Está tan lejos de la cámara que no vale la pena dibujarlo?
function FxKit.isFar(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera == nil
		or (camera.CFrame.Position - position).Magnitude > Config.HIT_FX_MAX_DISTANCE
end

-- Punto del piso debajo de `position` (los personajes no cuentan como piso).
function FxKit.ground(position: Vector3): Vector3
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(ignore, character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(position, GROUND_RAY, params)
	return (if hit then hit.Position else position + FEET_OFFSET) + GROUND_LIFT
end

-- Sonido 3D (se oye más bajo cuanto más lejos). Con `id` vacío devuelve nil.
function FxKit.newSound(name: Sounds.SoundName, parent: Instance): Sound?
	local info = Sounds[name]
	if info.id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = info.id
	sound.Volume = info.volume
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMaxDistance = Config.FX_SOUND_MAX_DISTANCE
	sound.Parent = parent
	return sound
end

function FxKit.play(sound: Sound?)
	if sound then
		sound.PlaybackSpeed = rng:NextNumber(PITCH_MIN, PITCH_MAX)
		sound.TimePosition = 0
		sound:Play()
	end
end

-- Sonidos de un nombre, cada uno en su propio punto. Se arman una vez y se reutilizan.
local function voicesFor(name: Sounds.SoundName): Voices
	local voices = voicesByName[name]
	if not voices then
		voices = { sounds = {}, next = 1 }
		voicesByName[name] = voices
		for _ = 1, VOICES do
			local point = Instance.new("Attachment")
			point.Name = `Sound{name}`
			local sound = FxKit.newSound(name, point)
			if not sound then
				point:Destroy()
				break
			end
			point.Parent = Workspace.Terrain
			table.insert(voices.sounds, sound)
		end
	end
	return voices
end

-- Suena en un punto del mundo.
function FxKit.soundAt(name: Sounds.SoundName, position: Vector3)
	local voices = voicesFor(name)
	local sound = voices.sounds[voices.next]
	if not sound then
		return -- sin id todavía
	end
	voices.next = voices.next % #voices.sounds + 1
	local point = sound.Parent
	if point and point:IsA("Attachment") then
		point.WorldPosition = position
	end
	FxKit.play(sound)
end

-- Descarga los sonidos antes del primer uso, para que no lleguen tarde. No espera.
function FxKit.preloadSounds(names: { Sounds.SoundName })
	local assets: { Instance } = {}
	for _, name in names do
		for _, sound in voicesFor(name).sounds do
			table.insert(assets, sound)
		end
	end
	task.spawn(function()
		ContentProvider:PreloadAsync(assets)
	end)
end

-- Llama a `step` en cada cuadro con un avance de 0 a 1 y se apaga sola al llegar a 1.
-- Devuelve la conexión, para poder cortarla si el efecto se reutiliza antes.
function FxKit.animate(duration: number, step: (alpha: number) -> ()): RBXScriptConnection
	local elapsed = 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		local alpha = math.min(elapsed / duration, 1)
		if alpha >= 1 then
			connection:Disconnect()
		end
		step(alpha)
	end)
	step(0)
	return connection
end

return FxKit
