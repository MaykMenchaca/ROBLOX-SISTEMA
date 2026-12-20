--!strict
-- HitFx: los efectos de un golpe (destello, onda, chispas, humo, luz, texto y sonido).
-- Módulo de apoyo del cliente: solo dibuja; quién golpeó y a quién lo decide el servidor.
-- Los dibujos animados (hojas de 4x4 cuadros) se hicieron en Blender y van en gris: el
-- color lo pone cada efecto, así sirven también para otras habilidades.
-- Todo se arma una sola vez y se reutiliza: un golpe no crea partículas nuevas.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sounds = require(Shared:WaitForChild("Sounds"))

local CameraRig = require(script.Parent.CameraRig)

type HitRig = {
	anchor: Attachment,
	flash: ParticleEmitter,
	ring: ParticleEmitter,
	sparks: ParticleEmitter,
	smoke: ParticleEmitter,
	light: PointLight,
	lightTween: Tween?,
	gui: BillboardGui,
	label: TextLabel,
	scale: UIScale,
	tweens: { Tween },
	sounds: { [string]: Sound },
	uses: number,
}
type SwingRig = { part: Part, glow: Beam, core: Beam, sound: Sound?, uses: number }

local TEXTURE_FLASH = "rbxassetid://77317695348239"
local TEXTURE_RING = "rbxassetid://80033160011536"
local TEXTURE_SMOKE = "rbxassetid://131072931150510"
local TEXTURE_SPARK = "rbxasset://textures/particles/sparkles_main.dds" -- viene con Roblox

local POOL_SIZE = 3 -- golpes que se pueden ver a la vez (al llegar otro se recicla el más viejo)

local FLASH_TIME = 0.32 -- segundos
local FLASH_SIZE = 8 -- studs
local RING_TIME = 0.42
local RING_SIZE = 11
local SMOKE_TIME = 0.7
local SMOKE_COUNT = 3
local SPARK_COUNT = 12
local LIGHT_BRIGHTNESS = 4
local LIGHT_RANGE = 16
local LIGHT_INFO = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local TEXT_SIZE = UDim2.fromScale(8, 2.6) -- studs
-- La Z acerca el texto a la cámara: así no lo tapa el golpeado (AlwaysOnTop no se dibujaba).
local TEXT_START = Vector3.new(0, 2.4, 3)
local TEXT_END = Vector3.new(0, 3.8, 3)
local TEXT_MAX_TILT = 14 -- grados: cada golpe sale chueco para un lado distinto
local TEXT_POP = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TEXT_RISE = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TEXT_FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4)
local TEXT_LIFE = 0.8

local SWING_RADIUS = 4.6 -- studs
local SWING_ARC = math.rad(110) -- largo de la estela
local SWING_TURN = math.rad(65) -- cuánto barre hacia el lado contrario
local SWING_INFO = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SWING_LIFE = 0.28
local SWING_HEIGHT = Vector3.new(0, 0.6, 0)

local PITCH_MIN, PITCH_MAX = 0.94, 1.08 -- cada golpe suena un poco distinto

local rng = Random.new()
local hits: { HitRig } = {}
local swings: { SwingRig } = {}
local nextHit, nextSwing = 1, 1

local HitFx = {}

local function newEmitter(name: string, texture: string, lifetime: number): ParticleEmitter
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
local function flipbook(emitter: ParticleEmitter)
	emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
end

local function newSound(name: Sounds.SoundName, parent: Instance): Sound?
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

local function play(sound: Sound?)
	if sound then
		sound.PlaybackSpeed = rng:NextNumber(PITCH_MIN, PITCH_MAX)
		sound.TimePosition = 0
		sound:Play()
	end
end

