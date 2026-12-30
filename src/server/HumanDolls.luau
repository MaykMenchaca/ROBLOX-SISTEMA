--!strict
-- HumanDolls: arma lo que se ve de los humanos del mapa (módulo de apoyo del servidor):
-- los muñecos, el refugio y el zombie que sale al ganar. No decide nada: eso es de HumanNpcService.
-- Cuando haya modelos hechos en Blender solo cambia este archivo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Collectibles = require(ReplicatedStorage.Shared.Collectibles)
local Config = require(ReplicatedStorage.Shared.Config)

type Outfit = { skin: Color3, shirt: Color3, pants: Color3, hair: Color3 }

export type Doll = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	animator: Animator,
	sign: BillboardGui, -- el letrero de ¡AYUDA!
}
export type PoseName = "Idle" | "Run" | "Carried"

local MODELS_FOLDER = "SkinModels" -- la misma carpeta que usan las skins
local FONT = Enum.Font.FredokaOne
local OUTLINE = Color3.fromRGB(14, 12, 26)
local HELP_COLOR = Color3.fromRGB(255, 210, 50)
local REFUGE_COLOR = Color3.fromRGB(40, 215, 200)
local REFUGE_LIGHT_HEIGHT = 60 -- altura de la luz del refugio (studs)

local OUTFITS: { Outfit } = {
	{
		skin = Color3.fromRGB(234, 184, 146),
		shirt = Color3.fromRGB(255, 120, 40),
		pants = Color3.fromRGB(38, 42, 66),
		hair = Color3.fromRGB(60, 36, 24),
	},
	{
		skin = Color3.fromRGB(160, 106, 72),
		shirt = Color3.fromRGB(52, 140, 235),
		pants = Color3.fromRGB(52, 54, 62),
		hair = Color3.fromRGB(24, 22, 26),
	},
	{
		skin = Color3.fromRGB(255, 214, 180),
		shirt = Color3.fromRGB(230, 70, 110),
		pants = Color3.fromRGB(44, 60, 104),
		hair = Color3.fromRGB(196, 120, 40),
	},
	{
		skin = Color3.fromRGB(198, 140, 98),
		shirt = Color3.fromRGB(150, 90, 230),
		pants = Color3.fromRGB(70, 62, 52),
		hair = Color3.fromRGB(36, 28, 34),
	},
}
-- Animaciones públicas de Roblox (parado, correr y sentado: va de caballito).
local POSES: { [PoseName]: string } = {
	Idle = "rbxassetid://507766666",
	Run = "rbxassetid://507767714",
	Carried = "rbxassetid://2506281703",
}

local templates: { Model } = {}

local HumanDolls = {}

local function paint(model: Model, outfit: Outfit)
	-- BodyColors vuelve a pintar el cuerpo (de negro, si la descripción va vacía): se quita.
	local bodyColors = model:FindFirstChildOfClass("BodyColors")
	if bodyColors then
		bodyColors:Destroy()
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local name = part.Name
			if name == "UpperTorso" or string.find(name, "UpperArm") then
				part.Color = outfit.shirt
			elseif name == "LowerTorso" or string.find(name, "Leg") then
				part.Color = outfit.pants
			elseif string.find(name, "Foot") then
				part.Color = OUTLINE
			else
				part.Color = outfit.skin
			end
		end
	end
end

-- Pelo de dos bloques, pegado a la cabeza.
local function addHair(head: BasePart, color: Color3)
	local size = head.Size
	local pieces: { { size: Vector3, offset: CFrame } } = {
		{
			size = Vector3.new(size.X * 1.08, size.Y * 0.35, size.Z * 1.1),
			offset = CFrame.new(0, size.Y * 0.42, 0),
		},
		{
			size = Vector3.new(size.X * 1.08, size.Y * 0.7, size.Z * 0.3),
			offset = CFrame.new(0, size.Y * 0.1, size.Z * 0.42),
		},
	}
	for _, info in pieces do
		local hair = Instance.new("Part")
		hair.Name = "Hair"
		hair.Size = info.size
		hair.Color = color
		hair.Material = Enum.Material.SmoothPlastic
		hair.CanCollide = false
		hair.CanTouch = false
		hair.CanQuery = false
		hair.Massless = true
		hair.CFrame = head.CFrame * info.offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = hair
		weld.Parent = hair
		hair.Parent = head
	end
