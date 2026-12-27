--!strict
-- NpcWalker: hace caminar a un muñeco con Humanoid por el mapa (módulo de apoyo del servidor).
-- Busca el camino con PathfindingService y lo sigue punto por punto. No sabe del juego: quien lo
-- usa le dice a dónde ir y qué hacer si se atora. Lo usan los humanos del mapa.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Walker = {
	humanoid: Humanoid,
	root: BasePart,
	path: Path,
	waypoints: { PathWaypoint },
	index: number,
	computing: boolean, -- Roblox está buscando el camino (tarda un momento)
	failures: number, -- veces seguidas que no hubo camino a ningún punto
	order: number, -- cambia con cada orden: un camino viejo que llega tarde se ignora
	lastPosition: Vector3,
	lastProgressAt: number,
}
export type Status = "Idle" | "Moving" | "Stuck"

local REACH = 2.5 -- a esta distancia de un punto se pasa al siguiente (studs)
local PROGRESS = 1 -- avance que cuenta como "sí se movió" (studs)

local NpcWalker = {}

function NpcWalker.new(humanoid: Humanoid, root: BasePart): Walker
	return {
		humanoid = humanoid,
		root = root,
		path = PathfindingService:CreatePath({
			AgentRadius = 2,
			AgentHeight = 5,
			AgentCanJump = true,
		}),
		waypoints = {},
		index = 1,
		computing = false,
		failures = 0,
		order = 0,
		lastPosition = root.Position,
		lastProgressAt = os.clock(),
	}
end

-- Se queda quieto y olvida su camino.
function NpcWalker.stop(walker: Walker)
	walker.order += 1
	walker.waypoints = {}
	walker.humanoid:Move(Vector3.zero)
end

local function staysAbove(waypoints: { PathWaypoint }, lowestY: number): boolean
	for _, waypoint in waypoints do
		if waypoint.Position.Y < lowestY then
			return false
		end
	end
	return true
end

function NpcWalker.isMoving(walker: Walker): boolean
	return walker.waypoints[walker.index] ~= nil
end

-- Va al primero de `points` al que se pueda llegar. No espera: el camino se busca aparte y,
-- mientras llega, sigue por el que tenía. Si ya está buscando uno, no hace nada.
-- No usa caminos que bajen de `lowestY` (agua, huecos).
function NpcWalker.goTo(walker: Walker, points: { Vector3 }, lowestY: number)
	if walker.computing then
		return
	end
	walker.computing = true
	walker.order += 1
	local order = walker.order
	task.spawn(function()
		local reached = false
		for _, point in points do
			if walker.root.Parent == nil or walker.order ~= order then
				break
			end
			local ok = pcall(function()
				walker.path:ComputeAsync(walker.root.Position, point)
			end)
			if walker.order ~= order then
				break
			end
			local found = ok and walker.path.Status == Enum.PathStatus.Success
			local waypoints = if found then walker.path:GetWaypoints() else {}
			if found and staysAbove(waypoints, lowestY) then
				reached = true
				walker.waypoints = waypoints
				walker.index = 2 -- el primero es donde ya está
				walker.lastPosition = walker.root.Position
				walker.lastProgressAt = os.clock()
				break
			end
		end
		if walker.order == order then
			walker.failures = if reached then 0 else walker.failures + 1
		end
		walker.computing = false
	end)
end

-- Un paso: avanza al siguiente punto. "Stuck" = lleva rato sin moverse y soltó el camino.
function NpcWalker.step(walker: Walker, now: number): Status
	local position = walker.root.Position
	local target = walker.waypoints[walker.index]
	while target do
		local offset = target.Position - position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude > REACH then
			break
		end
		walker.index += 1
		target = walker.waypoints[walker.index]
	end
	if not target then
		walker.waypoints = {}
		walker.humanoid:Move(Vector3.zero)
		walker.lastPosition = position
		walker.lastProgressAt = now
		return "Idle"
	end
	if (position - walker.lastPosition).Magnitude >= PROGRESS then
		walker.lastPosition = position
		walker.lastProgressAt = now
	elseif now - walker.lastProgressAt > Config.NPC_STUCK_TIME then
		NpcWalker.stop(walker)
		walker.humanoid.Jump = true
		walker.lastProgressAt = now
		return "Stuck"
	end
	if target.Action == Enum.PathWaypointAction.Jump then
		walker.humanoid.Jump = true
	end
	walker.humanoid:MoveTo(target.Position)
	return "Moving"
end

return NpcWalker
