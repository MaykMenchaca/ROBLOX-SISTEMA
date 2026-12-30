--!strict
-- WindController: el viento de los ventiladores (evento "Wind").
--   "WindFan"  = aspas que giran sobre "Axis" (Vector3 del mundo) a "Speed" rad/s mientras sopla.
--   "WindZone" = caja donde el viento te lleva: "Push" (Vector3, studs/s) y "Height" (altura del mundo).
-- Cada cliente mueve a su propio personaje, como en los lanzadores: no manda nada al servidor.
-- A quien está en un agarre o aturdido no se lo lleva.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local Pieces = require(Shared:WaitForChild("Pieces"))
local TransportRules = require(Shared:WaitForChild("TransportRules"))
local WindRules = require(Shared:WaitForChild("WindRules"))

local LocalPush = require(script.Parent.Parent.LocalPush)
local MapEventState = require(script.Parent.Parent.MapEventState)

local WIND_SOUND = "rbxassetid://112798662550032" -- hecho con scripts/arte/sonidos/viento.py; vacío = no suena
local WIND_VOLUME = 0.5
local MAX_FORCE = 60000 -- aguanta el peso y el freno que Roblox pone en el aire
local STREAKS_PER_ZONE = 7 -- rayas blancas que dibujan el aire
local STREAK_SPEED = 62 -- studs/s
local STREAK_FADE = 0.5 -- segundos que dura la estela
local STREAK_WAVE = 1.6 -- cuánto ondula (studs)

type Fan = { base: CFrame, axis: Vector3, speed: number, angle: number }
type Streak = {
	part: BasePart,
	trail: Trail,
	zone: WindRules.Zone,
	side: number, -- de -1 a 1: en qué parte del ancho va
	lift: number, -- de 0 a 1: en qué parte del alto va
	progress: number, -- de 0 a 1: cuánto ha recorrido
	seed: number,
}

type Flight = { attachment: Attachment, linear: LinearVelocity, velocity: Vector3 }

local WindController = {}

local fans: { [BasePart]: Fan } = {}
local zones: { [BasePart]: WindRules.Zone } = {}
local streaks: { Streak } = {}
local streakFolder: Folder? = nil
local power = 0 -- fuerza de los ventiladores (0 a 1)
local rng = Random.new()
local windSound: Sound? = nil
local flight: Flight? = nil -- lo que te sostiene mientras el viento te lleva

local function newStreak(zone: WindRules.Zone, parent: Instance): Streak
	local part = Instance.new("Part")
	part.Name = "Viento"
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 0.22, 0)
	top.Parent = part
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -0.22, 0)
	bottom.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.FaceCamera = true
	trail.Lifetime = STREAK_FADE
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.LightInfluence = 0
	trail.Parent = part
	part.CFrame = zone.cframe
	part.Parent = parent
	return {
		part = part,
		trail = trail,
		zone = zone,
		side = rng:NextNumber(-0.85, 0.85),
		lift = rng:NextNumber(0.15, 0.9),
		progress = rng:NextNumber(),
		seed = rng:NextNumber(0, 6),
	}
end

local function clearStreaks()
	table.clear(streaks)
	if streakFolder then
		streakFolder:Destroy()
		streakFolder = nil
	end
end

-- Dibuja o borra las rayas según haya viento.
local function setStreaks(blowing: boolean)
	if blowing == (streakFolder ~= nil) then
		return
	end
	clearStreaks()
	if blowing then
		local folder = Instance.new("Folder")
		folder.Name = "VientoDibujado"
		folder.Parent = Workspace
		streakFolder = folder
		for _, zone in zones do
			for _ = 1, STREAKS_PER_ZONE do
				table.insert(streaks, newStreak(zone, folder))
			end
		end
	end
end

-- Lugar de una raya: a lo largo del empuje, o en remolino hacia arriba si la zona solo sube.
local function streakPosition(streak: Streak): (Vector3, number)
	local zone, t = streak.zone, streak.progress
	local wave = streak.seed + t * 14
	if zone.push.Magnitude < 1 then
		local radius = math.min(zone.size.X, zone.size.Z) / 2 * math.abs(streak.side)
		local turn = Vector3.new(math.cos(wave), 0, math.sin(wave)) * radius
		return zone.cframe.Position + turn + Vector3.new(0, (t - 0.5) * zone.size.Y, 0), zone.size.Y
	end
	local along = zone.push.Unit
	local across = along:Cross(Vector3.yAxis)
	local length = zone.size:Dot(along:Abs())
	local width = zone.size:Dot(across:Abs())
	local offset = along * (t - 0.5) * length
		+ across * streak.side * width / 2
		+ Vector3.yAxis * ((streak.lift - 0.5) * zone.size.Y + math.sin(wave) * STREAK_WAVE)
	return zone.cframe.Position + offset, length
end

local function moveStreaks(deltaTime: number)
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	local restarted: { Streak } = {}
	for _, streak in streaks do
		local _, length = streakPosition(streak)
		streak.progress += STREAK_SPEED * deltaTime / math.max(length, 1)
		if streak.progress >= 1 then
			streak.progress %= 1
			streak.side = rng:NextNumber(-0.85, 0.85)
			table.insert(restarted, streak)
		end
		table.insert(parts, streak.part)
		table.insert(cframes, CFrame.new((streakPosition(streak))))
	end
	Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	-- Al volver al inicio se borra su estela: si no, cruzaría toda la zona de regreso.
	for _, streak in restarted do
		streak.trail:Clear()
	end
