--!strict
-- SkillFx: efectos del chorro de agua, el salto y el rugido (el bate está en HitFx).
-- Módulo de apoyo del cliente: solo dibuja lo que el servidor avisa; no decide nada.
-- Las piezas se arman una vez y se reutilizan, igual que en HitFx.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local CameraRig = require(script.Parent.CameraRig)
local FxKit = require(script.Parent.FxKit)
local HitFx = require(script.Parent.HitFx)

type JetRig = {
	from: Attachment,
	to: Attachment,
	glow: Beam,
	core: Beam,
	spray: ParticleEmitter,
	ring: ParticleEmitter,
	drops: ParticleEmitter,
	mist: ParticleEmitter,
	animation: RBXScriptConnection?,
}
type RingRig = {
	part: Part,
	tips: { Attachment },
	beams: { Beam },
	animation: RBXScriptConnection?,
}

local WHITE = Color3.new(1, 1, 1)
local WATER_COLOR = Color3.fromRGB(50, 180, 255)
local LEAP_COLOR = Color3.fromRGB(120, 255, 70)
local ROAR_COLOR = Color3.fromRGB(255, 45, 60)
local DUST_COLOR = Color3.fromRGB(190, 185, 205)

-- Chorro de agua: la punta sale rápido y la cola la alcanza (avances de 0 a 1).
local JET_POOL = 3
local JET_TIME = 0.5 -- segundos
local JET_HEAD = 0.18 -- la punta llega en este avance; ahí salpica
local JET_TAIL = 0.5 -- la cola empieza a moverse en este avance
local JET_WIDTH = 1.2 -- studs
local JET_CORE = 0.3 -- el centro blanco, como parte del ancho
local SPLASH_TEXT = "¡SPLASH!"

-- Aros de luz en el piso: 4 arcos de 90° forman un círculo completo.
local RING_POOL = 6
local RING_ARC = math.rad(90)

-- Salto del zombie.
local DUST_LIFT = Vector3.new(0, 0.9, 0) -- para que la nube no se corte contra el piso
local LEAP_DUST = 5 -- nubes al arrancar y al caer
local LEAP_RING = 7 -- radio del aro de polvo (studs)
local LEAP_RING_TIME = 0.35
local LEAP_TRAIL_LIFE = 0.35
-- Estelas: x = separación a los lados, y = altura, ancho (studs) y transparencia.
local LEAP_TRAILS = {
	{ x = 0, y = -0.4, width = 2.2, transparency = 0.8 },
	{ x = -1.2, y = 0.7, width = 0.35, transparency = 0.15 },
	{ x = 1.2, y = 0.7, width = 0.35, transparency = 0.15 },
}

-- Rugido: aviso (el piso se llena hasta el borde real) y tres ondas.
local DISC_POOL = 2
local DISC_HEIGHT = 0.12 -- studs
local DISC_TRANSPARENCY = 0.84
local WARN_WIDTH = 0.9 -- grosor del borde del aviso (studs)
local ROAR_TEXT = "¡GRRR!"
local ROAR_SIZE = 1.35
local ROAR_WAVES = 3
local ROAR_WAVE_GAP = 0.08 -- segundos entre ondas
local ROAR_WAVE_TIME = 0.45
local ROAR_WAVE_WIDTH = 2.6 -- studs
local ROAR_DUST = 6
local HEAD_HEIGHT = Vector3.new(0, 1.5, 0)

local jets: { JetRig } = {}
local rings: { RingRig } = {}
local discs: { Part } = {}
local dust: { Attachment } = {}
local nextJet, nextRing, nextDisc, nextDust = 1, 1, 1, 1

local SkillFx = {}

-- Frena al final: rápido al salir y suave al llegar.
local function easeOut(alpha: number): number
	return 1 - (1 - alpha) ^ 3
end

local function stop(animation: RBXScriptConnection?)
	if animation then
		animation:Disconnect()
	end
end

local function newPoint(name: string): Attachment
	local point = Instance.new("Attachment")
	point.Name = name
	point.Parent = Workspace.Terrain
	return point
end