local function newHitRig(): HitRig
	local anchor = Instance.new("Attachment")
	anchor.Name = "HitFx"

	local flash = newEmitter("Flash", TEXTURE_FLASH, FLASH_TIME)
	flipbook(flash)
	flash.Size = NumberSequence.new(FLASH_SIZE)
	flash.Rotation = NumberRange.new(0, 360)
	flash.Brightness = 1.5 -- más que esto y todo se vuelve una mancha blanca
	flash.ZOffset = 2.5
	flash.Parent = anchor

	local ring = newEmitter("Ring", TEXTURE_RING, RING_TIME)
	flipbook(ring)
	ring.Size = NumberSequence.new(RING_SIZE)
	ring.Rotation = NumberRange.new(0, 360)
	ring.Brightness = 1.4
	ring.ZOffset = 1.5
	ring.Parent = anchor

	local sparks = newEmitter("Sparks", TEXTURE_SPARK, 0.4)
	sparks.Lifetime = NumberRange.new(0.25, 0.5)
	sparks.Speed = NumberRange.new(18, 34)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 5
	sparks.Acceleration = Vector3.new(0, -30, 0)
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Squash = NumberSequence.new(1.6, 0.4) -- alargadas en la dirección en que vuelan
	sparks.Size = NumberSequence.new(0.9, 0)
	sparks.Brightness = 2.5
	sparks.ZOffset = 2
	sparks.Parent = anchor

	local smoke = newEmitter("Smoke", TEXTURE_SMOKE, SMOKE_TIME)
	flipbook(smoke)
	smoke.Lifetime = NumberRange.new(SMOKE_TIME * 0.8, SMOKE_TIME)
	smoke.Speed = NumberRange.new(4, 7)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Drag = 4
	smoke.Size = NumberSequence.new(2.2, 4)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-40, 40)
	smoke.LightEmission = 0
	smoke.LightInfluence = 0.25
	smoke.Transparency = NumberSequence.new(0.35, 0.7)
	smoke.ZOffset = -1 -- detrás del destello
	smoke.Parent = anchor

	local light = Instance.new("PointLight")
	light.Brightness = 0
	light.Range = LIGHT_RANGE
	light.Enabled = false
	light.Parent = anchor

	local gui = Instance.new("BillboardGui")
	gui.Name = "HitText"
	gui.Size = TEXT_SIZE
	gui.MaxDistance = Config.HIT_FX_MAX_DISTANCE
	gui.LightInfluence = 0
	gui.Enabled = false
	gui.Adornee = anchor

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.9, 0.8)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Bangers
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	label.Parent = gui
	gui.Parent = anchor

	anchor.Parent = Workspace.Terrain
	return {
		anchor = anchor,
		flash = flash,
		ring = ring,
		sparks = sparks,
		smoke = smoke,
		light = light,
		lightTween = nil,
		gui = gui,
		label = label,
		scale = scale,
		tweens = {},
		sounds = {},
		uses = 0,
	}
end

local function newBeam(
	name: string,
	part: Part,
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
	beam.Parent = part
	return beam
end

-- Estela curva: dos Beams entre los extremos de un arco de círculo (brillo ancho y centro blanco).
local function newSwingRig(): SwingRig
	local part = Instance.new("Part")
	part.Name = "SwingFx"
	part.Size = Vector3.one * 0.1
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false

	-- Cada extremo mira (eje X) a lo largo del arco, para que la curva salga redonda.
	local function tip(angle: number): Attachment
		local attachment = Instance.new("Attachment")
		local around = CFrame.Angles(0, angle, 0)
		attachment.CFrame = around * CFrame.new(0, 0, -SWING_RADIUS)
		attachment.Parent = part
		return attachment
	end
	local from = tip(-SWING_ARC / 2)
	local to = tip(SWING_ARC / 2)
	-- Largo de los brazos de una curva de Bézier que imita un arco de círculo.
	local curve = 4 / 3 * math.tan(SWING_ARC / 4) * SWING_RADIUS

	local glow = newBeam("Glow", part, from, to, -curve)
	glow.Brightness = 2
	glow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.6, 0.45),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	local core = newBeam("Core", part, from, to, -curve)
	core.Brightness = 3
	core.ZOffset = 0.2
	core.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.7),
		NumberSequenceKeypoint.new(1, 0),
	})
	part.Parent = Workspace.Terrain
	return { part = part, glow = glow, core = core, sound = newSound("BatSwing", part), uses = 0 }
end

