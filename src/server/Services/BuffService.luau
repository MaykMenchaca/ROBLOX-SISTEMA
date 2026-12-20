--!strict
-- BuffService: dueño de los power-ups de la ronda de Infección (más emoción).
-- Solo el servidor decide cuándo aparecen, en qué punto y quién los toma; el cliente
-- ve la bola y recibe un aviso con BuffTaken. La toma se valida por distancia al centro
-- de la parte (sin eventos de contacto, que un tramposo podría fingir) y, si hay varios en
-- rango, gana el más cercano. El buff se quita ANTES de aplicar el efecto: nunca lo toman dos.
-- Los efectos son puros: Rayo (Energy) llena la energía de correr y Recarga (Recharge)
-- deja lista la habilidad. La Task 3 suma Escudo (Shield) y Olfato (Scent).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local BuffRules = require(ReplicatedStorage.Shared.BuffRules)
local Config = require(ReplicatedStorage.Shared.Config)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local Net = require(script.Parent.Parent.Net)
local InfectionService = require(script.Parent.InfectionService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local SkillService = require(script.Parent.SkillService)
local SprintService = require(script.Parent.SprintService)

type ActiveBuff = {
	id: BuffRules.BuffId,
	part: BasePart,
	spot: BasePart,
}

local rng = Random.new()
local active: { ActiveBuff } = {}
local roundThread: thread? = nil
local nextSpawnAt = 0

-- Qué hace cada power-up al tomarlo. La Task 3 suma Shield y Scent.
local EFFECTS: { [BuffRules.BuffId]: (player: Player) -> () } = {
	Energy = SprintService.topUp,
	Recharge = SkillService.resetCooldown,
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

	-- La parte es invisible: cada cliente dibuja la bola con su propio controlador.
	local part = Instance.new("Part")
	part.Name = id
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(2, 2, 2)
	part.Position = spots[index].Position
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part:SetAttribute(Attributes.BUFF_ID, id)
	local folder = Workspace:FindFirstChild(Config.BUFF_FOLDER)
	part.Parent = folder or Workspace

	table.insert(active, { id = id, part = part, spot = spots[index] })
	return id
end

-- Quita el power-up ANTES de aplicar el efecto: así nunca lo toman dos.
local function take(player: Player, buff: ActiveBuff)
	local index = table.find(active, buff)
	if index then
		table.remove(active, index)
	end
	buff.part:Destroy()

	local ok, problem = pcall(EFFECTS[buff.id], player)
	if not ok then
		warn(`[BuffService] falló {buff.id} de {player.Name}: {tostring(problem)}`)
	end
	Net.fireClient(RemoteNames.BUFF_TAKEN, player, buff.id)
	if RunService:IsStudio() then
		print(`[BuffService] {player.Name} toma {buff.id}`)
	end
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

-- Cancela el hilo de la ronda y borra todos los power-ups activos.
local function clearAll()
	if roundThread then
		task.cancel(roundThread)
		roundThread = nil
	end
	for _, buff in active do
		buff.part:Destroy()
	end
	table.clear(active)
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
end

return BuffService
