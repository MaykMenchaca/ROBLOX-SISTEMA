--!strict
-- Muñecos de la práctica: un zombie y un amigo con cuerpo R15 y las animaciones del juego.
-- Módulo de apoyo del cliente: solo existen en la pantalla de quien practica. Van anclados
-- y los mueve este módulo, así no se caen ni chocan con nadie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animations = require(Shared:WaitForChild("Animations"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local GrabEffects = require(script.Parent.GrabEffects)
local UiTheme = require(script.Parent.UiTheme)

type TroveObject = typeof(Trove.new())

export type Kind = "Zombie" | "Friend"
export type Pose = "Idle" | "Run" | "Grab" | "Struggle"
export type Puppet = {
	model: Model,
	root: BasePart,
	rig: GrabEffects.Rig, -- para textos, chispas y estrellas
	animator: Animator,
	standHeight: number, -- del piso al centro del cuerpo (studs)
	tracks: { [Pose]: AnimationTrack },
	pose: Pose?,
}

-- `label` es el nombre que flota encima; el zombie no lleva: se reconoce por el verde.
type Look = { skin: Color3, shirt: Color3, pants: Color3, label: string?, color: Color3 }

-- Animaciones públicas de Roblox (idle y correr) y las propias del juego.
local POSES: { [Pose]: string } = {
	Idle = "rbxassetid://507766666",
	Run = "rbxassetid://507767714",
	Grab = Animations.ZombieGrab.id,
	Struggle = Animations.HumanStruggle.id,
}
local LOOKS: { [Kind]: Look } = {
	Zombie = {
		skin = Color3.fromRGB(104, 178, 84),
		shirt = Color3.fromRGB(52, 46, 74),
		pants = Color3.fromRGB(38, 40, 50),
		color = UiTheme.Colors.Zombie,
	},
	Friend = {
		skin = Color3.fromRGB(234, 184, 146),
		shirt = Color3.fromRGB(52, 140, 235),
		pants = Color3.fromRGB(44, 58, 96),
		label = "TU AMIGO",
		color = UiTheme.Colors.Human,
	},
}
local FOLDER_NAME = "TutorialPuppets"
local LABEL_SIZE = UDim2.fromScale(5, 1) -- studs
local LABEL_OFFSET = Vector3.new(0, 3.9, 0) -- encima de la barra de atrapado
local GROUND_UP = 5 -- desde qué altura se busca el piso (studs)
local GROUND_DOWN = 14
local MAX_STEP = 0.1 -- avance máximo por cuadro si el teléfono se traba (segundos)

local TutorialPuppets = {}

-- Punto del piso bajo `position`, o nil si no hay. Los personajes no cuentan.
function TutorialPuppets.ground(position: Vector3): Vector3?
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
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(
		position + Vector3.new(0, GROUND_UP, 0),
		Vector3.new(0, -GROUND_UP - GROUND_DOWN, 0),
		params
	)
	return if hit then hit.Position else nil
end

local function paint(model: Model, look: Look)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			-- Solo dibujo: nada choca, y ni rayos ni toques lo ven.
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			local name = part.Name
			if name == "UpperTorso" or string.find(name, "UpperArm") then
				part.Color = look.shirt
			elseif
				name == "LowerTorso"
				or string.find(name, "UpperLeg")
				or string.find(name, "LowerLeg")
			then
				part.Color = look.pants
			elseif string.find(name, "Foot") then
				part.Color = UiTheme.darken(look.pants, 0.5)
			else
				part.Color = look.skin
			end
		end
	end
end

local function addLabel(root: BasePart, text: string, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Adornee = root
	gui.Size = LABEL_SIZE
	gui.StudsOffsetWorldSpace = LABEL_OFFSET
	gui.LightInfluence = 0
	local label = UiTheme.label("Text", text, color, 40)
	label.Size = UDim2.fromScale(1, 1)
	UiTheme.textOutline(label, UiTheme.Colors.Outline, 2)
	label.Parent = gui
	gui.Parent = root
end

-- Crea un muñeco (sin colocarlo todavía). Espera a Roblox; devuelve nil si no se pudo.
function TutorialPuppets.create(trove: TroveObject, kind: Kind): Puppet?
	local look = LOOKS[kind]
	local ok, result = pcall(function()
		local description = Instance.new("HumanoidDescription")
		return Players:CreateHumanoidModelFromDescriptionAsync(
			description,
			Enum.HumanoidRigType.R15
		)
	end)
	if not ok or typeof(result) ~= "Instance" then
		warn(`[Tutorial] no se pudo crear el muñeco: {tostring(result)}`)
		return nil
	end
	local model = result :: Model
	trove:Add(model)

	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy() -- las poses las pone este módulo
	end

	model.Name = `Tutorial{kind}`
	root.Anchored = true
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false -- no camina solo: no gasta física
	paint(model, look)
	if look.label then
		addLabel(root, look.label, look.color)
	end
	if kind == "Zombie" then
		local glow = Instance.new("PointLight")
		glow.Color = look.color
		glow.Range = 9
		glow.Brightness = 1.5
		glow.Parent = root
	end

	local rig = GrabEffects.newRig(model, trove)
	if not rig then
		return nil
	end
	return {
		model = model,
		root = root,
		rig = rig,
		animator = animator :: Animator,
		standHeight = humanoid.HipHeight + root.Size.Y / 2,
		tracks = {},
		pose = nil,
	}
end

-- Pone al muñeco de pie sobre `feet`, mirando hacia `lookAt`, y lo muestra.
function TutorialPuppets.place(puppet: Puppet, feet: Vector3, lookAt: Vector3)
	local position = feet + Vector3.new(0, puppet.standHeight, 0)
	local target = Vector3.new(lookAt.X, position.Y, lookAt.Z)
	if (target - position).Magnitude < 0.05 then
		puppet.root.CFrame = CFrame.new(position)
	else
		puppet.root.CFrame = CFrame.lookAt(position, target)
	end
	if puppet.model.Parent == nil then
		local folder = Workspace:FindFirstChild(FOLDER_NAME)
		if not folder then
			local created = Instance.new("Folder")
			created.Name = FOLDER_NAME
			created.Parent = Workspace
			folder = created
		end
		puppet.model.Parent = folder
	end
end

-- Cambia la animación que se repite. El muñeco ya debe estar en el mundo.
function TutorialPuppets.setPose(puppet: Puppet, pose: Pose)
	if puppet.pose == pose then
		return
	end
	local previous = puppet.pose
	if previous then
		local old = puppet.tracks[previous]
		if old then
			old:Stop(0.15)
		end
	end
	puppet.pose = pose
	local track = puppet.tracks[pose]
	if not track then
		local ok, loaded = pcall(function()
			local animation = Instance.new("Animation")
			animation.AnimationId = POSES[pose]
			return puppet.animator:LoadAnimation(animation)
		end)
		if not ok then
			return -- sin animación el muñeco sigue sirviendo
		end
		loaded.Looped = true
		loaded.Priority = Enum.AnimationPriority.Action
		puppet.tracks[pose] = loaded
		track = loaded
	end
	track:Play(0.15)
end

function TutorialPuppets.feet(puppet: Puppet): Vector3
	return puppet.root.Position - Vector3.new(0, puppet.standHeight, 0)
end

-- Corre hacia `getTarget()` (que puede moverse) hasta quedar a `stopDistance`, o hasta
-- `maxTime` segundos: entonces aparece ahí. Espera a llegar. Devuelve false si se quedó sin objetivo.
function TutorialPuppets.runTo(
	puppet: Puppet,
	getTarget: () -> Vector3?,
	speed: number,
	stopDistance: number,
	maxTime: number
): boolean
	TutorialPuppets.setPose(puppet, "Run")
	local started = os.clock()
	while true do
		local target = getTarget()
		if not target then
			return false
		end
		local feet = TutorialPuppets.feet(puppet)
		local offset = Vector3.new(target.X - feet.X, 0, target.Z - feet.Z)
		local distance = offset.Magnitude
		if distance <= stopDistance + 0.05 then
			TutorialPuppets.place(puppet, feet, target)
			break
		end
		local step = distance - stopDistance
		if os.clock() - started < maxTime then
			step = math.min(step, speed * math.min(RunService.Heartbeat:Wait(), MAX_STEP))
		end
		local moved = feet + offset.Unit * step
		-- Sube y baja con el piso; donde no hay piso, a la altura de quien persigue.
		local ground = TutorialPuppets.ground(moved)
		local height = if ground then ground.Y else target.Y
		TutorialPuppets.place(puppet, Vector3.new(moved.X, height, moved.Z), target)
	end
	TutorialPuppets.setPose(puppet, "Idle")
	return true
end

return TutorialPuppets
