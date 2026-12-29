--!strict
-- ZiplineController: tirolesas del mapa (etiqueta "Zipline"). Al tocar el inicio te deslizas
-- hasta "Target" a "Speed"; brincar te suelta (Espacio, botón de salto o A del mando).
-- Como los trampolines y lanzadores, corre en el cliente porque cada cliente simula el
-- movimiento de su personaje: no manda nada al servidor ni cambia el estado del juego.
-- La velocidad de caminar no se toca (es de MovementService): aquí se usa una LinearVelocity.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local Pieces = require(Shared:WaitForChild("Pieces"))
local TransportRules = require(Shared:WaitForChild("TransportRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local FxKit = require(script.Parent.Parent.FxKit)
local GrabEffects = require(script.Parent.Parent.GrabEffects)
local LocalPush = require(script.Parent.Parent.LocalPush)
local UiTheme = require(script.Parent.Parent.UiTheme)
local HudController = require(script.Parent.HudController)

type TroveObject = typeof(Trove.new())
type Ride = {
	trove: TroveObject,
	root: BasePart,
	humanoid: Humanoid,
	linear: LinearVelocity,
	from: Vector3,
	to: Vector3,
	speed: number,
	startedAt: number,
	best: number, -- lo más lejos que ha llegado (studs)
	bestAt: number, -- cuándo avanzó por última vez
}

local MIN_SPEED, MAX_SPEED = 10, 80 -- por si alguien escribe un número raro (studs/s)
local MIN_RADIUS = 4 -- qué tan cerca del inicio te engancha, como mínimo (studs)
local MAX_RADIUS = 7 -- y como máximo, aunque la pieza sea grande (studs)
local REACH_BELOW, REACH_ABOVE = 1, 9 -- altura del cuerpo sobre la pieza para engancharse (studs)
local ROPE_ABOVE = 3.2 -- la cuerda va arriba del cuerpo (studs)
local ROPE_WIDTH = 0.25
local MAX_FORCE = 60000
local COOLDOWN = 1.2 -- segundos antes de volver a engancharse
local STUCK_TIME = 0.7 -- sin avanzar este tiempo, te suelta (segundos)
local OFF_LINE = 12 -- más lejos que esto de la línea, te suelta (studs)
local JUMP_GRACE = 0.25 -- brincar justo al engancharse no te suelta (segundos)
local JUMP_REPEAT = 0.2 -- dos avisos de salto más juntos que esto son la misma tecla (segundos)
local HOP = 36 -- brinquito al soltarse (studs/s)
local EXIT_SPEED = 0.5 -- parte de la velocidad que conservas al llegar

local ZiplineController = {}

local ropes: { [BasePart]: BasePart | false } = {} -- inicio → cuerda dibujada (false = no hace falta)
local ride: Ride? = nil
local lastRideEnd = 0
local lastJump = 0
local hinted = false -- ya se explicó cómo soltarse

local function endpoints(part: BasePart): (Vector3, Vector3)
	local up = Vector3.new(0, Pieces.number(part, "Height", Config.ZIPLINE_HEIGHT), 0)
	return part.Position + up, Pieces.vector(part, "Target", part.Position) + up
end

-- ÚNICO final del viaje. `velocity` = con qué impulso sales (nil = tal como vas).
local function stopRide(velocity: Vector3?)
	local current = ride
	if not current then
		return
	end
	ride = nil
	lastRideEnd = os.clock()
	current.trove:Destroy()
	if velocity and current.root.Parent and not current.root.Anchored then
		current.root.AssemblyLinearVelocity = velocity
	end
end

local function startRide(part: BasePart, root: BasePart, humanoid: Humanoid)
	local from, to = endpoints(part)
	if (to - from).Magnitude < 4 then
		return -- sin "Target" no lleva a ningún lado
	end
	-- Si venías volando de un lanzador, se corta ese empujón.
	local push = root:FindFirstChild("LocalPush")
	if push then
		push:Destroy()
	end
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)

	local trove = Trove.new()
	local attachment = Instance.new("Attachment")
	attachment.Name = "ZiplineRide"
	local linear = Instance.new("LinearVelocity")
	linear.Attachment0 = attachment
	linear.RelativeTo = Enum.ActuatorRelativeTo.World
	linear.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linear.MaxForce = MAX_FORCE
	linear.VectorVelocity = Vector3.zero
	linear.Parent = attachment
	trove:Add(attachment)
	attachment.Parent = root

	local player = Players.LocalPlayer
	trove:Connect(humanoid.Died, function()
		stopRide()
	end)
	trove:Connect(player.CharacterRemoving, function()
		stopRide()
	end)
	trove:Connect(player:GetAttributeChangedSignal(Attributes.STATE), function()
		if not TransportRules.canUse(player:GetAttribute(Attributes.STATE)) then
			stopRide()
		end
	end)
	trove:Connect(player:GetAttributeChangedSignal(Attributes.METRO_RIDE), function()
		stopRide()
	end)
	trove:Connect(ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE), function()
		local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE)
		if phase ~= "HeadStart" and phase ~= "Round" then
			stopRide()
		end
	end)
	trove:Connect(ReplicatedStorage:GetAttributeChangedSignal(Attributes.MAP), function()
		stopRide()
	end)

	local now = os.clock()
	ride = {
		trove = trove,
		root = root,
		humanoid = humanoid,
		linear = linear,
		from = from,
		to = to,
		speed = math.clamp(
			Pieces.number(part, "Speed", Config.ZIPLINE_SPEED),
			MIN_SPEED,
			MAX_SPEED
		),
		startedAt = now,
		best = -math.huge,
		bestAt = now,
	}
	GrabEffects.playUiSound("Leap")
	if not hinted then
		hinted = true
		HudController.announce("BRINCA PARA SOLTARTE", UiTheme.Colors.Turquoise)
	end
