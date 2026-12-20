--!strict
-- Animaciones del cuerpo hechas a mano, cuadro por cuadro (no forma parte del juego).
-- Cada animación es una lista de poses: en el segundo `t`, cada articulación tiene un giro.
-- `build(nombre)` arma la KeyframeSequence que se sube a Roblox; el id que devuelve Roblox
-- se pega en src/shared/Animations.luau. Cómo verlas y subirlas: scripts/arte/README.md.
--
-- Solo se mueven las piezas que aparecen en la lista: si no están las piernas, las piernas
-- siguen caminando con la animación normal de Roblox.

type Frame = { t: number, pose: { [string]: CFrame } }
type Clip = { loop: boolean, priority: Enum.AnimationPriority, frames: { Frame } }

-- De qué pieza cuelga cada pieza de un personaje R15.
local PARENT: { [string]: string } = {
	LowerTorso = "HumanoidRootPart",
	UpperTorso = "LowerTorso",
	Head = "UpperTorso",
	RightUpperArm = "UpperTorso",
	RightLowerArm = "RightUpperArm",
	RightHand = "RightLowerArm",
	LeftUpperArm = "UpperTorso",
	LeftLowerArm = "LeftUpperArm",
	LeftHand = "LeftLowerArm",
	RightUpperLeg = "LowerTorso",
	RightLowerLeg = "RightUpperLeg",
	RightFoot = "RightLowerLeg",
	LeftUpperLeg = "LowerTorso",
	LeftLowerLeg = "LeftUpperLeg",
	LeftFoot = "LeftLowerLeg",
}

