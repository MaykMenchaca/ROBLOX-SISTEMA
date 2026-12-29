--!strict
-- LampModel: linterna de casa (de plástico amarillo, con cabeza ancha y cordón) que se ve en la
-- mano izquierda del humano. Módulo de apoyo de FlashlightController: solo existe en esta pantalla.
-- Solo Parts, sin colisión ni masa.

type Spec = {
	name: string,
	length: number, -- a lo largo de la linterna (studs)
	width: number,
	at: number, -- centro, desde el centro del mango hacia la luz (studs)
	color: Color3,
	material: Enum.Material?,
}

export type Lamp = {
	model: Model,
	lens: BasePart,
	front: Attachment, -- de aquí sale la luz que se ve
}

local YELLOW = Color3.fromRGB(255, 196, 40)
local DARK = Color3.fromRGB(38, 40, 52)
local LENS_ON = Color3.fromRGB(255, 244, 205)
local LENS_OFF = Color3.fromRGB(120, 126, 140)

local SPECS: { Spec } = {
	{ name = "Handle", length = 1.05, width = 0.42, at = 0, color = YELLOW },
	{ name = "Cap", length = 0.16, width = 0.48, at = -0.56, color = DARK },
	{ name = "Grip1", length = 0.09, width = 0.46, at = -0.3, color = DARK },
	{ name = "Grip2", length = 0.09, width = 0.46, at = -0.1, color = DARK },
	{ name = "Neck", length = 0.18, width = 0.58, at = 0.58, color = DARK },
	{ name = "Head", length = 0.34, width = 0.8, at = 0.82, color = YELLOW },
	{ name = "Rim", length = 0.12, width = 0.88, at = 1.02, color = DARK },
}
local LENS_AT = 1.07
local LENS_WIDTH = 0.7

-- El cilindro de Roblox va acostado sobre su eje X; la linterna apunta hacia -Z.
local ALONG = CFrame.Angles(0, math.rad(90), 0)
-- En la mano: apunta al frente con el brazo abajo.
local GRIP = CFrame.new(0, -0.15, -0.15)
local R6_GRIP = CFrame.new(0, -0.95, -0.15) -- con `Left Arm` la mano está más abajo

-- Con la pistola de agua los brazos van levantados (pose WaterAim). Estos ejes son los de la mano
-- en esa pose, vistos desde el cuerpo: con ellos la linterna también apunta al frente.
local RAISED_GRIP = CFrame.fromMatrix(
	Vector3.zero,
	Vector3.new(0.859, -0.002, 0.509),
	Vector3.new(-0.5, -0.19, 0.844),
	Vector3.new(0.095, -0.981, -0.165)
):Inverse() * CFrame.new(-0.3, -0.05, 0)

local LampModel = {}

local function addPart(model: Model, name: string, shape: Enum.PartType, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Material = Enum.Material.SmoothPlastic
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = model
	return part
end

local function weldTo(part0: BasePart, part1: BasePart, offset: CFrame)
	local weld = Instance.new("Weld")
	weld.Part0 = part0
	weld.Part1 = part1
	weld.C0 = offset
	weld.Parent = part1
	part1.CFrame = part0.CFrame * offset
end

-- La mano izquierda del personaje (o el brazo, en R6).
function LampModel.findHand(character: Model): BasePart?
	local hand = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
	return if hand and hand:IsA("BasePart") then hand else nil
end

function LampModel.setOn(lamp: Lamp, on: boolean)
	lamp.lens.Material = if on then Enum.Material.Neon else Enum.Material.Glass
	lamp.lens.Color = if on then LENS_ON else LENS_OFF
end

-- Arma la linterna en esa mano (`raised` = brazos levantados con la pistola de agua). Quien la
-- pide la destruye (`lamp.model`).
function LampModel.attach(hand: BasePart, on: boolean, raised: boolean): Lamp
	local model = Instance.new("Model")
	model.Name = "Lamp"
	local grip = GRIP
	if hand.Name ~= "LeftHand" then
		grip = R6_GRIP -- las poses son de R15: en R6 el brazo nunca se levanta
	elseif raised then
		grip = RAISED_GRIP
	end
	local function place(part: BasePart, at: number, turn: CFrame)
		weldTo(hand, part, grip * CFrame.new(0, 0, -at) * turn)
	end

	for _, spec in SPECS do
		local size = Vector3.new(spec.length, spec.width, spec.width)
		local part = addPart(model, spec.name, Enum.PartType.Cylinder, size)
		part.Color = spec.color
		place(part, spec.at, ALONG)
	end
	local lens =
		addPart(model, "Lens", Enum.PartType.Cylinder, Vector3.new(0.06, LENS_WIDTH, LENS_WIDTH))
	place(lens, LENS_AT, ALONG)

	local button = addPart(model, "Button", Enum.PartType.Block, Vector3.new(0.14, 0.08, 0.24))
	button.Color = Color3.fromRGB(235, 80, 70)
	weldTo(hand, button, grip * CFrame.new(0, 0.23, -0.24))
	-- Cordón para colgarla de la muñeca.
	local strap = addPart(model, "Strap", Enum.PartType.Block, Vector3.new(0.05, 0.5, 0.09))
	strap.Color = DARK
	weldTo(hand, strap, grip * CFrame.new(0, -0.24, 0.66) * CFrame.Angles(math.rad(12), 0, 0))

	local front = Instance.new("Attachment")
	front.Name = "Front"
	front.Parent = lens

	local lamp: Lamp = { model = model, lens = lens, front = front }
	LampModel.setOn(lamp, on)
	return lamp
end

return LampModel