-- Gotas que vuelan y caen.
local function newDrops(name: string, minSpeed: number, maxSpeed: number): ParticleEmitter
	local drops = FxKit.newEmitter(name, FxKit.TEXTURE_SPARK, 0.5)
	drops.Lifetime = NumberRange.new(0.3, 0.6)
	drops.Speed = NumberRange.new(minSpeed, maxSpeed)
	drops.Acceleration = Vector3.new(0, -60, 0)
	drops.Orientation = Enum.ParticleOrientation.VelocityParallel
	drops.Squash = NumberSequence.new(1.2, 0.3)
	drops.Size = NumberSequence.new(0.8, 0.1)
	drops.Color = ColorSequence.new(WHITE, WATER_COLOR)
	drops.Brightness = 2
	drops.ZOffset = 1
	return drops
end

local function newJetRig(): JetRig
	local from = newPoint("JetFrom")
	local to = newPoint("JetTo")
	local glow = FxKit.newBeam("JetGlow", from, from, to, 0)
	glow.Color = ColorSequence.new(WATER_COLOR)
	glow.Brightness = 2
	glow.Transparency = NumberSequence.new(0.6, 0.15)
	local core = FxKit.newBeam("JetCore", from, from, to, 0)
	core.Color = ColorSequence.new(WHITE)
	core.Brightness = 2.5
	core.ZOffset = 0.2
	core.Transparency = NumberSequence.new(0.4, 0)

	local spray = newDrops("Spray", 14, 26) -- sale de la boquilla hacia adelante
	spray.EmissionDirection = Enum.NormalId.Front
	spray.SpreadAngle = Vector2.new(16, 16)
	spray.Parent = from

	local ring = FxKit.newEmitter("Ring", FxKit.TEXTURE_RING, 0.35)
	FxKit.flipbook(ring)
	ring.Size = NumberSequence.new(6)
	ring.Rotation = NumberRange.new(0, 360)
	ring.Color = ColorSequence.new(WATER_COLOR)
	ring.ZOffset = 1.5
	ring.Parent = to

	local drops = newDrops("Drops", 12, 24)
	drops.SpreadAngle = Vector2.new(75, 75) -- hacia arriba, como un charco pisado
	drops.Parent = to

	local mist = FxKit.newSmoke(0.5)
	mist.Color = ColorSequence.new(WATER_COLOR:Lerp(WHITE, 0.6))
	mist.Size = NumberSequence.new(1.4, 2.8)
	mist.Parent = to

	return {
		from = from,
		to = to,
		glow = glow,
		core = core,
		spray = spray,
		ring = ring,
		drops = drops,
		mist = mist,
		animation = nil,
	}
end

local function newRingRig(): RingRig
	local part = FxKit.newPart("GroundRing")
	local tips: { Attachment } = {}
	for index = 1, 4 do
		local tip = Instance.new("Attachment")
		tip.Name = `Tip{index}`
		tip.Parent = part
		table.insert(tips, tip)
	end
	local beams: { Beam } = {}
	for index = 1, 4 do
		local beam = FxKit.newBeam("Arc", part, tips[index], tips[index % 4 + 1], 0)
		beam.FaceCamera = false -- acostado en el piso: así los 4 arcos se unen sin picos
		table.insert(beams, beam)
	end
	part.Parent = Workspace.Terrain
	return { part = part, tips = tips, beams = beams, animation = nil }
end

local function newDisc(): Part
	local disc = FxKit.newPart("RoarArea")
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Color = ROAR_COLOR
	disc.Parent = Workspace.Terrain
	return disc
end

local function newDust(): Attachment
	local point = newPoint("Dust")
	local smoke = FxKit.newSmoke(0.7)
	-- Casi a ras del piso y hacia todos lados.
	smoke.SpreadAngle = Vector2.new(80, 80)
	smoke.Speed = NumberRange.new(6, 13)
	smoke.Size = NumberSequence.new(1.2, 3)
	smoke.Transparency = NumberSequence.new(0.5, 0.85)
	smoke.Color = ColorSequence.new(DUST_COLOR)
	smoke.Parent = point
	return point
end

local function puff(position: Vector3, count: number)
	local point = dust[nextDust]
	nextDust = nextDust % #dust + 1
	point.WorldPosition = position + DUST_LIFT
	local smoke = point:FindFirstChildOfClass("ParticleEmitter")
	if smoke then
		smoke:Emit(count)
	end
