--!strict
-- ObstacleController: mueve los obstáculos del mapa y empuja a TU personaje si lo tocan.
-- Las piezas llevan la etiqueta "Obstacle" y el atributo "Kind":
--   Spin  = gira alrededor de "Pivot" (Vector3) a "Speed" rad/s. "Axis" es su eje (de pie si falta).
--   Slide = va y viene "Offset" (Vector3) cada "Period" segundos.
--   Blink = piso que se apaga: "Period" y "OnFraction".
-- "Phase" las desfasa y "Knock" (studs/s) dice cuánto empujan (sin él, no empujan).
-- La posición sale de la hora del servidor, así que todos ven lo mismo sin mensajes.
-- Los géiseres llevan la etiqueta "Launcher", con "Target" (Vector3) y "Flight" (segundos).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local ObstacleRules = require(Shared:WaitForChild("ObstacleRules"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local TransportRules = require(Shared:WaitForChild("TransportRules"))

local LocalPush = require(script.Parent.Parent.LocalPush)

local OBSTACLE_TAG = "Obstacle"
local LAUNCHER_TAG = "Launcher"
local BLINK_WARNING = 0.9 -- segundos que parpadea un piso antes de apagarse
local HIT_COOLDOWN = 0.8 -- segundos entre golpes (da tiempo de quitarse)
local HIT_TIME = 0.28 -- cuánto dura el empujón (segundos)
local HIT_LIFT = 34 -- brinco del golpe (studs/s hacia arriba)
local BODY_RADIUS = 1.4 -- medio ancho del personaje (studs)
local BODY_BELOW = 2.8 -- del centro a los pies (studs)
local BODY_ABOVE = 2 -- del centro a la cabeza (studs)
local LAUNCH_COOLDOWN = 1.2 -- segundos entre lanzamientos
local LAUNCH_HEIGHT = 7 -- hasta dónde llega el chorro sobre el géiser (studs)

type Obstacle = {
	kind: string,
	base: CFrame, -- donde lo puso el mapa
	size: Vector3,
	pivot: Vector3,
	axis: Vector3,
	offset: Vector3,
	speed: number,
	period: number,
	phase: number,
	onFraction: number,
	knock: number,
	color: Color3,
	transparency: number,
	canCollide: boolean,
	blink: ObstacleRules.BlinkState,
}

local ObstacleController = {}

local obstacles: { [BasePart]: Obstacle } = {}
local launchers: { [BasePart]: true } = {}
local lastHit = 0
local lastLaunch = 0
local hitSound: Sound? = nil
local launchSound: Sound? = nil

local function numberOf(part: Instance, name: string, default: number): number
	local value = part:GetAttribute(name)
	return if typeof(value) == "number" then value else default
end

local function vectorOf(part: Instance, name: string, default: Vector3): Vector3
	local value = part:GetAttribute(name)
	return if typeof(value) == "Vector3" then value else default
end

local function watchObstacle(instance: Instance)
	if not instance:IsA("BasePart") or obstacles[instance] then
		return
	end
	local kind = instance:GetAttribute("Kind")
	obstacles[instance] = {
		kind = if typeof(kind) == "string" then kind else "",
		base = instance.CFrame,
		size = instance.Size,
		pivot = vectorOf(instance, "Pivot", instance.Position),
		axis = vectorOf(instance, "Axis", Vector3.yAxis),
		offset = vectorOf(instance, "Offset", Vector3.zero),
		speed = numberOf(instance, "Speed", 1),
		period = numberOf(instance, "Period", 4),
		phase = numberOf(instance, "Phase", 0),
		onFraction = numberOf(instance, "OnFraction", 0.6),
		knock = numberOf(instance, "Knock", 0),
		color = instance.Color,
		transparency = instance.Transparency,
		canCollide = instance.CanCollide,
		blink = "On",
	}
end

local function applyBlink(
	part: BasePart,
	info: Obstacle,
	state: ObstacleRules.BlinkState,
	now: number
)
	if state == "Warning" then
		-- Parpadea en blanco: "este piso se va".
		part.Color = if math.floor(now * 8) % 2 == 0 then Color3.new(1, 1, 1) else info.color
	end
	if info.blink == state then
		return
	end
	info.blink = state
	part.CanCollide = state ~= "Off"
	part.Transparency = if state == "Off" then 0.88 else info.transparency
	if state ~= "Warning" then
		part.Color = info.color
	end
end

-- Dirección (horizontal) del golpe: hacia donde se mueve la pieza en ese punto.
local function hitDirection(info: Obstacle, cframe: CFrame, position: Vector3, now: number): Vector3
	local direction: Vector3
	if info.kind == "Spin" then
		local arm = position - info.pivot
		direction = Vector3.new(arm.Z, 0, -arm.X) * info.speed
	else
		local ahead = ObstacleRules.slide(now + 0.05, info.period, info.phase)
			- ObstacleRules.slide(now, info.period, info.phase)
		direction = info.offset * ahead
	end
	direction = Vector3.new(direction.X, 0, direction.Z)
	if direction.Magnitude < 0.001 then
		-- Pieza casi quieta: se aleja de su centro.
		local away = position - cframe.Position
		direction = Vector3.new(away.X, 0, away.Z)
	end
	if direction.Magnitude < 0.001 then
		return Vector3.xAxis
	end
	return direction.Unit
end

local function step()
	if next(obstacles) == nil and next(launchers) == nil then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local root, humanoid = LocalPush.getRoot()
	local position = root and root.Position
	local canHit = os.clock() - lastHit >= HIT_COOLDOWN
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}

	for part, info in obstacles do
		if info.kind == "Blink" then
			local state =
				ObstacleRules.blink(now, info.period, info.phase, info.onFraction, BLINK_WARNING)
			applyBlink(part, info, state, now)
			continue
		end
		local cframe: CFrame
		if info.kind == "Spin" then
			local angle = ObstacleRules.spinAngle(now, info.speed, info.phase)
			local pivot = CFrame.new(info.pivot)
			cframe = pivot * CFrame.fromAxisAngle(info.axis, angle) * pivot:ToObjectSpace(info.base)
		else
			local amount = ObstacleRules.slide(now, info.period, info.phase)
			cframe = info.base + info.offset * amount
		end
		table.insert(parts, part)
		table.insert(cframes, cframe)

		if canHit and info.knock > 0 and root and humanoid and position then
			if
				ObstacleRules.touches(
					cframe,
					info.size,
					position,
					BODY_RADIUS,
					BODY_BELOW,
					BODY_ABOVE
				)
			then
				canHit = false
				lastHit = os.clock()
				local push = hitDirection(info, cframe, position, now) * info.knock
				LocalPush.apply(root, humanoid, push + Vector3.new(0, HIT_LIFT, 0), HIT_TIME)
				if hitSound then
					SoundService:PlayLocalSound(hitSound)
				end
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end

	if not root or not humanoid or not position then
		return
	end
	if os.clock() - lastLaunch < LAUNCH_COOLDOWN then
		return
	end
	-- Los lanzadores no son para quien agarra, está atrapado o está aturdido.
	if not TransportRules.canUse(Players.LocalPlayer:GetAttribute(Attributes.STATE)) then
		return
	end
	for pad in launchers do
		local offset = position - pad.Position
		local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
		if flat <= pad.Size.Z / 2 and offset.Y > 0 and offset.Y <= LAUNCH_HEIGHT then
			lastLaunch = os.clock()
			local flight = math.clamp(numberOf(pad, "Flight", 1), 0.4, 2)
			local target = vectorOf(pad, "Target", position)
			local velocity =
				ObstacleRules.launchVelocity(position, target, flight, Workspace.Gravity)
			LocalPush.apply(root, humanoid, velocity, flight * 0.92)
			if launchSound then
				SoundService:PlayLocalSound(launchSound)
			end
			return
		end
	end
end

local function makeSound(name: string, info: Sounds.SoundInfo): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = info.id
	sound.Volume = info.volume
	sound.Parent = SoundService
	return sound
end

function ObstacleController.Init()
	hitSound = makeSound("ObstacleHit", Sounds.Hit)
	launchSound = makeSound("Launcher", Sounds.WaterSplash)
end

function ObstacleController.Start()
	local function watchLauncher(instance: Instance)
		if instance:IsA("BasePart") then
			launchers[instance] = true
		end
	end
	CollectionService:GetInstanceAddedSignal(OBSTACLE_TAG):Connect(watchObstacle)
	CollectionService:GetInstanceRemovedSignal(OBSTACLE_TAG):Connect(function(instance)
		local part = instance :: BasePart
		local info = obstacles[part]
		obstacles[part] = nil
		if info then
			-- Por si la misma pieza regresa (streaming): que vuelva como estaba en el mapa.
			part.CFrame = info.base
			part.Color = info.color
			part.Transparency = info.transparency
			part.CanCollide = info.canCollide
		end
	end)
	CollectionService:GetInstanceAddedSignal(LAUNCHER_TAG):Connect(watchLauncher)
	CollectionService:GetInstanceRemovedSignal(LAUNCHER_TAG):Connect(function(instance)
		launchers[instance :: BasePart] = nil
	end)
	for _, instance in CollectionService:GetTagged(OBSTACLE_TAG) do
		watchObstacle(instance)
	end
	for _, instance in CollectionService:GetTagged(LAUNCHER_TAG) do
		watchLauncher(instance)
	end
	RunService.PreSimulation:Connect(step)
end

return ObstacleController
