--!strict
-- HumanNpcService: dueño de los humanos que andan por el mapa y de los zombies que dan (GDD 12).
-- Un zombie que atrapa a uno lo convierte y se queda con el zombie que salga. Un humano que lo
-- rescata lo carga hasta el refugio (en Estampida, hasta una zona segura) y gana lo mismo.
-- Todo se decide aquí: el cliente no manda nada nuevo, solo los botones de agarrar y rescatar,
-- que GrabService y RescueService pasan aquí cuando no hay un jugador al alcance.
-- Atrapar o rescatar a un JUGADOR da lo mismo, con el mismo tope por ronda (RoundStatsService avisa).
-- La velocidad de estos muñecos es de este servicio; la de los jugadores, de MovementService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Collectibles = require(ReplicatedStorage.Shared.Collectibles)
local Config = require(ReplicatedStorage.Shared.Config)
local GrabRules = require(ReplicatedStorage.Shared.GrabRules)
local HumanNpcRules = require(ReplicatedStorage.Shared.HumanNpcRules)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Trove = require(ReplicatedStorage.Packages.Trove)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local HumanDolls = require(script.Parent.Parent.HumanDolls)
local Net = require(script.Parent.Parent.Net)
local NpcWalker = require(script.Parent.Parent.NpcWalker)
local DataService = require(script.Parent.DataService)
local GrabService = require(script.Parent.GrabService)
local InfectionService = require(script.Parent.InfectionService)
local MapService = require(script.Parent.MapService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local RescueService = require(script.Parent.RescueService)
local RoundStatsService = require(script.Parent.RoundStatsService)
local StampedeService = require(script.Parent.StampedeService)

type TroveObject = typeof(Trove.new())

-- Un humano cargado: quién lo lleva, a dónde y lo que hay que limpiar al soltarlo.
type Carry = { player: Player, refuge: Vector3?, trove: TroveObject }
type Npc = {
	doll: HumanDolls.Doll,
	walker: NpcWalker.Walker,
	tracks: { [HumanDolls.PoseName]: AnimationTrack },
	pose: HumanDolls.PoseName?,
	trove: TroveObject,
	carry: Carry?,
	planAt: number, -- cuándo vuelve a decidir a dónde ir (os.clock)
	stuck: number, -- veces seguidas que se atoró
}

local CARRY_OFFSET = CFrame.new(0, 1.3, 1.3) -- de caballito en la espalda
local WANDER_PAUSE_MIN = 1 -- descanso entre paseos (segundos)
local WANDER_PAUSE_MAX = 4
local WANDER_TRIES = 3 -- puntos que se prueban en cada paseo
local FLEE_TRIES = 4 -- direcciones que se prueban al huir
local PRIZE_SIDE = 5 -- a qué distancia de ti sale el zombie que ganas con un jugador (studs)
local SPAWN_GAP = 14 -- separación entre humanos al aparecer (studs)
local GROUND_UP = 4 -- desde qué altura se busca el piso (studs)
local GROUND_DOWN = 16
local ABOVE_FALL = 3 -- caminan al menos a esta altura sobre la caída del mapa (studs)
local NO_MAP_FALL_Y = -30 -- caída en mapas que no dicen su FallY

local rng = Random.new()
local npcs: { Npc } = {}
local roundTrove: TroveObject = Trove.new()
local running = false
local nextSpawnAt = 0
local folder: Folder? = nil
local refugeFolder: Folder? = nil

local HumanNpcService = {}

local function newFolder(name: string): Folder
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = Workspace
	return created
end

local function groundBelow(position: Vector3): Vector3?
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	if folder then
		table.insert(ignore, folder)
	end
	return CharacterQuery.firstHit(
		position + Vector3.new(0, GROUND_UP, 0),
		Vector3.new(0, -GROUND_UP - GROUND_DOWN, 0),
		ignore
	)
end

local function zombiePositions(): { Vector3 }
	local positions: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		if InfectionService.getRol(player) == "Zombie" then
			local parts = CharacterQuery.getAlive(player)
			if parts then
				table.insert(positions, parts.root.Position)
			end
		end
	end
	return positions
end

-- Un punto de aparición lejos de zombies, de otros humanos y de las zonas seguras.
local function pickSpawn(threats: { Vector3 }, except: Npc?): CFrame
	return MapService.getSpawnCFrame(nil, function(position: Vector3): boolean
		if StampedeService.isInAnyZone(position) then
			return true
		end
		for _, threat in threats do
			if (threat - position).Magnitude < Config.NPC_SCARE_DISTANCE then
				return true
			end
		end
		for _, npc in npcs do
			if npc ~= except and (npc.doll.root.Position - position).Magnitude < SPAWN_GAP then
				return true
			end
		end
		return false
	end)
end

local function setPose(npc: Npc, pose: HumanDolls.PoseName)
	if npc.pose == pose then
		return
	end
	local old = if npc.pose then npc.tracks[npc.pose] else nil
	if old then
		old:Stop(0.15)
	end
	npc.pose = pose
	local track = npc.tracks[pose]
	if track then
		track:Play(0.15)
	end
end

local function spawnNpc(threats: { Vector3 })
	local doll = HumanDolls.create(rng)
	if not doll or not folder then
		return
	end
	local trove = Trove.new()
	trove:Add(doll.model)
	doll.model:PivotTo(pickSpawn(threats))
	doll.model:SetAttribute(Attributes.NPC_FREE, true)
	doll.model.Parent = folder
	doll.root:SetNetworkOwner(nil) -- lo mueve el servidor: ningún cliente puede empujarlo a su gusto
	table.insert(npcs, {
		doll = doll,
		walker = NpcWalker.new(doll.humanoid, doll.root),
		tracks = HumanDolls.loadPoses(doll),
		pose = nil,
		trove = trove,
		carry = nil,
		planAt = 0,
		stuck = 0,
	})
end

-- Suelta al humano. `keep` = false cuando de todos modos va a desaparecer.
local function endCarry(npc: Npc, keep: boolean)
	local carry = npc.carry
	if not carry then
		return
	end
	npc.carry = nil
	carry.trove:Destroy()
	carry.player:SetAttribute(Attributes.CARRYING, nil)
	if keep and npc.doll.root.Parent ~= nil then
		npc.doll.root:SetNetworkOwner(nil)
		npc.doll.model:SetAttribute(Attributes.NPC_FREE, true)
		npc.planAt = 0
	end
end

local function removeNpc(npc: Npc)
	local index = table.find(npcs, npc)
	if index then
		table.remove(npcs, index)
	end
	endCarry(npc, false)
	NpcWalker.stop(npc.walker)
	npc.trove:Destroy()
	nextSpawnAt = os.clock() + Config.NPC_RESPAWN_TIME
end

-- Zombies que le pueden salir a este jugador: con modelo en el lugar y, si son de prueba, solo
-- al dueño y a sus amigos.
local function availableFor(player: Player): { string }
	local ids: { string } = {}
	for _, id in Collectibles.ORDER do
		local info = Collectibles.LIST[id]
		local allowed = not info.friendsOnly
			or player:GetAttribute(Attributes.FRIEND_ACCESS) == true
		if allowed and HumanDolls.hasZombie(id) then
			table.insert(ids, id)
		end
	end
	return ids
end

-- Enseña el zombie que salió, a la vista de todos, y lo quita después.
local function reveal(player: Player, id: string, copies: number, position: Vector3)
	local model =
		HumanDolls.zombie(id, groundBelow(position) or position, Collectibles.level(copies), player)
	if not model then
		return
	end
	roundTrove:Add(model)
	model.Parent = folder
	task.delay(Config.NPC_REVEAL_TIME, function()
		if model.Parent ~= nil then
			roundTrove:Remove(model)
		end
	end)
end

-- ÚNICO lugar que da un premio. Cuenta para el tope de la ronda aunque no haya zombies que dar.
local function award(player: Player, position: Vector3)
	local taken = player:GetAttribute(Attributes.NPC_PRIZES)
	player:SetAttribute(Attributes.NPC_PRIZES, (if typeof(taken) == "number" then taken else 0) + 1)
	local id = Collectibles.pick(availableFor(player), rng:NextNumber())
	if not id then
		DataService.addCoins(player, Config.INFECT_COINS, "Humano del mapa")
		return
	end
	local copies = DataService.addZombie(player, id)
	if not copies then
		return -- sus datos no cargaron: DataService ya avisó
	end
	reveal(player, id, copies, position)
	Net.fireClient(RemoteNames.ZOMBIE_WON, player, id, copies)
end

local function canTake(player: Player): boolean
	return running
		and HumanNpcRules.canTake(
			player:GetAttribute(Attributes.NPC_PRIZES),
			Config.NPC_PRIZES_PER_ROUND
		)
end

-- Atrapó o rescató a un jugador: el zombie sale a su lado.
local function onPlayerTaken(player: Player)
	local parts = CharacterQuery.getAlive(player)
	if Config.COLLECTIBLES_ENABLED and parts and canTake(player) then
		award(player, parts.root.Position + parts.root.CFrame.RightVector * PRIZE_SIDE)
	end
end

-- El humano libre más cercano a `position`, sin pared en medio.
local function nearestFree(position: Vector3, distance: number): Npc?
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	if folder then
		table.insert(ignore, folder)
	end
	local free: { Npc } = {}
	local candidates: { GrabRules.Candidate } = {}
	for _, npc in npcs do
		local target = npc.doll.root.Position
		if npc.carry == nil and not CharacterQuery.isBlocked(position, target, ignore) then
			table.insert(free, npc)
			table.insert(candidates, { id = #free, position = target })
		end
	end
	local index = GrabRules.nearestInRange(position, candidates, distance)
	return if index then free[index] else nil
end

-- El zombie atrapa a un humano del mapa. GrabService ya revisó rol, estado, espera y zona segura.
local function tryCatch(zombie: Player, position: Vector3): boolean
	if not canTake(zombie) then
		return false
	end
	local npc = nearestFree(position, Config.GRAB_DISTANCE)
	if not npc then
		return false
	end
	local where = npc.doll.root.Position
	removeNpc(npc)
	award(zombie, where)
	return true
end

-- El humano se lleva a cuestas a uno. RescueService ya revisó rol y estado.
local function tryRescue(rescuer: Player, position: Vector3): boolean
	if not canTake(rescuer) or rescuer:GetAttribute(Attributes.CARRYING) then
		return false
	end
	local parts = CharacterQuery.getAlive(rescuer)
	local npc = nearestFree(position, Config.RESCUE_DISTANCE + Config.RESCUE_DISTANCE_MARGIN)
	if not parts or not npc then
		return false
	end
	local doll = npc.doll
	local trove = Trove.new()
	NpcWalker.stop(npc.walker)
	npc.stuck = 0
	doll.model:SetAttribute(Attributes.NPC_FREE, false)

	-- No pesa ni choca mientras lo cargan; al soltarlo vuelve a como estaba.
	doll.humanoid.EvaluateStateMachine = false
	for _, part in doll.model:GetDescendants() do
		if part:IsA("BasePart") then
			local collides, massless = part.CanCollide, part.Massless
			part.CanCollide = false
			part.Massless = true
			trove:Add(function()
				part.CanCollide = collides
				part.Massless = massless
			end)
		end
	end
	doll.sign.Enabled = false -- ya lo rescataron
	trove:Add(function()
		doll.humanoid.EvaluateStateMachine = true
		doll.sign.Enabled = true
	end)
	doll.root:SetNetworkOwnershipAuto()
	doll.root.CFrame = parts.root.CFrame * CARRY_OFFSET
	local weld = Instance.new("WeldConstraint")
	weld.Name = "CarryWeld"
	weld.Part0 = parts.root
	weld.Part1 = doll.root
	trove:Add(weld)
	weld.Parent = doll.root
	parts.root:SetNetworkOwner(rescuer) -- que quien carga siga moviéndose sin retraso

	-- En Estampida se entrega en las zonas seguras; en Infección aparece un refugio lejos.
	local refuge: Vector3? = nil
	if not StampedeService.isPlaying() then
		local spot = MapService.getSpawnCFrame(nil, function(point: Vector3): boolean
			return (point - position).Magnitude < Config.REFUGE_MIN_DISTANCE
		end).Position
		local ground = groundBelow(spot) or spot
		local model = HumanDolls.refuge(ground)
		model.Name = `Refuge{rescuer.UserId}`
		trove:Add(model)
		model.Parent = refugeFolder
		refuge = ground
	end
	npc.carry = { player = rescuer, refuge = refuge, trove = trove }
	rescuer:SetAttribute(Attributes.CARRYING, true)
	setPose(npc, "Carried")
	return true
end

-- Revisa a quien carga: si lo atrapan, muere o cambia de bando, lo suelta; si llegó, gana.
local function stepCarry(npc: Npc, carry: Carry)
	local player = carry.player
	local parts = CharacterQuery.getAlive(player)
	if
		player.Parent ~= Players
		or not parts
		or InfectionService.getRol(player) ~= "Humano"
		or PlayerStateService.get(player) == "Atrapado"
	then
		endCarry(npc, true)
		return
	end
	local position = parts.root.Position
	local refuge = carry.refuge
	local arrived = false
	if refuge then
		local offset = position - refuge
		arrived = Vector3.new(offset.X, 0, offset.Z).Magnitude <= Config.REFUGE_RADIUS
			and math.abs(offset.Y) <= GROUND_DOWN
	else
		arrived = StampedeService.isInAnyZone(position)
	end
	if arrived then
		removeNpc(npc)
		award(player, refuge or position + parts.root.CFrame.LookVector * 6)
	end
end

-- Puntos a donde pasear: al azar alrededor, y solo donde hay piso.
local function wanderPoints(from: Vector3, lowestY: number): { Vector3 }
	local points: { Vector3 } = {}
	for _ = 1, WANDER_TRIES do
		local angle = rng:NextNumber(0, 2 * math.pi)
		local distance = rng:NextNumber(0.4, 1) * Config.NPC_WANDER_DISTANCE
		local ground = groundBelow(
			from + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
		)
		if ground and ground.Y >= lowestY then
			table.insert(points, ground)
		end
	end
	return points
end

local function relocate(npc: Npc, threats: { Vector3 })
	NpcWalker.stop(npc.walker)
	npc.stuck = 0
	npc.walker.failures = 0
	npc.planAt = 0
	npc.doll.root.AssemblyLinearVelocity = Vector3.zero
	npc.doll.model:PivotTo(pickSpawn(threats, npc))
end

local function stepFree(npc: Npc, threats: { Vector3 }, fallY: number, now: number)
	local root = npc.doll.root
	local position = root.Position
	if position.Y < fallY then
		relocate(npc, threats)
		return
	end
	local lowestY = fallY + ABOVE_FALL
	local threat: Vector3? = nil
	local nearest = Config.NPC_SCARE_DISTANCE
	for _, zombie in threats do
		local distance = (zombie - position).Magnitude
		if distance < nearest then
			threat = zombie
			nearest = distance
		end
	end

	if not threat and npc.walker.failures > 0 and not npc.walker.computing then
		-- Está en un rincón sin salida: prueba otra vez ya y, si no hay modo, se cambia de lugar.
		if npc.walker.failures >= Config.NPC_STUCK_MAX then
			relocate(npc, threats)
			return
		end
		npc.planAt = 0
	end

	npc.doll.humanoid.WalkSpeed = if threat then Config.NPC_FLEE_SPEED else Config.NPC_WALK_SPEED
	if now >= npc.planAt then
		if threat then
			local points: { Vector3 } = {}
			for _, point in HumanNpcRules.fleePoints(position, threat, Config.NPC_FLEE_DISTANCE) do
				local ground = groundBelow(point)
				if ground and ground.Y >= lowestY and #points < FLEE_TRIES then
					table.insert(points, ground)
				end
			end
			NpcWalker.goTo(npc.walker, points, lowestY)
			npc.planAt = now + Config.NPC_FLEE_REPLAN
		elseif not NpcWalker.isMoving(npc.walker) then
			NpcWalker.goTo(npc.walker, wanderPoints(position, lowestY), lowestY)
			npc.planAt = now + rng:NextNumber(WANDER_PAUSE_MIN, WANDER_PAUSE_MAX)
		end
	elseif threat and not NpcWalker.isMoving(npc.walker) then
		-- Estaba descansando: al ver un zombie no espera a que acabe su pausa.
		npc.planAt = math.min(npc.planAt, now + Config.NPC_TICK)
	end

	local status = NpcWalker.step(npc.walker, now)
	if status == "Stuck" then
		npc.stuck += 1
		npc.planAt = 0
		if npc.stuck >= Config.NPC_STUCK_MAX and not threat then
			relocate(npc, threats)
		end
	elseif status == "Idle" then
		npc.stuck = 0
	end
	setPose(npc, if status == "Moving" then "Run" else "Idle")
	local track = npc.tracks.Run
	if track and status == "Moving" then
		track:AdjustSpeed(npc.doll.humanoid.WalkSpeed / Config.HUMAN_WALK_SPEED)
	end
end

local function step()
	local now = os.clock()
	local threats = zombiePositions()
	local mapa = Workspace:FindFirstChild("Mapa")
	local mapFall = if mapa then mapa:GetAttribute("FallY") else nil
	local fallY = if typeof(mapFall) == "number" then mapFall else NO_MAP_FALL_Y
	for _, npc in table.clone(npcs) do
		if npc.doll.root.Parent == nil or npc.doll.humanoid.Health <= 0 then
			removeNpc(npc) -- cayó al vacío y Roblox lo borró
		elseif npc.carry then
			stepCarry(npc, npc.carry)
		else
			stepFree(npc, threats, fallY, now)
		end
	end
	local wanted = HumanNpcRules.count(
		#Players:GetPlayers(),
		Config.NPC_BASE_COUNT,
		Config.NPC_PLAYERS_PER_EXTRA,
		Config.NPC_MAX_COUNT
	)
	if #npcs < wanted and now >= nextSpawnAt then
		spawnNpc(threats)
	end
end

-- Quita a todos los humanos del mapa. Se puede llamar varias veces.
function HumanNpcService.endRound()
	running = false
	for _, npc in table.clone(npcs) do
		removeNpc(npc)
	end
	roundTrove:Clean()
end

-- Empieza a sacar humanos. La llama RoundService cuando los jugadores ya están en el mapa.
function HumanNpcService.startRound()
	HumanNpcService.endRound()
	if not Config.COLLECTIBLES_ENABLED then
		return
	end
	for _, player in Players:GetPlayers() do
		player:SetAttribute(Attributes.NPC_PRIZES, 0)
	end
	running = true
	nextSpawnAt = 0
	roundTrove:Add(task.spawn(function()
		while running do
			local ok, err = pcall(step)
			if not ok then
				warn("[HumanNpcService] falló un paso:", err)
			end
			task.wait(Config.NPC_TICK)
		end
	end))
end

-- Solo para pruebas: qué hace cada uno.
function HumanNpcService.describe(): string
	local lines: { string } = {}
	for index, npc in npcs do
		local position = npc.doll.root.Position
		local doing = if npc.carry then `con {npc.carry.player.Name}` else tostring(npc.pose)
		table.insert(
			lines,
			`{index}: {math.round(position.X)},{math.round(position.Y)},{math.round(position.Z)} {doing}`
		)
	end
	return if #lines > 0 then table.concat(lines, "\n") else "sin humanos en el mapa"
end

function HumanNpcService.OnPlayerRemoving(player: Player)
	for _, npc in table.clone(npcs) do
		if npc.carry and npc.carry.player == player then
			endCarry(npc, true)
		end
	end
end

function HumanNpcService.Init()
	folder = newFolder(Config.NPC_FOLDER)
	refugeFolder = newFolder(Config.REFUGE_FOLDER)
	GrabService.setNpcGrabber(tryCatch)
	RescueService.setNpcRescuer(tryRescue)
	RoundStatsService.setPrizeGiver(onPlayerTaken)
end

function HumanNpcService.Start()
	-- Sumidero: el cliente no tiene nada que decir por este remote.
	Net.on(RemoteNames.ZOMBIE_WON, Config.NET_MAX_PER_SECOND, function() end)
	task.spawn(HumanDolls.load)
end

return HumanNpcService