end

local function stepRide(current: Ride)
	local root = LocalPush.getRoot()
	if root ~= current.root then
		stopRide() -- te agarraron, moriste o cambió tu personaje
		return
	end
	local position = current.root.Position
	local line = current.to - current.from
	if TransportRules.arrived(current.from, current.to, position) then
		stopRide(line.Unit * current.speed * EXIT_SPEED)
		return
	end
	local progress, away = TransportRules.along(current.from, current.to, position)
	local now = os.clock()
	if progress > current.best + 0.5 then
		current.best = progress
		current.bestAt = now
	end
	if away > OFF_LINE or now - current.bestAt > STUCK_TIME then
		stopRide()
		return
	end
	current.linear.VectorVelocity =
		TransportRules.slideVelocity(current.from, current.to, position, current.speed)
end

local function step()
	local current = ride
	if current then
		stepRide(current)
		return
	end
	if next(ropes) == nil or os.clock() - lastRideEnd < COOLDOWN then
		return
	end
	local root, humanoid = LocalPush.getRoot()
	if
		not root
		or not humanoid
		or not TransportRules.canUse(Players.LocalPlayer:GetAttribute(Attributes.STATE))
		or Players.LocalPlayer:GetAttribute(Attributes.METRO_RIDE) ~= nil
	then
		return
	end
	for part in ropes do
		local offset = root.Position - part.Position
		local radius =
			math.clamp(math.max(part.Size.X, part.Size.Z) / 2 + 1, MIN_RADIUS, MAX_RADIUS)
		if
			Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius
			and offset.Y >= -REACH_BELOW
			and offset.Y <= REACH_ABOVE
		then
			startRide(part, root, humanoid)
			return
		end
	end
end

-- Pidió brincar. Si ya traía la tecla apretada al engancharse, no cuenta: hay que volver a tocar.
local function onJump()
	local now = os.clock()
	local fresh = now - lastJump > JUMP_REPEAT
	lastJump = now
	local current = ride
	if not current or not fresh or now - current.startedAt < JUMP_GRACE then
		return
	end
	local forward = (current.to - current.from).Unit * current.speed * EXIT_SPEED
	stopRide(Vector3.new(forward.X, HOP, forward.Z))
end

-- Cuerda sencilla, si el modelo no trae la suya (atributo "Rope" = true).
local function drawRope(part: BasePart): BasePart | false
	local from, to = endpoints(part)
	if part:GetAttribute("Rope") == true or (to - from).Magnitude < 4 then
		return false
	end
	local up = Vector3.new(0, ROPE_ABOVE, 0)
	local rope = FxKit.newPart("ZiplineRope")
	rope.Size = Vector3.new(ROPE_WIDTH, ROPE_WIDTH, (to - from).Magnitude)
	rope.CFrame = CFrame.lookAt((from + to) / 2 + up, to + up)
	rope.Color = UiTheme.Colors.Yellow
	rope.Material = Enum.Material.Neon -- se ve también en el apagón
	rope.Transparency = 0
	rope.Parent = Workspace
	return rope
end

function ZiplineController.Start()
	Pieces.watch(Pieces.TAGS.ZIPLINE, function(instance: Instance)
		if instance:IsA("BasePart") and ropes[instance] == nil then
			ropes[instance] = drawRope(instance)
		end
	end, function(instance: Instance)
		-- Si te vas deslizando y el inicio quedó lejos, el viaje sigue: ya tiene sus datos.
		local rope = ropes[instance :: BasePart]
		ropes[instance :: BasePart] = nil
		if rope then
			rope:Destroy()
		end
	end)
	UserInputService.JumpRequest:Connect(onJump)
	-- El mando no siempre avisa con JumpRequest.
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.ButtonA then
			onJump()
		end
	end)
	RunService.PreSimulation:Connect(step)
end

return ZiplineController
