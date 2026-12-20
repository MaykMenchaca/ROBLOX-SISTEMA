--!strict
-- ToolModels: arma los modelos de juguete que se ven en la mano (pistola de agua y bate inflable).
-- Solo Parts (nada del Toolbox), sin colisión ni masa. No usa ningún servicio: lo usa HeldItemService.

export type ToolKind = "Water" | "Pusher"

type PartSpec = {
	name: string,
	size: Vector3,
	color: Color3,
	shape: Enum.PartType,
	offset: CFrame, -- respecto al Handle
	neon: boolean?, -- brilla en la oscuridad
}

local MODEL_NAME = "HeldItem"
local HANDLE_NAME = "Handle"
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- pone de pie un cilindro

-- La primera pieza de cada lista es el Handle (el resto se une a ella).
local SPECS: { [ToolKind]: { PartSpec } } = {
	Water = {
		{
			name = HANDLE_NAME, -- cuerpo azul
			size = Vector3.new(0.4, 0.5, 1.4),
			color = Color3.fromRGB(40, 130, 255),
			shape = Enum.PartType.Block,
			offset = CFrame.new(),
		},
		{
			name = "Tank", -- tanque naranja
			size = Vector3.new(0.7, 0.7, 0.7),
			color = Color3.fromRGB(255, 140, 30),
			shape = Enum.PartType.Ball,
			offset = CFrame.new(0, 0.55, 0.2),
		},
		{
			name = "Nozzle", -- boquilla amarilla
			size = Vector3.new(0.2, 0.2, 0.5),
			color = Color3.fromRGB(255, 220, 40),
			shape = Enum.PartType.Block,
			offset = CFrame.new(0, 0.1, -0.9),
		},
	},
	Pusher = {
		{
			name = HANDLE_NAME, -- mango oscuro
			size = Vector3.new(0.3, 1.4, 0.3),
			color = Color3.fromRGB(35, 37, 48),
			shape = Enum.PartType.Block,
			offset = CFrame.new(),
		},
		{
			name = "Head", -- cuerpo rosa inflado (el cilindro va acostado sobre su eje X)
			size = Vector3.new(1.7, 0.85, 0.85),
			color = Color3.fromRGB(255, 70, 170),
			shape = Enum.PartType.Cylinder,
			offset = CFrame.new(0, 1.5, 0) * UPRIGHT,
		},
		{
			name = "Cap", -- punta redonda
			size = Vector3.new(0.85, 0.85, 0.85),
			color = Color3.fromRGB(255, 70, 170),
			shape = Enum.PartType.Ball,
			offset = CFrame.new(0, 2.35, 0),
		},
		{
			name = "BandLow", -- aros de luz
			size = Vector3.new(0.14, 0.93, 0.93),
			color = Color3.fromRGB(255, 190, 230),
			shape = Enum.PartType.Cylinder,
			offset = CFrame.new(0, 0.95, 0) * UPRIGHT,
			neon = true,
		},
		{
			name = "BandHigh",
			size = Vector3.new(0.14, 0.93, 0.93),
			color = Color3.fromRGB(255, 190, 230),
			shape = Enum.PartType.Cylinder,
			offset = CFrame.new(0, 2.05, 0) * UPRIGHT,
			neon = true,
		},
	},
}

local ToolModels = {}

-- Posición inicial respecto a la mano (se afina jugando).
ToolModels.GRIPS = {
	Water = CFrame.new(0, -0.3, -0.5) * CFrame.Angles(math.rad(-90), 0, 0),
	Pusher = CFrame.new(0, -0.2, 0) * CFrame.Angles(math.rad(-60), 0, 0),
} :: { [ToolKind]: CFrame }

-- Con el brazo R6 (`Right Arm`) la mano está más abajo.
ToolModels.R6_ARM_OFFSET = CFrame.new(0, -0.8, 0)

function ToolModels.build(kind: ToolKind): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = MODEL_NAME

	local handle: BasePart? = nil
	for _, spec in SPECS[kind] do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Size = spec.size
		part.Color = spec.color
		part.Shape = spec.shape
		part.Material = if spec.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		if handle == nil then
			handle = part
			part.CFrame = CFrame.new()
		else
			part.CFrame = handle.CFrame * spec.offset
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
		part.Parent = model
	end

	assert(handle, `ToolModels: {kind} no tiene Handle`)
	local root: BasePart = handle
	model.PrimaryPart = root
	return model, root
end

return ToolModels