local function isFar(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera == nil
		or (camera.CFrame.Position - position).Magnitude > Config.HIT_FX_MAX_DISTANCE
end

-- Carga los dibujos y sonidos antes del primer golpe, para que no salga vacío.
function HitFx.preload()
	for _ = #hits + 1, POOL_SIZE do
		table.insert(hits, newHitRig())
	end
	for _ = #swings + 1, POOL_SIZE do
		table.insert(swings, newSwingRig())
	end
	task.spawn(function()
		local assets: { Instance } = { hits[1].anchor }
		for _, name in { "Bonk", "BatSwing" } :: { Sounds.SoundName } do
			local sound = newSound(name, hits[1].anchor)
			if sound then
				hits[1].sounds[name] = sound
				table.insert(assets, sound)
			end
		end
		ContentProvider:PreloadAsync(assets)
	end)
end

-- Estela del bate delante de quien golpea. `look` es hacia donde mira.
function HitFx.swing(origin: Vector3, look: Vector3, color: Color3)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 or isFar(origin) or #swings == 0 then
		return
	end
	local rig = swings[nextSwing]
	nextSwing = nextSwing % #swings + 1
	rig.uses += 1
	local use = rig.uses

	local center = origin + SWING_HEIGHT
	local facing = CFrame.lookAt(center, center + flat) * CFrame.Angles(0, 0, math.rad(12))
	rig.part.CFrame = facing * CFrame.Angles(0, -SWING_TURN, 0)
	rig.glow.Color = ColorSequence.new(color)
	for _, beam in { rig.glow, rig.core } do
		beam.Width0 = 0.1
		beam.Width1 = if beam == rig.glow then 3.2 else 1
		beam.Enabled = true
		TweenService:Create(beam, SWING_INFO, { Width0 = 0, Width1 = 0 }):Play()
	end
	TweenService:Create(rig.part, SWING_INFO, { CFrame = facing * CFrame.Angles(0, SWING_TURN, 0) })
		:Play()
	play(rig.sound)

	task.delay(SWING_LIFE, function()
		if rig.uses == use then
			rig.glow.Enabled = false
			rig.core.Enabled = false
		end
	end)
end

local function popText(rig: HitRig, text: string, color: Color3)
	for _, tween in rig.tweens do
		tween:Cancel()
	end
	table.clear(rig.tweens)

	local label = rig.label
	local stroke = label:FindFirstChildOfClass("UIStroke")
	label.Text = text
	label.TextTransparency = 0
	label.Rotation = rng:NextNumber(-TEXT_MAX_TILT, TEXT_MAX_TILT)
	rig.scale.Scale = 0.2
	rig.gui.StudsOffset = TEXT_START
	rig.gui.Enabled = true

	local goals: { { any } } = {
		{ rig.scale, TEXT_POP, { Scale = 1 } },
		{ rig.gui, TEXT_RISE, { StudsOffset = TEXT_END } },
		{ label, TEXT_FADE, { TextTransparency = 1 } },
	}
	if stroke then
		stroke.Color = color:Lerp(Color3.new(0, 0, 0), 0.35)
		stroke.Transparency = 0
		table.insert(goals, { stroke, TEXT_FADE, { Transparency = 1 } })
	end
	for _, goal in goals do
		local tween = TweenService:Create(goal[1], goal[2], goal[3])
		table.insert(rig.tweens, tween)
		tween:Play()
	end
end

-- Golpe completo en `position`. `isMine` = lo dio este jugador (tiembla más la cámara).
function HitFx.hit(position: Vector3, text: string, color: Color3, isMine: boolean)
	if isFar(position) or #hits == 0 then
		return
	end
	local rig = hits[nextHit]
	nextHit = nextHit % #hits + 1
	rig.uses += 1
	local use = rig.uses

	rig.anchor.WorldPosition = position
	local tint = ColorSequence.new(color)
	rig.flash.Color = tint
	rig.ring.Color = tint
	rig.sparks.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	rig.smoke.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.45))
	rig.flash:Emit(1)
	rig.ring:Emit(1)
	rig.sparks:Emit(SPARK_COUNT)
	rig.smoke:Emit(SMOKE_COUNT)

	local previous = rig.lightTween
	if previous then
		previous:Cancel()
	end
	rig.light.Color = color
	rig.light.Brightness = LIGHT_BRIGHTNESS
	rig.light.Enabled = true
	local tween = TweenService:Create(rig.light, LIGHT_INFO, { Brightness = 0 })
	rig.lightTween = tween
	tween:Play()

	popText(rig, text, color)

	local sound = rig.sounds.Bonk or newSound("Bonk", rig.anchor)
	if sound then
		rig.sounds.Bonk = sound
		play(sound)
	end

	if isMine then
		CameraRig.shake(Config.HIT_SHAKE_STRENGTH, Config.HIT_SHAKE_TIME)
	end

	task.delay(TEXT_LIFE, function()
		if rig.uses == use then
			rig.gui.Enabled = false
			rig.light.Enabled = false
		end
	end)
end

return HitFx