end

local function newLabel(text: string, color: Color3, height: number, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = FONT
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Size = UDim2.fromScale(1, height)
	label.Position = UDim2.fromScale(0, order)
	local stroke = Instance.new("UIStroke")
	stroke.Color = OUTLINE
	stroke.Thickness = 2
	stroke.Parent = label
	return label
end

local function newBillboard(
	adornee: BasePart,
	size: UDim2,
	height: number,
	far: number
): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Adornee = adornee
	gui.Size = size
	-- Roblox cuenta este desplazamiento desde el giro de la pieza, y los cilindros van acostados.
	gui.StudsOffsetWorldSpace = adornee.CFrame:VectorToObjectSpace(Vector3.new(0, height, 0))
	gui.LightInfluence = 0
	gui.MaxDistance = far
	return gui
end

-- Copia los modelos a donde los clientes los pueden cargar antes de que salga el primero.
local function shareZombies()
	local shared = Instance.new("Folder")
	shared.Name = Config.ZOMBIE_MODELS_FOLDER
	local source = ServerStorage:FindFirstChild(MODELS_FOLDER)
	for _, id in Collectibles.ORDER do
		local model = if source then source:FindFirstChild(Collectibles.LIST[id].model) else nil
		if model then
			local copy = model:Clone()
			copy.Name = id
			copy.Parent = shared
		end
	end
	shared.Parent = ReplicatedStorage
end

-- Pide a Roblox los cuerpos (espera). Se llama una vez al arrancar, en su propio hilo.
function HumanDolls.load()
	shareZombies()
	for index, outfit in OUTFITS do
		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(
				Instance.new("HumanoidDescription"),
				Enum.HumanoidRigType.R15
			)
		end)
		if not ok or typeof(result) ~= "Instance" or not result:IsA("Model") then
			warn(`[HumanDolls] no se pudo crear el muñeco {index}: {tostring(result)}`)
			continue
		end
		local model: Model = result
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local head = model:FindFirstChild("Head")
		local root = model:FindFirstChild("HumanoidRootPart")
		if not humanoid or not head or not head:IsA("BasePart") then
			continue
		end
		if not root or not root:IsA("BasePart") then
			continue
		end
		local animate = model:FindFirstChild("Animate")
		if animate then
			animate:Destroy() -- las poses las pone el servidor
		end
		if not humanoid:FindFirstChildOfClass("Animator") then
			Instance.new("Animator").Parent = humanoid
		end
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
		model.Name = "Human"
		model.PrimaryPart = root
		paint(model, outfit)
		addHair(head, outfit.hair)
		local sign = newBillboard(root, UDim2.fromScale(4, 0.9), 3.6, 90)
		newLabel("HELP! / ¡AYUDA!", HELP_COLOR, 1, 0).Parent = sign
		sign.Parent = root
		table.insert(templates, model)
	end
end