end

local function turnFans(deltaTime: number)
	for part, fan in fans do
		fan.angle = (fan.angle + fan.speed * power * deltaTime) % (2 * math.pi)
		local turn = CFrame.fromAxisAngle(fan.axis, fan.angle)
		part.CFrame = CFrame.new(fan.base.Position) * turn * fan.base.Rotation
	end
end

-- Personaje al que el viento puede llevarse ahora y la zona en la que está; nil si no hay.
local function findRider(): (BasePart?, Humanoid?, WindRules.Zone?)
	local root, humanoid = LocalPush.getRoot()
	if not root or not humanoid or humanoid.FloorMaterial ~= Enum.Material.Air then
		return nil, nil, nil
	end
	if not TransportRules.canUse(Players.LocalPlayer:GetAttribute(Attributes.STATE)) then
		return nil, nil, nil
	end
	-- La tirolesa y los lanzadores mandan sobre el viento.
	if root:FindFirstChild("ZiplineRide") or root:FindFirstChild("LocalPush") then
		return nil, nil, nil
	end
	for _, zone in zones do
		if WindRules.contains(zone, root.Position) then
			return root, humanoid, zone
		end
	end
	return nil, nil, nil
end

-- ÚNICO final del vuelo: sales con la velocidad que llevabas.
local function stopFlight()
	if flight then
		flight.attachment:Destroy()
		flight = nil
	end
end

local function startFlight(root: BasePart): Flight
	local attachment = Instance.new("Attachment")
	attachment.Name = "WindFlight"
	local linear = Instance.new("LinearVelocity")
	linear.Attachment0 = attachment
	linear.RelativeTo = Enum.ActuatorRelativeTo.World
	linear.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linear.MaxForce = MAX_FORCE
	linear.VectorVelocity = root.AssemblyLinearVelocity
	linear.Parent = attachment -- al borrar el Attachment se va todo junto
	attachment.Parent = root
	return { attachment = attachment, linear = linear, velocity = root.AssemblyLinearVelocity }
end

-- Si TU personaje va por el aire dentro de una zona, el viento se lo lleva.
local function carry(deltaTime: number)
	local root, humanoid, zone = findRider()
	if not root or not humanoid or not zone then
		stopFlight()
		return
	end
	if flight and flight.attachment.Parent ~= root then
		stopFlight() -- reapareciste: es otro personaje
	end
	local current = flight or startFlight(root)
	flight = current
	current.velocity =
		WindRules.velocity(zone, root.Position, current.velocity, humanoid.MoveDirection, deltaTime)
	current.linear.VectorVelocity = current.velocity
end

-- El viento solo lo oye quien está en el mapa, no quien espera en el lobby.
local function updateSound()
	local sound = windSound
	if not sound then
		return
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local isInMap = root ~= nil and root:IsA("BasePart") and root.Position.Z < Config.LOBBY_MIN_Z
	sound.Volume = if isInMap then WIND_VOLUME * power else 0
	if (power > 0) ~= sound.IsPlaying then
		if power > 0 then
			sound:Play()
		else
			sound:Stop()
		end
	end
end

local function step(deltaTime: number)
	-- Casi siempre no hay viento: no gastar en cada cuadro.
	if power == 0 and ReplicatedStorage:GetAttribute(Attributes.MAP_EVENT) ~= "Wind" then
		return
	end
	local state = MapEventState.get()
	power = WindRules.spin(power, WindRules.targetPower(state.kind, state.stage), deltaTime)
	local blowing = state.kind == "Wind" and state.stage == "Active"
	setStreaks(blowing)
	turnFans(deltaTime)
	updateSound()
	if blowing then
		moveStreaks(deltaTime)
		carry(deltaTime)
	else
		stopFlight()
	end
end

function WindController.Init()
	if WIND_SOUND ~= "" then
		local sound = Instance.new("Sound")
		sound.Name = "Wind"
		sound.SoundId = WIND_SOUND
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		windSound = sound
	end
end

function WindController.Start()
	Pieces.watch(Pieces.TAGS.WIND_FAN, function(instance: Instance)
		if instance:IsA("BasePart") and not fans[instance] then
			local axis = Pieces.vector(instance, "Axis", Vector3.yAxis)
			fans[instance] = {
				base = instance.CFrame,
				axis = if axis.Magnitude > 0.001 then axis.Unit else Vector3.yAxis,
				speed = Pieces.number(instance, "Speed", 10),
				angle = 0,
			}
		end
	end, function(instance: Instance)
		local part = instance :: BasePart
		local fan = fans[part]
		if fan then
			fans[part] = nil
			part.CFrame = fan.base -- por si vuelve la misma pieza
		end
	end)
	Pieces.watch(Pieces.TAGS.WIND_ZONE, function(instance: Instance)
		if instance:IsA("BasePart") and not zones[instance] then
			zones[instance] = {
				cframe = instance.CFrame,
				size = instance.Size,
				push = Pieces.vector(instance, "Push", Vector3.zero),
				height = Pieces.number(instance, "Height", instance.Position.Y),
			}
			clearStreaks() -- con viento, el siguiente cuadro las dibuja de nuevo con esta zona
		end
	end, function(instance: Instance)
		if zones[instance :: BasePart] then
			zones[instance :: BasePart] = nil
			clearStreaks()
		end
	end)
	RunService.PreSimulation:Connect(step)
end

return WindController
