--!strict
-- BuffService: dueño de los power-ups de la ronda de Infección (más emoción).
-- Solo el servidor decide cuándo aparecen, en qué punto y quién los toma; el cliente
-- ve la bola y recibe un aviso con BuffTaken. La toma se valida por distancia al centro
-- de la parte (sin eventos de contacto, que un tramposo podría fingir) y, si hay varios en
-- rango, gana el más cercano. El buff se quita ANTES de aplicar el efecto: nunca lo toman dos.
-- Efectos: Rayo (Energy) llena la energía de correr, Recarga (Recharge) deja lista la
-- habilidad, Burbuja (Shield) evita el agarre (GrabService lee ShieldUntil) y Olfato (Scent)
-- marca al humano más cercano. Este módulo es el ÚNICO que escribe ShieldUntil y ScentTarget.
-- En el lobby hay pedestales (etiqueta BuffPractice) para probarlos sin estar en la ronda.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local BuffRules = require(ReplicatedStorage.Shared.BuffRules)
local Config = require(ReplicatedStorage.Shared.Config)
local GrabRules = require(ReplicatedStorage.Shared.GrabRules)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local Trove = require(ReplicatedStorage.Packages.Trove)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local Net = require(script.Parent.Parent.Net)
local InfectionService = require(script.Parent.InfectionService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local SkillService = require(script.Parent.SkillService)
local SprintService = require(script.Parent.SprintService)

type TroveObject = typeof(Trove.new())

-- Un pedestal de práctica: su power-up (nil si ya lo tomaron) y cuándo vuelve.
type PracticePad = { part: BasePart?, readyAt: number }

type ActiveBuff = {
	id: BuffRules.BuffId,
	part: BasePart,
	spot: BasePart,
}

local rng = Random.new()
local active: { ActiveBuff } = {}
local roundThread: thread? = nil
local nextSpawnAt = 0

local practicePads: { [BasePart]: PracticePad } = {}
local troves: { [Player]: TroveObject } = {}
-- Cada efecto nuevo o limpieza suma 1: un vencimiento viejo no borra un efecto nuevo.
local shieldToken: { [Player]: number } = {}
local scentToken: { [Player]: number } = {}

-- Único lugar que escribe ShieldUntil (hora de GetServerTimeNow, o nil sin burbuja).
local function setShieldUntil(player: Player, value: number?)
	player:SetAttribute(Attributes.SHIELD_UNTIL, value)
end

-- Único lugar que escribe ScentTarget (UserId del marcado, o nil sin olfato).
local function setScentTarget(player: Player, userId: number?)
	player:SetAttribute(Attributes.SCENT_TARGET, userId)
end

local function bump(tokens: { [Player]: number }, player: Player): number
	local token = (tokens[player] or 0) + 1
	tokens[player] = token
	return token
end

local function useShield(player: Player)
	local token = bump(shieldToken, player)
	setShieldUntil(player, Workspace:GetServerTimeNow() + Config.SHIELD_TIME)
	task.delay(Config.SHIELD_TIME, function()
		if shieldToken[player] == token then
			setShieldUntil(player, nil)
		end
	end)
end

-- A quién marca el olfato: al zombie, el humano libre más cercano. Fuera de la ronda
-- (práctica), el jugador sin bando más cercano y, si está solo, él mismo.
local function findScentTarget(player: Player): Player?
	local parts = CharacterQuery.getAlive(player)
	if not parts then
		return nil
	end
	local wanted = if InfectionService.getRol(player) == nil then nil else "Humano"
	local others: { Player } = {}
	local candidates: { GrabRules.Candidate } = {}
	for _, other in Players:GetPlayers() do
		if
			other ~= player
			and InfectionService.getRol(other) == wanted
			and PlayerStateService.get(other) == "Libre"
		then
			local otherParts = CharacterQuery.getAlive(other)
			if otherParts then
				table.insert(others, other)
				table.insert(candidates, { id = #others, position = otherParts.root.Position })
			end
		end
	end
	local id = GrabRules.nearestInRange(parts.root.Position, candidates, math.huge)
	if id then
		return others[id]
	end
	return if wanted == nil then player else nil
end

local function useScent(player: Player)
	local target = findScentTarget(player)
	if not target then
		return
	end
	local token = bump(scentToken, player)
	setScentTarget(player, target.UserId)
	task.delay(Config.SCENT_TIME, function()
		if scentToken[player] == token then
			setScentTarget(player, nil)
		end
	end)
end

-- Quita el olfato de todos los que tenían marcado a este jugador.
local function forgetTarget(target: Player)
	for _, other in Players:GetPlayers() do
		if other:GetAttribute(Attributes.SCENT_TARGET) == target.UserId then
			bump(scentToken, other)
			setScentTarget(other, nil)
		end
	end
end

-- Sin burbuja, sin olfato y sin que nadie lo tenga marcado.
local function clearEffects(player: Player)
	bump(shieldToken, player)
	bump(scentToken, player)
	setShieldUntil(player, nil)
	setScentTarget(player, nil)
	forgetTarget(player)
end

-- Qué hace cada power-up al tomarlo.
local EFFECTS: { [BuffRules.BuffId]: (player: Player) -> () } = {
	Energy = SprintService.topUp,
	Recharge = SkillService.resetCooldown,
	Shield = useShield,
	Scent = useScent,
}

local BuffService = {}

-- Puntos del mapa marcados con la etiqueta BUFF_SPAWN_TAG. Se leen en cada intento
-- porque el equipo puede agregar o quitar puntos en Studio mientras se prueba.
local function getSpots(): { BasePart }
	local spots: { BasePart } = {}
	for _, instance in CollectionService:GetTagged(Config.BUFF_SPAWN_TAG) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(Workspace) then
			table.insert(spots, instance)
		end
	end
	return spots
end

-- La parte es invisible: cada cliente dibuja la esfera (BuffController).
local function createPart(id: BuffRules.BuffId, position: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = id
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(2, 2, 2)
	part.Position = position
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part:SetAttribute(Attributes.BUFF_ID, id)
	part.Parent = Workspace:FindFirstChild(Config.BUFF_FOLDER) or Workspace
	return part
end

-- Intenta crear un power-up: si ya hay BUFF_MAX_ACTIVE o no hay punto libre, nil.
-- `forcedId` (solo pruebas en Studio) elige el tipo; sin él, se sortea.
local function trySpawn(forcedId: BuffRules.BuffId?): BuffRules.BuffId?
	if #active >= Config.BUFF_MAX_ACTIVE then
		return nil
	end
	local spots = getSpots()
	local occupied: { [number]: boolean } = {}
	for _, buff in active do
		for i, spot in spots do
			if buff.spot == spot then
				occupied[i] = true
			end
		end
	end
	local index = BuffRules.pickFreeSpot(#spots, occupied, rng:NextNumber())
	if index == nil then
		return nil
	end
	local id = forcedId or BuffRules.pickKind(Config.BUFF_ORDER, rng:NextNumber())
	if not id then
		return nil
	end

	table.insert(
		active,
		{ id = id, part = createPart(id, spots[index].Position), spot = spots[index] }
	)
	return id
end

-- Aplica el efecto y avisa a quien lo tomó.
local function applyBuff(player: Player, id: BuffRules.BuffId)
	local ok, problem = pcall(EFFECTS[id], player)
	if not ok then
		warn(`[BuffService] falló {id} de {player.Name}: {tostring(problem)}`)
	end
	Net.fireClient(RemoteNames.BUFF_TAKEN, player, id)
	if RunService:IsStudio() then
		print(`[BuffService] {player.Name} toma {id}`)
	end
end

-- Quita el power-up ANTES de aplicar el efecto: así nunca lo toman dos.
local function take(player: Player, buff: ActiveBuff)
	local index = table.find(active, buff)
	if index then
		table.remove(active, index)
	end
	buff.part:Destroy()
	applyBuff(player, buff.id)
end

-- Por cada power-up (sobre una copia: `take` quita de `active`), el jugador más
-- cercano que pueda tomarlo se lo lleva.
local function checkPickups()
	for _, buff in table.clone(active) do
		local taker: Player? = nil
		local best = math.huge
		for _, player in Players:GetPlayers() do
			local parts = CharacterQuery.getAlive(player)
			if not parts then
				continue
			end
			local distance = (parts.root.Position - buff.part.Position).Magnitude
			if
				distance < best
				and BuffRules.canPickUp({
					alive = true,
					state = PlayerStateService.get(player),
					rol = InfectionService.getRol(player),
					distance = distance,
					maxDistance = Config.BUFF_PICKUP_DISTANCE,
				}, Config.BUFFS[buff.id])
			then
				taker = player
				best = distance
			end
		end
		if taker then
			take(taker, buff)
		end
	end
end

-- Cada vuelta del hilo de la ronda: crea si toca y revisa quién toma.
local function tick()
	if os.clock() >= nextSpawnAt then
		trySpawn()
		nextSpawnAt = os.clock() + Config.BUFF_SPAWN_INTERVAL
	end
	checkPickups()
end

-- Hilo de la ronda: un solo hilo, no cede (cada error se avisa y se sigue).
local function loop()
	while true do
		task.wait(Config.BUFF_PICKUP_TICK)
		local ok, problem = pcall(tick)
		if not ok then
			warn(`[BuffService] falló el tick: {tostring(problem)}`)
		end
	end
end

-- El jugador sin bando más cercano a un pedestal, si alguno está a su alcance.
local function findPracticeTaker(position: Vector3): Player?
	local taker: Player? = nil
	local best = math.huge
	for _, player in Players:GetPlayers() do
		local parts = CharacterQuery.getAlive(player)
		if parts then
			local distance = (parts.root.Position - position).Magnitude
			if
				distance < best
				and BuffRules.canPractice({
					alive = true,
					state = PlayerStateService.get(player),
					rol = InfectionService.getRol(player),
					distance = distance,
					maxDistance = Config.BUFF_PRACTICE_DISTANCE,
				})
			then
				taker = player
				best = distance
			end
		end
	end
	return taker
end

-- Pedestales del lobby: repone el power-up que falte y revisa quién lo prueba.
-- No cuentan para BUFF_MAX_ACTIVE ni se borran al terminar la ronda.
local function practiceTick()
	for _, spot in CollectionService:GetTagged(Config.BUFF_PRACTICE_TAG) do
		local id = spot:GetAttribute(Attributes.BUFF_ID)
		if
			not spot:IsA("BasePart")
			or not spot:IsDescendantOf(Workspace)
			or not BuffRules.isBuffId(id, Config.BUFFS)
		then
			continue
		end
		local pad = practicePads[spot]
		if not pad then
			pad = { part = nil, readyAt = 0 }
			practicePads[spot] = pad
		end
		local part = pad.part
		if not part then
			if os.clock() >= pad.readyAt then
				pad.part = createPart(id :: BuffRules.BuffId, spot.Position)
			end
			continue
		end
		local taker = findPracticeTaker(spot.Position)
		if taker then
			pad.part = nil
			pad.readyAt = os.clock() + Config.BUFF_PRACTICE_DELAY
			part:Destroy()
			applyBuff(taker, id :: BuffRules.BuffId)
		end
	end
end

-- Hilo de la práctica: dura toda la vida del servidor.
local function practiceLoop()
	while true do
		task.wait(Config.BUFF_PICKUP_TICK)
		local ok, problem = pcall(practiceTick)
		if not ok then
			warn(`[BuffService] falló la práctica: {tostring(problem)}`)
			task.wait(1) -- para no llenar la consola si se repite
		end
	end
end

-- Cancela el hilo de la ronda, borra los power-ups activos y quita sus efectos.
local function clearAll()
	if roundThread then
		task.cancel(roundThread)
		roundThread = nil
	end
	for _, buff in active do
		buff.part:Destroy()
	end
	table.clear(active)
	for _, player in Players:GetPlayers() do
		clearEffects(player)
	end
end

-- Empieza una ronda: limpia lo anterior, fija el primer intento y lanza el hilo.
local function startRound()
	clearAll()
	nextSpawnAt = os.clock() + Config.BUFF_FIRST_DELAY
	roundThread = task.spawn(loop)
end

-- Al cambiar la fase o el modo se revisa si hay que arrancar o limpiar.
local function refresh()
	local phase = ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?
	local mode = ReplicatedStorage:GetAttribute(Attributes.MODE) :: string?
	if BuffRules.isActivePhase(phase, mode) and roundThread == nil then
		startRound()
	elseif not BuffRules.isActivePhase(phase, mode) and roundThread ~= nil then
		clearAll()
	end
end

-- Solo pruebas (DevCommands): crea un power-up ya, sin esperar al intervalo.
-- Devuelve el id creado, o nil si no hay ronda activa, el id no vale o no hay punto libre.
function BuffService.forceSpawn(id: unknown): BuffRules.BuffId?
	if not BuffService.isRunning() then
		return nil
	end
	if id ~= nil and not BuffRules.isBuffId(id, Config.BUFFS) then
		return nil
	end
	return trySpawn(id :: BuffRules.BuffId?)
end

-- Solo pruebas (DevCommands): aplica el efecto sin distancia ni esfera.
function BuffService.give(player: Player, id: unknown): boolean
	if player.Parent ~= Players or not BuffRules.isBuffId(id, Config.BUFFS) then
		return false
	end
	local buffId = id :: BuffRules.BuffId
	if not BuffRules.canTake(Config.BUFFS[buffId], InfectionService.getRol(player)) then
		return false
	end
	applyBuff(player, buffId)
	return true
end

function BuffService.isRunning(): boolean
	return roundThread ~= nil
end

function BuffService.Init()
	-- Carpeta de los power-ups activos (se crea aquí, una sola vez).
	if not Workspace:FindFirstChild(Config.BUFF_FOLDER) then
		local folder = Instance.new("Folder")
		folder.Name = Config.BUFF_FOLDER
		folder.Parent = Workspace
	end
end

function BuffService.Start()
	-- BuffTaken solo va del servidor al cliente: si un cliente lo dispara, se ignora.
	Net.on(RemoteNames.BUFF_TAKEN, Config.NET_MAX_PER_SECOND, function() end)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.MODE):Connect(refresh)
	task.spawn(practiceLoop)
end

function BuffService.OnPlayerAdded(player: Player)
	if troves[player] then
		return
	end
	local trove = Trove.new()
	troves[player] = trove
	-- Al cambiar de bando (convertido, empieza o termina la ronda) se pierden los efectos.
	trove:Connect(player:GetAttributeChangedSignal(Attributes.ROL), function()
		clearEffects(player)
	end)
end

function BuffService.OnPlayerRemoving(player: Player)
	local trove = troves[player]
	troves[player] = nil
	if trove then
		trove:Destroy()
	end
	shieldToken[player] = nil
	scentToken[player] = nil
	forgetTarget(player)
	scentToken[player] = nil -- forgetTarget pudo volver a crearlo
end

return BuffService