local function deg(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- Brazo desde el hombro: `pitch` 0 = cuelga, 90 = al frente, 180 = arriba.
-- `yaw` positivo = hacia la izquierda, negativo = hacia la derecha. `twist` gira el antebrazo.
local function arm(pitch: number, yaw: number, twist: number?): CFrame
	return deg(0, yaw) * deg(pitch) * deg(0, twist or 0)
end

-- Cadera: sube o baja el cuerpo `y` studs e inclina (`lean` positivo = hacia adelante).
local function root(y: number, lean: number?, yaw: number?): CFrame
	return CFrame.new(0, y, 0) * deg(0, yaw or 0) * deg(-(lean or 0))
end

local Action = Enum.AnimationPriority.Action
local Action2 = Enum.AnimationPriority.Action2

local AIM: { [string]: CFrame } = {
	RightUpperArm = arm(86, 10),
	RightLowerArm = deg(4),
	RightHand = deg(0),
	LeftUpperArm = arm(68, -34),
	LeftLowerArm = deg(34),
	LeftHand = deg(0),
}

-- Agarre: los dos brazos al frente, el cuerpo echado hacia la víctima y un pie adelante.
local function grabPose(shake: number): { [string]: CFrame }
	return {
		LowerTorso = root(-0.22, 8, shake * 3),
		UpperTorso = deg(-12, shake * 5, shake * 2),
		Head = deg(8 + shake * 3, -shake * 6, 0),
		RightUpperArm = arm(84 + shake * 5, 8),
		RightLowerArm = deg(18 - shake * 6),
		RightHand = deg(-12),
		LeftUpperArm = arm(84 - shake * 5, -8),
		LeftLowerArm = deg(18 + shake * 6),
		LeftHand = deg(-12),
		LeftUpperLeg = deg(42),
		LeftLowerLeg = deg(-38),
		LeftFoot = deg(4),
		RightUpperLeg = deg(-18),
		RightLowerLeg = deg(-22),
		RightFoot = deg(32),
	}
end

-- Forcejeo del humano atrapado: se echa hacia atrás y empuja con un brazo y luego con el otro.
-- `side` 1 = empuja el derecho, -1 = empuja el izquierdo, 0 = a la mitad.
local function strugglePose(side: number): { [string]: CFrame }
	return {
		LowerTorso = root(-0.12, -12, side * 10),
		UpperTorso = deg(4, side * 20, side * 7),
		Head = deg(6, -side * 26, -side * 10),
		RightUpperArm = arm(74 + side * 12, 10),
		RightLowerArm = deg(44 - side * 38),
		RightHand = deg(24),
		LeftUpperArm = arm(74 - side * 12, -10),
		LeftLowerArm = deg(44 + side * 38),
		LeftHand = deg(24),
		RightUpperLeg = deg(16 - side * 22),
		RightLowerLeg = deg(-24 + side * 14),
		RightFoot = deg(-4 + side * 8),
		LeftUpperLeg = deg(16 + side * 22),
		LeftLowerLeg = deg(-24 - side * 14),
		LeftFoot = deg(-4 - side * 8),
	}
end

-- Rugido: pecho afuera, brazos abiertos con garras y cabeza arriba; `shake` lo hace temblar.
local function roarPose(shake: number): { [string]: CFrame }
	return {
		UpperTorso = deg(20 + shake * 2, shake * 3, 0),
		Head = deg(26, shake * 4, 0),
		RightUpperArm = arm(62 + shake * 3, -72),
		RightLowerArm = deg(52 + shake * 4),
		RightHand = deg(-20),
		LeftUpperArm = arm(62 - shake * 3, 72),
		LeftLowerArm = deg(52 - shake * 4),
		LeftHand = deg(-20),
	}
end

local CLIPS: { [string]: Clip } = {
	-- Pose de apuntar con la pistola de agua: se mantiene con una respiración suave.
	WaterAim = {
		loop = true,
		priority = Action,
		frames = {
			{ t = 0, pose = AIM },
			{
				t = 0.8,
				pose = {
					RightUpperArm = arm(84, 10),
					RightLowerArm = deg(6),
					RightHand = deg(0),
					LeftUpperArm = arm(66, -34),
					LeftLowerArm = deg(36),
					LeftHand = deg(0),
				},
			},
			{ t = 1.6, pose = AIM },
		},
	},

	-- Disparo: patada hacia atrás y vuelve a la pose de apuntar.
	WaterShoot = {
		loop = false,
		priority = Action2,
		frames = {
			{
				t = 0,
				pose = {
					UpperTorso = deg(9, -6),
					RightUpperArm = arm(84, 8),
					RightLowerArm = deg(34),
					RightHand = deg(-18),
					LeftUpperArm = arm(80, -30),
					LeftLowerArm = deg(48),
					LeftHand = deg(0),
				},
			},
			{
				t = 0.1,
				pose = {
					UpperTorso = deg(5, -3),
					RightUpperArm = arm(85, 9),
					RightLowerArm = deg(16),
					RightHand = deg(-9),
					LeftUpperArm = arm(74, -32),
					LeftLowerArm = deg(40),
					LeftHand = deg(0),
				},
			},
			{
				t = 0.28,
				pose = {
					UpperTorso = deg(0),
					RightUpperArm = AIM.RightUpperArm,
					RightLowerArm = AIM.RightLowerArm,
					RightHand = AIM.RightHand,
					LeftUpperArm = AIM.LeftUpperArm,
					LeftLowerArm = AIM.LeftLowerArm,
					LeftHand = AIM.LeftHand,
				},
			},
		},
	},

	-- Batazo de derecha a izquierda. El golpe del servidor es inmediato: ya empieza cargado.
	BatSwing = {
		loop = false,
		priority = Action2,
		frames = {
			{
				t = 0,
				pose = {
					UpperTorso = deg(4, -48, 0),
					Head = deg(0, 40, 0),
					RightUpperArm = arm(86, -62),
					RightLowerArm = deg(62),
					RightHand = deg(-30),
					LeftUpperArm = arm(58, 18),
					LeftLowerArm = deg(50),
					LeftHand = deg(0),
				},
			},
			{
				t = 0.09,
				pose = {
					UpperTorso = deg(-8, 6, 0),
					Head = deg(4, -4, 0),
					RightUpperArm = arm(84, -8),
					RightLowerArm = deg(6),
					RightHand = deg(-84),
					LeftUpperArm = arm(34, 50),
					LeftLowerArm = deg(40),
					LeftHand = deg(0),
				},
			},
			{
				t = 0.18,
				pose = {
					UpperTorso = deg(-10, 56, 0),
					Head = deg(4, -44, 0),
					RightUpperArm = arm(88, 52),
					RightLowerArm = deg(14),
					RightHand = deg(-76),
					LeftUpperArm = arm(-28, 40),
					LeftLowerArm = deg(46),
					LeftHand = deg(0),
				},
			},
			{
				t = 0.34,
				pose = {
					UpperTorso = deg(-8, 62, 0),
					Head = deg(4, -48, 0),
					RightUpperArm = arm(92, 62),
					RightLowerArm = deg(34),
					RightHand = deg(-60),
					LeftUpperArm = arm(-32, 40),
					LeftLowerArm = deg(50),
					LeftHand = deg(0),
				},
			},
			{
				t = 0.6,
				pose = {
					UpperTorso = deg(0),
					Head = deg(0),
					RightUpperArm = arm(14, 0),
					RightLowerArm = deg(16),
					RightHand = deg(0),
					LeftUpperArm = arm(4, 0),
					LeftLowerArm = deg(12),
					LeftHand = deg(0),
				},
			},
		},
	},

	-- Agarre: se repite (el zombie sacude a su víctima) hasta que el agarre termina.
	ZombieGrab = {
		loop = true,
		priority = Action,
		frames = {
			{ t = 0, pose = grabPose(0) },
			{ t = 0.14, pose = grabPose(1) },
			{ t = 0.28, pose = grabPose(0) },
			{ t = 0.42, pose = grabPose(-1) },
			{ t = 0.56, pose = grabPose(0) },
		},
	},

	-- Forcejeo: se repite mientras el humano está atrapado.
	HumanStruggle = {
		loop = true,
		priority = Action2,
		frames = {
			{ t = 0, pose = strugglePose(0) },
			{ t = 0.1, pose = strugglePose(1) },
			{ t = 0.2, pose = strugglePose(0.8) },
			{ t = 0.3, pose = strugglePose(0) },
			{ t = 0.4, pose = strugglePose(-1) },
			{ t = 0.5, pose = strugglePose(-0.8) },
			{ t = 0.6, pose = strugglePose(0) },
		},
	},

	-- Salto: el empuje dura 0.5 s y va pegado al piso; el cuerpo dibuja el arco.
	ZombieLeap = {
		loop = false,
		priority = Action2,
		frames = {
			{
				t = 0,
				pose = {
					LowerTorso = root(-0.75, 22),
					UpperTorso = deg(-22),
					Head = deg(30),
					RightUpperArm = arm(-48, -10),
					RightLowerArm = deg(24),
					RightHand = deg(0),
					LeftUpperArm = arm(-48, 10),
					LeftLowerArm = deg(24),
					LeftHand = deg(0),
					RightUpperLeg = deg(72),
					RightLowerLeg = deg(-88),
					RightFoot = deg(8),
					LeftUpperLeg = deg(60),
					LeftLowerLeg = deg(-92),
					LeftFoot = deg(8),
				},
			},
			{
				t = 0.1,
				pose = {
					LowerTorso = root(0.7, 46),
					UpperTorso = deg(-4),
					Head = deg(38),
					RightUpperArm = arm(128, -8),
					RightLowerArm = deg(16),
					RightHand = deg(-14),
					LeftUpperArm = arm(128, 8),
					LeftLowerArm = deg(16),
					LeftHand = deg(-14),
					RightUpperLeg = deg(-26),
					RightLowerLeg = deg(-16),
					RightFoot = deg(-28),
					LeftUpperLeg = deg(10),
					LeftLowerLeg = deg(-48),
					LeftFoot = deg(-28),
				},
			},
			{
				t = 0.26,
				pose = {
					LowerTorso = root(1.5, 58),
					UpperTorso = deg(6),
					Head = deg(40),
					RightUpperArm = arm(148, -10),
					RightLowerArm = deg(8),
					RightHand = deg(-20),
					LeftUpperArm = arm(148, 10),
					LeftLowerArm = deg(8),
					LeftHand = deg(-20),
					RightUpperLeg = deg(-22),
					RightLowerLeg = deg(-34),
					RightFoot = deg(-30),
					LeftUpperLeg = deg(-8),
					LeftLowerLeg = deg(-58),
					LeftFoot = deg(-30),
				},
			},
			{
				t = 0.42,
				pose = {
					LowerTorso = root(0.35, 26),
					UpperTorso = deg(-10),
					Head = deg(24),
					RightUpperArm = arm(96, -6),
					RightLowerArm = deg(12),
					RightHand = deg(-10),
					LeftUpperArm = arm(96, 6),
					LeftLowerArm = deg(12),
					LeftHand = deg(-10),
					RightUpperLeg = deg(64),
					RightLowerLeg = deg(-44),
					RightFoot = deg(6),
					LeftUpperLeg = deg(52),
					LeftLowerLeg = deg(-50),
					LeftFoot = deg(6),
				},
			},
			{
				t = 0.52,
				pose = {
					LowerTorso = root(-0.85, 26),
					UpperTorso = deg(-20),
					Head = deg(34),
					RightUpperArm = arm(48, -18),
					RightLowerArm = deg(22),
					RightHand = deg(0),
					LeftUpperArm = arm(48, 18),
					LeftLowerArm = deg(22),
					LeftHand = deg(0),
					RightUpperLeg = deg(86),
					RightLowerLeg = deg(-96),
					RightFoot = deg(-10),
					LeftUpperLeg = deg(62),
					LeftLowerLeg = deg(-98),
					LeftFoot = deg(14),
				},
			},
			{
				t = 0.78,
				pose = {
					LowerTorso = root(0),
					UpperTorso = deg(0),
					Head = deg(0),
					RightUpperArm = arm(6, 0),
					RightLowerArm = deg(10),
					RightHand = deg(0),
					LeftUpperArm = arm(6, 0),
					LeftLowerArm = deg(10),
					LeftHand = deg(0),
					RightUpperLeg = deg(0),
					RightLowerLeg = deg(0),
					RightFoot = deg(0),
					LeftUpperLeg = deg(0),
					LeftLowerLeg = deg(0),
					LeftFoot = deg(0),
				},
			},
		},
	},

	-- Rugido: 0.5 s tomando aire encogido (el aviso) y luego se abre de golpe.
	ZombieRoar = {
		loop = false,
		priority = Action2,
		frames = {
			{
				t = 0,
				pose = {
					UpperTorso = deg(-4),
					Head = deg(0),
					RightUpperArm = arm(20, 0),
					RightLowerArm = deg(20),
					RightHand = deg(0),
					LeftUpperArm = arm(20, 0),
					LeftLowerArm = deg(20),
					LeftHand = deg(0),
				},
			},
			{
				t = 0.42,
				pose = {
					UpperTorso = deg(-36),
					Head = deg(-14),
					RightUpperArm = arm(58, 34),
					RightLowerArm = deg(104),
					RightHand = deg(10),
					LeftUpperArm = arm(58, -34),
					LeftLowerArm = deg(104),
					LeftHand = deg(10),
				},
			},
			{
				t = 0.5,
				pose = {
					UpperTorso = deg(-38),
					Head = deg(-16),
					RightUpperArm = arm(58, 36),
					RightLowerArm = deg(108),
					RightHand = deg(10),
					LeftUpperArm = arm(58, -36),
					LeftLowerArm = deg(108),
					LeftHand = deg(10),
				},
			},
			{ t = 0.6, pose = roarPose(0) },
			{ t = 0.68, pose = roarPose(1) },
			{ t = 0.76, pose = roarPose(-1) },
			{ t = 0.84, pose = roarPose(1) },
			{ t = 0.92, pose = roarPose(-1) },
			{ t = 1.0, pose = roarPose(1) },
			{ t = 1.08, pose = roarPose(0) },
			{
				t = 1.36,
				pose = {
					UpperTorso = deg(0),
					Head = deg(0),
					RightUpperArm = arm(6, 0),
					RightLowerArm = deg(10),
					RightHand = deg(0),
					LeftUpperArm = arm(6, 0),
					LeftLowerArm = deg(10),
					LeftHand = deg(0),
				},
			},
		},
	},
}

local AnimacionesCuerpo = {}

AnimacionesCuerpo.NAMES = {
	"WaterAim",
	"WaterShoot",
	"BatSwing",
	"ZombieGrab",
	"ZombieLeap",
	"ZombieRoar",
	"HumanStruggle",
}

-- Arma la KeyframeSequence. Las piezas intermedias que no se animan van con peso 0.
function AnimacionesCuerpo.build(name: string): KeyframeSequence
	local clip = CLIPS[name]
	assert(clip, `No existe la animación {name}`)
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = name
	sequence.Loop = clip.loop
	sequence.Priority = clip.priority

	for _, frame in clip.frames do
		local keyframe = Instance.new("Keyframe")
		keyframe.Time = frame.t
		local poses: { [string]: Pose } = {}
		local function poseOf(part: string): Pose
			local existing = poses[part]
			if existing then
				return existing
			end
			local pose = Instance.new("Pose")
			pose.Name = part
			local cframe = frame.pose[part]
			pose.Weight = if cframe then 1 else 0
			pose.CFrame = cframe or CFrame.identity
			pose.EasingStyle = Enum.PoseEasingStyle.Linear
			poses[part] = pose
			local parentName = PARENT[part]
			if parentName then
				poseOf(parentName):AddSubPose(pose)
			else
				keyframe:AddPose(pose)
			end
			return pose
		end
		for part in frame.pose do
			poseOf(part)
		end
		sequence:AddKeyframe(keyframe)
	end
	return sequence
end

return AnimacionesCuerpo