end

-- Aro de luz en el piso que pasa de un radio y grosor a otros. Al final se apaga.
local function groundRing(
	center: Vector3,
	color: Color3,
	fromRadius: number,
	toRadius: number,
	fromWidth: number,
	toWidth: number,
	duration: number
)
	local rig = rings[nextRing]
	nextRing = nextRing % #rings + 1
	stop(rig.animation)
	rig.part.CFrame = CFrame.new(center)
	for _, beam in rig.beams do
		beam.Color = ColorSequence.new(color)
		beam.Brightness = 2
		beam.Enabled = true
	end
	rig.animation = FxKit.animate(duration, function(alpha)
		local eased = easeOut(alpha)
		local radius = fromRadius + (toRadius - fromRadius) * eased
		local width = fromWidth + (toWidth - fromWidth) * alpha
		local curve = -FxKit.arcCurve(RING_ARC, radius)
		for index, tip in rig.tips do
			tip.CFrame = CFrame.Angles(0, RING_ARC * (index - 1), 0) * CFrame.new(0, 0, -radius)
		end
		for _, beam in rig.beams do
			beam.CurveSize0 = curve
			beam.CurveSize1 = curve
			beam.Width0 = width
			beam.Width1 = width
			beam.Enabled = alpha < 1
		end
	end)
end

-- Arma todas las piezas antes del primer uso.
function SkillFx.preload()
	for _ = #jets + 1, JET_POOL do
		table.insert(jets, newJetRig())
	end
	for _ = #rings + 1, RING_POOL do
		table.insert(rings, newRingRig())
	end
	for _ = #discs + 1, DISC_POOL do
		table.insert(discs, newDisc())
	end
	for _ = #dust + 1, JET_POOL do
		table.insert(dust, newDust())
	end
	FxKit.preloadSounds({ "WaterShot", "Leap", "LeapLand", "RoarWarn" })
end

-- Chorro de agua de `from` a `to`. `didHit` = le dio a un zombie (salpicón grande con texto).
function SkillFx.water(from: Vector3, to: Vector3, didHit: boolean)
	local path = to - from
	if #jets == 0 or path.Magnitude < 0.1 or (FxKit.isFar(from) and FxKit.isFar(to)) then
		return
	end
	local rig = jets[nextJet]
	nextJet = nextJet % #jets + 1
	stop(rig.animation)

	rig.from.WorldCFrame = CFrame.lookAt(from, to)
	rig.to.WorldPosition = from
	rig.glow.Enabled = true
	rig.core.Enabled = true
	rig.spray:Emit(8)
	FxKit.soundAt("WaterShot", from)

	local splashed = false
	rig.animation = FxKit.animate(JET_TIME, function(alpha)
		local head = math.min(alpha / JET_HEAD, 1)
		local tail = math.clamp((alpha - JET_TAIL) / (1 - JET_TAIL), 0, 1)
		rig.from.WorldPosition = from + path * tail
		rig.to.WorldPosition = from + path * head
		local width = JET_WIDTH * (1 - tail * 0.7)
		rig.glow.Width0 = width * 0.4
		rig.glow.Width1 = width
		rig.core.Width0 = width * 0.4 * JET_CORE
		rig.core.Width1 = width * JET_CORE
		if alpha >= 1 then
			rig.glow.Enabled = false
			rig.core.Enabled = false
		end
		if head >= 1 and not splashed then
			splashed = true
			rig.drops:Emit(if didHit then 16 else 8)
			rig.mist:Emit(2)
			if didHit then
				HitFx.hit(
					to,
					{ text = SPLASH_TEXT, color = WATER_COLOR, size = 0.8, sound = "WaterSplash" }
				)
			else
				rig.ring:Emit(1)
			end
		end
	end)
end

