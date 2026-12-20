--!strict
-- Dibujos y sonidos de los efectos del agarre (solo en este cliente). Quién y cuándo lo
-- decide GrabFxController. Todo lo que crea queda en un Trove: al reaparecer, salir o
-- cambiar de estado se borra solo.
-- Módulo de apoyo: el arranque no lo carga como controlador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local CameraRig = require(script.Parent.CameraRig)
local Sounds = require(Shared:WaitForChild("Sounds"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

type TroveObject = typeof(Trove.new())

-- Lo que necesitamos de un personaje para dibujarle efectos.
-- `attachment` y `emitter` se crean la primera vez que hacen falta (en `burst`).
-- `sounds` guarda un Sound por tipo, creado la primera vez que suena y reutilizado.
export type Rig = {
	character: Model,
	root: BasePart,
	head: BasePart,
	trove: TroveObject,
	attachment: Attachment?,
	emitter: ParticleEmitter?,
	sounds: { [string]: Sound },
}

local GrabEffects = {}

-- Colores públicos: los usa GrabFxController para elegir el color de cada efecto.
GrabEffects.COLORS = table.freeze({
	grabSpark = Color3.fromRGB(255, 230, 120),
	convert = Color3.fromRGB(90, 230, 110),
	freed = Color3.fromRGB(90, 170, 255),
	star = Color3.fromRGB(255, 220, 60),
	bonk = Color3.fromRGB(255, 110, 190),
})

-- Textos flotantes ("¡ZOMBIE!", "¡LIBRE!"): tamaño en studs y cuánto suben.
local FLOAT_GUI_SIZE = UDim2.fromScale(6, 1.5)
local FLOAT_START_OFFSET = Vector3.new(0, 3.5, 0)
local FLOAT_END_OFFSET = Vector3.new(0, 5.5, 0)
local FLOAT_TWEEN_INFO =
	TweenInfo.new(Config.FX_TEXT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Estrellas de mareo sobre la cabeza: dan una vuelta por segundo, sin parar.
local STARS_GUI_SIZE = UDim2.fromScale(4, 2)
local STARS_STUDS_OFFSET = Vector3.new(0, 3, 0)
local STARS_TEXT = "★ ★ ★"
local DIZZY_TEXT = "¡Mareado!"
local DIZZY_COLOR = Color3.new(1, 1, 1)
local SPIN_TWEEN_INFO = TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)

-- Partículas de la ráfaga (chispas / "puf").
local PARTICLE_LIFETIME = NumberRange.new(0.4, 0.8) -- segundos
local PARTICLE_SPEED = NumberRange.new(6, 10) -- studs por segundo
local PARTICLE_SPREAD = Vector2.new(180, 180) -- grados: salen en todas direcciones
local PARTICLE_SIZE = NumberSequence.new(0.6, 0) -- empieza en 0.6 studs y se encoge a 0
local PARTICLE_LIGHT = 0.5

local MIN_TEXT_SIZE = 12

-- Sonidos: un poco más agudos o graves cada vez, para que no cansen.
local SOUND_SPEED_MIN = 0.95
local SOUND_SPEED_MAX = 1.05
local SOUND_GROUP_NAME = "GrabFx"

-- Destello de pantalla completa (por ejemplo, verde al convertirte en zombie).
local FLASH_START_TRANSPARENCY = 0.6
local FLASH_TWEEN_INFO = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local rng = Random.new()

-- Destello: el ScreenGui se crea una sola vez y se reutiliza.
local flashGui: ScreenGui? = nil
local flashFrame: Frame? = nil
local flashTween: Tween? = nil

-- Crea un BillboardGui sobre la cabeza del rig (sin padre todavía).
local function newBillboard(rig: Rig, name: string, size: UDim2, offset: Vector3): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Adornee = rig.head
	gui.Size = size
	gui.StudsOffset = offset
	gui.MaxDistance = Config.GRAB_BAR_MAX_DISTANCE
	gui.LightInfluence = 0
	return gui
end

-- Crea un TextLabel grande con borde, que se adapta al tamaño de su caja.
local function newLabel(
	name: string,
	text: string,
	color: Color3,
	size: UDim2,
	position: UDim2
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.BuilderSansBold
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = text

	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = MIN_TEXT_SIZE
	sizeConstraint.Parent = label
	return label
end

-- Prepara el rig de un personaje. Devuelve nil si aún no tiene HumanoidRootPart.
-- No crea instancias: cada efecto crea lo suyo cuando hace falta.
function GrabEffects.newRig(character: Model, trove: TroveObject): Rig?
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local head = character:FindFirstChild("Head")
	local headPart: BasePart = if head and head:IsA("BasePart") then head else root
	return {
		character = character,
		root = root,
		head = headPart,
		trove = trove,
		attachment = nil,
		emitter = nil,
		sounds = {},
	}
end

-- Devuelve el Attachment "GrabFx" de la raíz; lo crea (una vez por personaje) si falta.
-- De él cuelgan el emisor de partículas y los sonidos.
local function getAttachment(rig: Rig): Attachment
	local existing = rig.attachment
	if existing then
		return existing
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "GrabFx"
	rig.trove:Add(attachment)
	attachment.Parent = rig.root
	rig.attachment = attachment
	return attachment
end

-- Crea (una sola vez por personaje) el emisor apagado en el Attachment.
local function createEmitter(rig: Rig): ParticleEmitter
	local attachment = getAttachment(rig)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "GrabFxBurst"
	emitter.Enabled = false -- apagado: solo suelta partículas con :Emit
	emitter.Lifetime = PARTICLE_LIFETIME
	emitter.Speed = PARTICLE_SPEED
	emitter.SpreadAngle = PARTICLE_SPREAD
	emitter.Size = PARTICLE_SIZE
	emitter.LightEmission = PARTICLE_LIGHT
	rig.trove:Add(emitter)
	emitter.Parent = attachment

	rig.emitter = emitter
	return emitter
end

-- Ráfaga de partículas del color pedido. El emisor está siempre apagado y se
-- reutiliza: entre efectos no gasta nada.
function GrabEffects.burst(rig: Rig, color: Color3)
	local emitter = rig.emitter or createEmitter(rig)
	emitter.Color = ColorSequence.new(color)
	emitter:Emit(Config.FX_BURST_PARTICLES)
end

-- Texto que sube desde la cabeza y se desvanece en FX_TEXT_TIME segundos.
function GrabEffects.floatText(rig: Rig, text: string, color: Color3)
	local gui = newBillboard(rig, "GrabFxText", FLOAT_GUI_SIZE, FLOAT_START_OFFSET)
	local label = newLabel("Text", text, color, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	label.Parent = gui
	rig.trove:Add(gui)
	gui.Parent = rig.head

	TweenService:Create(gui, FLOAT_TWEEN_INFO, { StudsOffset = FLOAT_END_OFFSET }):Play()
	TweenService
		:Create(label, FLOAT_TWEEN_INFO, { TextTransparency = 1, TextStrokeTransparency = 1 })
		:Play()

	-- Al terminar se borra. Si el personaje ya se limpió, Remove no encuentra nada.
	task.delay(Config.FX_TEXT_TIME, function()
		rig.trove:Remove(gui)
	end)
end

-- Estrellas girando y "¡Mareado!" sobre la cabeza. Devuelve la función que lo borra.
function GrabEffects.stars(rig: Rig): () -> ()
	local gui = newBillboard(rig, "GrabFxStars", STARS_GUI_SIZE, STARS_STUDS_OFFSET)

	local starsLabel = newLabel(
		"Stars",
		STARS_TEXT,
		GrabEffects.COLORS.star,
		UDim2.fromScale(1, 0.5),
		UDim2.fromScale(0, 0)
	)
	starsLabel.Parent = gui

	local dizzyLabel =
		newLabel("Dizzy", DIZZY_TEXT, DIZZY_COLOR, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0.5))
	dizzyLabel.Parent = gui

	gui.Parent = rig.head

	-- Un solo tween que se repite para siempre (RepeatCount = -1): nada por cuadro.
	local spin = TweenService:Create(starsLabel, SPIN_TWEEN_INFO, { Rotation = 360 })
	spin:Play()

	return function()
		spin:Cancel()
		gui:Destroy()
	end
end

-- Burbuja de inmunidad alrededor del personaje. Devuelve la función que la borra.
function GrabEffects.bubble(rig: Rig): () -> ()
	-- Solo dibujo: creado en el cliente, no se replica y no protege de nada.
	local bubble = Instance.new("ForceField")
	bubble.Name = "ImmuneBubble"
	bubble.Visible = true
	bubble.Parent = rig.character

	return function()
		bubble:Destroy()
	end
end

-- SoundGroup común de los efectos (en el futuro: botón de "silenciar efectos").
-- Lo crea este cliente una sola vez; no se replica.
local function getSoundGroup(): SoundGroup
	local existing = SoundService:FindFirstChild(SOUND_GROUP_NAME)
	if existing and existing:IsA("SoundGroup") then
		return existing
	end
	local group = Instance.new("SoundGroup")
	group.Name = SOUND_GROUP_NAME
	group.Volume = 1 -- volumen completo (por defecto un SoundGroup trae 0.5)
	group.Parent = SoundService
	return group
end

-- Sonido 3D desde el personaje (se oye más bajo cuanto más lejos).
-- Con `id` vacío no hace nada. Reutiliza un Sound por tipo: si vuelve a sonar,
-- empieza desde el principio en vez de apilarse.
function GrabEffects.playSound(rig: Rig, name: Sounds.SoundName)
	local info = Sounds[name]
	if info.id == "" then
		return
	end

	local sound = rig.sounds[name]
	if not sound then
		local newSound = Instance.new("Sound")
		newSound.Name = `GrabFx{name}`
		newSound.SoundId = info.id
		newSound.Volume = info.volume
		newSound.RollOffMode = Enum.RollOffMode.InverseTapered
		newSound.RollOffMaxDistance = Config.FX_SOUND_MAX_DISTANCE
		newSound.SoundGroup = getSoundGroup()
		rig.trove:Add(newSound)
		newSound.Parent = getAttachment(rig)
		rig.sounds[name] = newSound
		sound = newSound
	end

	sound.PlaybackSpeed = rng:NextNumber(SOUND_SPEED_MIN, SOUND_SPEED_MAX)
	sound.TimePosition = 0
	sound:Play()
end

-- Sonido 2D (sin distancia) para avisos de la interfaz. Un Sound por nombre en SoundService.
-- Con `id` vacío no hace nada.
function GrabEffects.playUiSound(name: Sounds.SoundName)
	local info = Sounds[name]
	if info.id == "" then
		return
	end
	local soundName = `GrabFxUi{name}`
	local existing = SoundService:FindFirstChild(soundName)
	local sound: Sound
	if existing and existing:IsA("Sound") then
		sound = existing
	else
		sound = Instance.new("Sound")
		sound.Name = soundName
		sound.SoundId = info.id
		sound.Volume = info.volume
		sound.SoundGroup = getSoundGroup()
		sound.Parent = SoundService
	end
	sound.PlaybackSpeed = rng:NextNumber(SOUND_SPEED_MIN, SOUND_SPEED_MAX)
	sound.TimePosition = 0
	sound:Play()
end

-- Texto que sube desde un punto del mundo y se desvanece en FX_TEXT_TIME segundos.
function GrabEffects.floatTextAt(position: Vector3, text: string, color: Color3)
	local attachment = Instance.new("Attachment")
	attachment.Name = "GrabFxTextAnchor"
	attachment.Parent = workspace.Terrain
	attachment.WorldPosition = position

	local gui = Instance.new("BillboardGui")
	gui.Name = "GrabFxText"
	gui.Adornee = attachment
	gui.Size = FLOAT_GUI_SIZE
	gui.StudsOffset = Vector3.zero
	gui.MaxDistance = Config.GRAB_BAR_MAX_DISTANCE
	gui.LightInfluence = 0
	local label = newLabel("Text", text, color, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	label.Parent = gui
	gui.Parent = attachment

	local rise = FLOAT_END_OFFSET - FLOAT_START_OFFSET
	TweenService:Create(gui, FLOAT_TWEEN_INFO, { StudsOffset = rise }):Play()
	TweenService
		:Create(label, FLOAT_TWEEN_INFO, { TextTransparency = 1, TextStrokeTransparency = 1 })
		:Play()

	task.delay(Config.FX_TEXT_TIME, function()
		attachment:Destroy()
	end)
end

-- Pequeño temblor de la cámara del jugador local. CameraRig es quien escribe
-- Humanoid.CameraOffset; aquí solo se pide con los valores de Config.
function GrabEffects.shakeCamera()
	CameraRig.shake(Config.CAMERA_SHAKE_STRENGTH, Config.CAMERA_SHAKE_TIME)
end

-- Crea (una sola vez) el ScreenGui del destello. Devuelve nil si no hay PlayerGui.
-- Está apagado (Enabled = false) salvo mientras dura un destello.
local function getFlashFrame(): Frame?
	local existing = flashFrame
	local existingGui = flashGui
	if existing and existingGui and existingGui.Parent then
		return existing
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "GrabFxHud"
	gui.IgnoreGuiInset = true -- cubre también la barra superior de Roblox
	gui.ResetOnSpawn = false
	gui.Enabled = false -- apagado: solo se enciende durante el destello

	local frame = Instance.new("Frame")
	frame.Name = "Flash"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = 1 -- invisible mientras no hay destello
	frame.Parent = gui

	gui.Parent = playerGui
	flashGui = gui
	flashFrame = frame
	return frame
end

-- Destello de color en toda la pantalla que se desvanece en 0.3 s.
function GrabEffects.screenFlash(color: Color3)
	local frame = getFlashFrame()
	local gui = flashGui
	if not frame or not gui then
		return
	end
	local previous = flashTween
	if previous then
		previous:Cancel()
	end
	gui.Enabled = true
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = FLASH_START_TRANSPARENCY
	local tween = TweenService:Create(frame, FLASH_TWEEN_INFO, { BackgroundTransparency = 1 })
	flashTween = tween
	-- Al terminar se apaga el ScreenGui. Si otro destello lo canceló, ese lo apagará.
	tween.Completed:Once(function(playbackState: Enum.PlaybackState)
		if playbackState == Enum.PlaybackState.Completed and flashTween == tween then
			gui.Enabled = false
			flashTween = nil
		end
	end)
	tween:Play()
end

return GrabEffects