-- Copia un muñeco al azar (sin colocarlo), o nil si todavía no cargan.
function HumanDolls.create(rng: Random): Doll?
	if #templates == 0 then
		return nil
	end
	local model = templates[rng:NextInteger(1, #templates)]:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	return {
		model = model,
		humanoid = humanoid,
		root = model.PrimaryPart :: BasePart,
		animator = humanoid:FindFirstChildOfClass("Animator") :: Animator,
		sign = (model.PrimaryPart :: BasePart):FindFirstChild("Sign") :: BillboardGui,
	}
end

-- Carga las animaciones. El muñeco ya debe estar en el Workspace. Si alguna falla, no se mueve
-- esa pose pero el muñeco sirve igual.
function HumanDolls.loadPoses(doll: Doll): { [PoseName]: AnimationTrack }
	local tracks: { [PoseName]: AnimationTrack } = {}
	for name, id in POSES do
		local ok, track = pcall(function()
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			return doll.animator:LoadAnimation(animation)
		end)
		if ok then
			track.Looped = true
			tracks[name] = track
		end
	end
	return tracks
end

-- Círculo de luz donde se entrega a un humano. Siempre está cargado en todos los clientes,
-- aunque quede lejos, para que la línea guía lo encuentre.
function HumanDolls.refuge(ground: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "Refuge"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local radius = Config.REFUGE_RADIUS
	local function disc(name: string, height: number, width: number, transparency: number): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(height, width, width)
		part.CFrame = CFrame.new(ground + Vector3.new(0, height / 2, 0))
			* CFrame.Angles(0, 0, math.rad(90))
		part.Color = REFUGE_COLOR
		part.Material = Enum.Material.Neon
		part.Transparency = transparency
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = model
		return part
	end
	local base = disc("Base", 0.2, radius * 2, 0.45)
	disc("Light", REFUGE_LIGHT_HEIGHT, 3, 0.75)
	model.PrimaryPart = base
	local sign = newBillboard(base, UDim2.fromScale(9, 1.8), 7, 200)
	newLabel("REFUGE / REFUGIO", REFUGE_COLOR, 1, 0).Parent = sign
	sign.Parent = base
	return model
end

-- ¿Está el modelo de este zombie en el lugar?
function HumanDolls.hasZombie(id: string): boolean
	local info = Collectibles.get(id)
	local folder = ServerStorage:FindFirstChild(MODELS_FOLDER)
	return info ~= nil and folder ~= nil and folder:FindFirstChild(info.model) ~= nil
end

-- El zombie que salió, de pie en `ground`, con su nombre y rareza. nil si falta el modelo.
-- Las piezas van soldadas a la base anclada: el cliente lo gira moviendo solo la base.
-- `owner` no ve el letrero: a esa persona ya le sale la tarjeta en pantalla.
function HumanDolls.zombie(id: string, ground: Vector3, level: number, owner: Player): Model?
	local info = Collectibles.get(id)
	local folder = ServerStorage:FindFirstChild(MODELS_FOLDER)
	local source = if info and folder then folder:FindFirstChild(info.model) else nil
	local torso = if source then source:FindFirstChild("UpperTorso") else nil
	if not info or not source or not torso or not torso:IsA("BasePart") then
		return nil
	end
	local lowest = math.huge
	for _, piece in source:GetChildren() do
		if piece:IsA("BasePart") then
			lowest = math.min(lowest, piece.Position.Y - piece.Size.Y / 2)
		end
	end
	local feet = Vector3.new(torso.Position.X, lowest, torso.Position.Z)
	local rarity = Collectibles.RARITIES[info.rarity]

	local model = Instance.new("Model")
	model.Name = "Reveal"
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(0.3, 5, 5)
	base.Color = rarity.color
	base.Material = Enum.Material.Neon
	base.Anchored = true
	base.CanCollide = false
	base.CanTouch = false
	base.CanQuery = false
	base.CFrame = CFrame.new(ground + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	base.Parent = model
	model.PrimaryPart = base
	for _, piece in source:GetChildren() do
		if not piece:IsA("BasePart") then
			continue
		end
		local copy = piece:Clone()
		copy.Anchored = false
		copy.CanCollide = false
		copy.CanTouch = false
		copy.CanQuery = false
		copy.Massless = true
		copy.CFrame = piece.CFrame + (ground + Vector3.new(0, 0.3, 0) - feet)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = base
		weld.Part1 = copy
		weld.Parent = copy
		copy.Parent = model
	end
	local glow = Instance.new("Highlight")
	glow.FillColor = rarity.color
	glow.FillTransparency = 1
	glow.OutlineColor = rarity.color
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = model
	local sign = newBillboard(base, UDim2.fromScale(9, 2.4), 8.2, 120)
	sign.PlayerToHideFrom = owner
	local levelText = if level > 1 then ` {Collectibles.LEVELS[level].label}` else ""
	newLabel(info.name .. levelText, Color3.new(1, 1, 1), 0.58, 0).Parent = sign
	newLabel(rarity.label, rarity.color, 0.42, 0.58).Parent = sign
	sign.Parent = base
	return model
end

return HumanDolls