-- Estelas verdes pegadas al zombie mientras salta. Viven solo lo que dura el salto.
local function addTrails(root: BasePart)
	for _, spec in LEAP_TRAILS do
		local top = Instance.new("Attachment")
		top.Position = Vector3.new(spec.x, spec.y + spec.width / 2, 0)
		top.Parent = root
		local bottom = Instance.new("Attachment")
		bottom.Position = Vector3.new(spec.x, spec.y - spec.width / 2, 0)
		bottom.Parent = root

		local trail = Instance.new("Trail")
		trail.Name = "LeapTrail"
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Lifetime = LEAP_TRAIL_LIFE
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.Brightness = 1.2
		trail.Color = ColorSequence.new(LEAP_COLOR)
		trail.Transparency = NumberSequence.new(spec.transparency, 1)
		trail.WidthScale = NumberSequence.new(1, 0.2)
		trail.Parent = root

		task.delay(Config.LEAP_TIME, function()
			trail.Enabled = false
			task.wait(LEAP_TRAIL_LIFE)
			trail:Destroy()
			top:Destroy()
			bottom:Destroy()
		end)
	end
end

local function leapDust(position: Vector3)
	local ground = FxKit.ground(position)
	puff(ground, LEAP_DUST)
	groundRing(ground, LEAP_COLOR, 1, LEAP_RING, 1.2, 0, LEAP_RING_TIME)
end

-- Salto del zombie: polvo al arrancar, estelas en el aire y polvo al caer.
function SkillFx.leap(origin: Vector3, character: Model?, isMine: boolean)
	if #rings == 0 or FxKit.isFar(origin) then
		return
	end
	leapDust(origin)
	FxKit.soundAt("Leap", origin)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	addTrails(root)
	task.delay(Config.LEAP_TIME, function()
		-- Pudo morir o salir a medio salto: entonces no hay caída que dibujar.
		if not root:IsDescendantOf(Workspace) then
			return
		end
		leapDust(root.Position)
		FxKit.soundAt("LeapLand", root.Position)
		if isMine then
			CameraRig.shake(Config.HIT_SHAKE_STRENGTH * 0.6, Config.HIT_SHAKE_TIME)
		end
	end)
end

-- Aviso del rugido: el piso se llena de rojo hasta el borde exacto que va a alcanzar.
-- Cuando se llena, ruge: así los humanos saben cuánto tiempo tienen para salir.
function SkillFx.roarWarning(origin: Vector3)
	if #discs == 0 or FxKit.isFar(origin) then
		return
	end
	FxKit.soundAt("RoarWarn", origin)
	local ground = FxKit.ground(origin)
	groundRing(
		ground,
		ROAR_COLOR,
		Config.ROAR_RADIUS,
		Config.ROAR_RADIUS,
		WARN_WIDTH * 0.4,
		WARN_WIDTH,
		Config.ROAR_WINDUP
	)

	local disc = discs[nextDisc]
	nextDisc = nextDisc % #discs + 1
	disc.CFrame = CFrame.new(ground) * CFrame.Angles(0, 0, math.rad(90)) -- acostado
	disc.Transparency = DISC_TRANSPARENCY
	FxKit.animate(Config.ROAR_WINDUP, function(alpha)
		local diameter = Config.ROAR_RADIUS * 2 * alpha
		disc.Size = Vector3.new(DISC_HEIGHT, diameter, diameter)
		if alpha >= 1 then
			disc.Transparency = 1
		end
	end)
end

-- Rugido: tres ondas que salen del zombie. Tiembla la cámara de quien esté dentro del área.
function SkillFx.roar(origin: Vector3, viewer: Vector3?)
	if #rings == 0 or FxKit.isFar(origin) then
		return
	end
	local ground = FxKit.ground(origin)
	HitFx.hit(
		origin + HEAD_HEIGHT,
		{ text = ROAR_TEXT, color = ROAR_COLOR, size = ROAR_SIZE, sound = "Roar" }
	)
	puff(ground, ROAR_DUST)
	for wave = 0, ROAR_WAVES - 1 do
		task.delay(wave * ROAR_WAVE_GAP, function()
			groundRing(
				ground,
				ROAR_COLOR:Lerp(WHITE, wave * 0.2),
				1.5,
				Config.ROAR_RADIUS,
				ROAR_WAVE_WIDTH,
				0,
				ROAR_WAVE_TIME
			)
		end)
	end
	if viewer and (viewer - origin).Magnitude <= Config.ROAR_RADIUS then
		CameraRig.shake(Config.HIT_SHAKE_STRENGTH, Config.HIT_SHAKE_TIME * 1.5)
	end
end

return SkillFx
