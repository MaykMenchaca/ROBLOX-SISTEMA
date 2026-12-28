--!strict
-- TrainingDummies: los muñecos del lobby para practicar las habilidades (módulo de apoyo).
-- Se arman con Parts simples en cada marca del mapa (etiqueta TRAINING_DUMMY_TAG).
-- Al recibir un golpe se doblan hacia atrás y vuelven solos; no chocan con nadie.
-- Solo los mueve el servidor (la pieza del pie está anclada), así todos ven lo mismo.

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

type Dummy = { root: Part, base: CFrame, tween: Tween? }
type PartSpec = {
	name: string,
	size: Vector3,
	offset: CFrame, -- respecto al pie del muñeco
	color: Color3,
	neon: boolean?,
	ball: boolean?,
}

local FOLDER_NAME = "TrainingDummies"
local CHEST_HEIGHT = 3 -- a esta altura del pie apuntan las habilidades (studs)
local FALL_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RETURN_INFO = TweenInfo.new(0.9, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)

local CLOTH = Color3.fromRGB(122, 78, 214)
local SKIN = Color3.fromRGB(140, 224, 82)
local DARK = Color3.fromRGB(35, 38, 74)
local GLOW = Color3.fromRGB(138, 70, 235)
local EYE = Vector3.new(0.3, 0.3, 0.3)
local ARM = Vector3.new(0.7, 0.7, 2)

-- Muñeco con pose de zombie (brazos al frente). El frente es -Z.
local SPECS: { PartSpec } = {
	{
		name = "Post",
		size = Vector3.new(0.5, 1.8, 0.5),
		offset = CFrame.new(0, 0.9, 0),
		color = DARK,
	},
	{
		name = "Torso",
		size = Vector3.new(2, 2.2, 1),
		offset = CFrame.new(0, 2.8, 0),
		color = CLOTH,
	},
	{
		name = "Target",
		size = Vector3.new(1, 1, 0.1),
		offset = CFrame.new(0, 2.9, -0.52),
		color = GLOW,
		neon = true,
	},
	{
		name = "Head",
		size = Vector3.new(1.4, 1.3, 1.3),
		offset = CFrame.new(0, 4.6, 0),
		color = SKIN,
	},
	{
		name = "EyeLeft",
		size = EYE,
		offset = CFrame.new(-0.32, 4.75, -0.6),
		color = GLOW,
		neon = true,
		ball = true,
	},
	{
		name = "EyeRight",
		size = EYE,
		offset = CFrame.new(0.32, 4.75, -0.6),
		color = GLOW,
		neon = true,
		ball = true,
	},
	{ name = "ArmLeft", size = ARM, offset = CFrame.new(-1.4, 3.4, -0.9), color = SKIN },
	{ name = "ArmRight", size = ARM, offset = CFrame.new(1.4, 3.4, -0.9), color = SKIN },
}

local dummies: { Dummy } = {}

local TrainingDummies = {}

local function newPart(name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	return part
end

local function build(foot: CFrame): Dummy
	local model = Instance.new("Model")
	model.Name = "Dummy"
	local root = newPart("Foot", Vector3.new(1, 0.2, 1), DARK)
	root.Anchored = true
	root.CFrame = foot
	root.Parent = model
	for _, spec in SPECS do
		local part = newPart(spec.name, spec.size, spec.color)
		if spec.neon then
			part.Material = Enum.Material.Neon
		end
		if spec.ball then
			part.Shape = Enum.PartType.Ball
		end
		part.CFrame = foot * spec.offset
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = part
		weld.C0 = spec.offset
		weld.Parent = part
		part.Parent = model
	end
	model.PrimaryPart = root

	local folder = Workspace:FindFirstChild(FOLDER_NAME)
	if not folder then
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = Workspace
		folder = created
	end
	model.Parent = folder
	return { root = root, base = foot, tween = nil }
end

-- Arma un muñeco en cada marca (el pie va en la marca y mira hacia su frente).
function TrainingDummies.setup(marks: { BasePart })
	for _, mark in marks do
		table.insert(dummies, build(mark.CFrame))
	end
end

-- Centro del pecho de cada muñeco, en orden: el índice es el id que recibe `hit`.
function TrainingDummies.positions(): { Vector3 }
	local list: { Vector3 } = {}
	for _, dummy in dummies do
		table.insert(list, dummy.base.Position + Vector3.new(0, CHEST_HEIGHT, 0))
	end
	return list
end

-- Dobla el muñeco `index` hacia `direction` y lo deja volver. Un golpe nuevo reinicia.
function TrainingDummies.hit(index: number, direction: Vector3, degrees: number)
	local dummy = dummies[index]
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if not dummy or flat.Magnitude < 0.01 then
		return
	end
	local previous = dummy.tween
	if previous then
		previous:Cancel()
	end
	local axis = Vector3.new(0, 1, 0):Cross(flat.Unit)
	local tilt = CFrame.fromAxisAngle(axis, math.rad(degrees))
	local bent = CFrame.new(dummy.base.Position) * tilt * dummy.base.Rotation
	local fall = TweenService:Create(dummy.root, FALL_INFO, { CFrame = bent })
	dummy.tween = fall
	fall.Completed:Once(function(state: Enum.PlaybackState)
		if state ~= Enum.PlaybackState.Completed or dummy.tween ~= fall then
			return
		end
		local back = TweenService:Create(dummy.root, RETURN_INFO, { CFrame = dummy.base })
		dummy.tween = back
		back:Play()
	end)
	fall:Play()
end

return TrainingDummies
