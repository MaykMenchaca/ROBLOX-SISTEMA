--!strict
-- MapService: dice dónde aparecen los jugadores en la ronda y los lleva ahí.
-- También es el ÚNICO que cambia de mapa: el puesto es Workspace.Mapa y los demás esperan en
-- ServerStorage.Mapas (el cliente no los descarga). RoundService lo llama cuando lo necesita.
-- Si el equipo aún no hizo el mapa, usa un anillo de respaldo alrededor del Baseplate.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local RoundRules = require(ReplicatedStorage.Shared.RoundRules)
local StampedeRules = require(ReplicatedStorage.Shared.StampedeRules)

-- Cuántos puntos al azar se prueban en el anillo de respaldo para elegir el más lejano.
local FALLBACK_CANDIDATES = 8

-- Carpeta donde esperan los mapas que no se están jugando.
local STORAGE_NAME = "Mapas"
local MAP_ID_ATTRIBUTE = "MapId" -- id del catálogo (Maps), lo pone el constructor del mapa
-- Atributo de los mapas con hoyos o agua: mientras están puestos se guarda el piso general
-- del lugar (Workspace.Baseplate), que si no los rellena.
local FALL_ATTRIBUTE = "FallY"
local BASE_NAME = "Baseplate"
-- Terreno de los mapas que lo usan (TerrainRegion con el id del mapa). Lo guarda el constructor.
local GROUND_NAME = "MapasTerreno"
local ARRIVAL_WAIT = 1.5 -- segundos entre cambiar de mapa y llevar a alguien: el terreno tarda en llegar
local STREAM_TIMEOUT = 4 -- espera máxima a que el cliente reciba el mapa (segundos)

local rng = Random.new()
local visiting: { [Player]: true } = {} -- dueño que está recorriendo el mapa sin ronda
local loadedAt = -math.huge -- cuándo se cambió de mapa
local warnedNoBaseplate = false
-- Marca en el centro del mapa puesto. Cada cliente recibe también lo que hay a su alrededor: el
-- lobby está lejos y, sin esto, al empezar la ronda caería por un piso que aún no le llega.
local focus: Part? = nil

local MapService = {}

local function idOf(model: Instance): string
	local id = model:GetAttribute(MAP_ID_ATTRIBUTE)
	return if typeof(id) == "string" then id else Maps.DEFAULT
end

-- Id del mapa puesto; "" si no hay.
function MapService.getCurrentId(): string
	local mapa = Workspace:FindFirstChild("Mapa")
	return if mapa then idOf(mapa) else ""
end

-- Ids de los mapas que existen de verdad en este lugar, en el orden del catálogo.
function MapService.listIds(): { string }
	local current = MapService.getCurrentId()
	local storage = ServerStorage:FindFirstChild(STORAGE_NAME)
	local ids: { string } = {}
	for _, id in Maps.ORDER do
		if id == current or (storage and storage:FindFirstChild(id)) then
			table.insert(ids, id)
		end
	end
	return ids
end

-- Avisa a los clientes qué mapas existen, para no ofrecer uno que aún no tiene modelo.
local function publishList()
	ReplicatedStorage:SetAttribute(Attributes.MAP_LIST, table.concat(MapService.listIds(), ","))
end

-- Pone el terreno del mapa y quita el del anterior. Solo los mapas usan terreno en este lugar.
local function loadGround(from: string, to: string)
	local folder = ServerStorage:FindFirstChild(GROUND_NAME)
	if not folder then
		return
	end
	if folder:FindFirstChild(from) then
		Workspace.Terrain:Clear()
	end
	local ground = folder:FindFirstChild(to)
	if not ground or not ground:IsA("TerrainRegion") then
		return
	end
	local corner = ground:GetAttribute("Corner")
	if typeof(corner) ~= "Vector3" then
		warn(`[MapService] el terreno de {to} no dice su esquina: no se pone.`)
		return
	end
	Workspace.Terrain:PasteRegion(ground, Vector3int16.new(corner.X, corner.Y, corner.Z), true)
end

local function moveFocus()
	local part = focus
	local mapa = Workspace:FindFirstChild("Mapa")
	local spawns = mapa and mapa:FindFirstChild("Spawns")
	if not part or not spawns then
		return
	end
	local total, count = Vector3.zero, 0
	for _, child in spawns:GetChildren() do
		if child:IsA("BasePart") then
			total += child.Position
			count += 1
		end
	end
	if count > 0 then
		part.Position = total / count
	end
end

-- Cambia de mapa: guarda el puesto y saca el pedido. Devuelve false si no existe.
-- Los mapas se mueven, no se copian: así nunca hay dos a la vez.
function MapService.load(id: string): boolean
	if id == MapService.getCurrentId() then
		return true
	end
	local storage = ServerStorage:FindFirstChild(STORAGE_NAME)
	local nextMap = storage and storage:FindFirstChild(id)
	if not storage or not nextMap then
		return false
	end
	loadGround(MapService.getCurrentId(), id)
	local current = Workspace:FindFirstChild("Mapa")
	if current then
		current.Name = idOf(current)
		current.Parent = storage
	end
	local fromFolder: Instance = if nextMap:GetAttribute(FALL_ATTRIBUTE) then Workspace else storage
	local base = fromFolder:FindFirstChild(BASE_NAME)
	if base then
		base.Parent = if fromFolder == Workspace then storage else Workspace
	end
	nextMap.Name = "Mapa"
	nextMap.Parent = Workspace
	loadedAt = os.clock()
	moveFocus()
	ReplicatedStorage:SetAttribute(Attributes.MAP, id)
	publishList()
	return true
end

-- Tiempos de los cruces en el mapa puesto (los de Config si el mapa no trae los suyos).
function MapService.getCrossRules(): Maps.CrossRules
	local info = Maps.get(MapService.getCurrentId())
	return if info and info.cross
		then info.cross
		else {
			first = Config.CROSS_TIME,
			step = Config.CROSS_TIME_STEP,
			minimum = Config.CROSS_TIME_MIN,
			count = Config.STAMPEDE_MAX_CROSSES,
			coins = Config.CROSS_COINS,
		}
end

-- Punto al azar en un anillo alrededor del centro del Baseplate.
local function randomRingPosition(baseplate: BasePart): Vector3
	local maxRadius = Config.MAP_FALLBACK_RADIUS
	local minRadius = Config.MAP_FALLBACK_MIN_RADIUS
	local angle = rng:NextNumber(0, 2 * math.pi)
	-- La raíz cuadrada reparte los puntos de forma pareja en el anillo.
	local radius = math.sqrt(rng:NextNumber((minRadius * minRadius) / (maxRadius * maxRadius), 1))
		* maxRadius
	local center = baseplate.Position
	local topY = center.Y + baseplate.Size.Y / 2
	return Vector3.new(
		center.X + math.cos(angle) * radius,
		topY + Config.SPAWN_HEIGHT_OFFSET,
		center.Z + math.sin(angle) * radius
	)
end

-- Zonas seguras de Estampida (Workspace.Mapa.Zonas). Se buscan en cada llamada;
-- devuelve nil si falta alguna de las dos.
function MapService.getZones(): StampedeRules.Zones?
	local mapa = Workspace:FindFirstChild("Mapa")
	local folder = mapa and mapa:FindFirstChild("Zonas")
	if not folder then
		return nil
	end
	local zoneA = folder:FindFirstChild("ZonaA")
	local zoneB = folder:FindFirstChild("ZonaB")
	if not zoneA or not zoneA:IsA("BasePart") or not zoneB or not zoneB:IsA("BasePart") then
		return nil
	end
	return {
		ZonaA = { cframe = zoneA.CFrame, size = zoneA.Size },
		ZonaB = { cframe = zoneB.CFrame, size = zoneB.Size },
	}
end

-- Devuelve un punto de aparición en el mapa. Se busca el mapa en cada llamada,
-- porque el equipo puede agregarlo después en Studio.
-- Si `avoid` trae puntos (p. ej. humanos), elige el punto más lejano a ellos.
-- Si `exclude` devuelve true para un Spawn, no se usa (salvo que los descarte todos).
function MapService.getSpawnCFrame(
	avoid: { Vector3 }?,
	exclude: ((position: Vector3) -> boolean)?
): CFrame
	local mapa = Workspace:FindFirstChild("Mapa")
	local spawns = mapa and mapa:FindFirstChild("Spawns")
	if spawns then
		local parts: { BasePart } = {}
		for _, child in spawns:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(parts, child)
			end
		end
		if exclude then
			local allowed: { BasePart } = {}
			for _, part in parts do
				if not exclude(part.Position) then
					table.insert(allowed, part)
				end
			end
			if #allowed > 0 then
				parts = allowed
			end
		end
		if #parts > 0 then
			local index = rng:NextInteger(1, #parts)
			if avoid and #avoid > 0 then
				local positions: { Vector3 } = {}
				for i, part in parts do
					positions[i] = part.Position
				end
				index = RoundRules.pickFarthest(positions, avoid) or index
			end
			local part = parts[index]
			return part.CFrame * CFrame.new(0, part.Size.Y / 2 + Config.SPAWN_HEIGHT_OFFSET, 0)
		end
	end

	-- Respaldo: punto al azar en un anillo alrededor del centro del Baseplate.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		local position = randomRingPosition(baseplate)
		if avoid and #avoid > 0 then
			local candidates: { Vector3 } = { position }
			for i = 2, FALLBACK_CANDIDATES do
				candidates[i] = randomRingPosition(baseplate)
			end
			position = candidates[RoundRules.pickFarthest(candidates, avoid) or 1]
		end
		return CFrame.new(position)
	end

	if not warnedNoBaseplate then
		warnedNoBaseplate = true
		warn("[MapService] No hay Workspace.Mapa.Spawns ni Baseplate: se usa el origen.")
	end
	return CFrame.new(0, Config.SPAWN_HEIGHT_OFFSET, 0)
end

-- Mueve al jugador al mapa. Devuelve true si lo movió. No espera al personaje.
function MapService.teleportToMap(
	player: Player,
	avoid: { Vector3 }?,
	exclude: ((position: Vector3) -> boolean)?
): boolean
	local character = player.Character
	if not character then
		return false
	end
	if not character:FindFirstChild("HumanoidRootPart") then
		return false
	end
	character:PivotTo(MapService.getSpawnCFrame(avoid, exclude))
	return true
end

-- Mueve al jugador a un punto exacto. Devuelve true si lo movió. No espera al personaje.
function MapService.teleportTo(player: Player, cframe: CFrame): boolean
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return false
	end
	character:PivotTo(cframe)
	return true
end

-- Lleva a un jugador a recorrer el mapa puesto, fuera de una ronda. Cede (espera) a que su
-- cliente reciba el mapa: si llegara antes, se caería por un piso que aún no existe.
-- `canArrive` se revisa al final, porque durante la espera pudo empezar una ronda.
function MapService.visit(player: Player, canArrive: () -> boolean): boolean
	local id = MapService.getCurrentId()
	local target = MapService.getSpawnCFrame()
	task.wait(math.max(0, loadedAt + ARRIVAL_WAIT - os.clock()))
	pcall(player.RequestStreamAroundAsync, player, target.Position, STREAM_TIMEOUT)
	-- Si en la espera cambió el mapa, ese lugar ya no existe.
	if player.Parent ~= Players or MapService.getCurrentId() ~= id or not canArrive() then
		return false
	end
	if not MapService.teleportTo(player, target) then
		return false
	end
	visiting[player] = true
	return true
end

function MapService.isVisiting(player: Player): boolean
	return visiting[player] == true
end

-- Reaparecer = volver al SpawnLocation del lobby.
-- LoadCharacter puede tardar; quien la llame debe usar task.spawn.
function MapService.sendToLobby(player: Player): ()
	visiting[player] = nil
	if player.Parent ~= Players then
		return
	end
	local ok, err = pcall(function()
		player:LoadCharacter()
	end)
	if not ok then
		warn("[MapService] No se pudo reaparecer a " .. player.Name .. ": " .. tostring(err))
	end
end

function MapService.Init()
	ReplicatedStorage:SetAttribute(Attributes.MAP, MapService.getCurrentId())
	publishList()
	local part = Instance.new("Part")
	part.Name = "MapFocus"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Parent = Workspace
	focus = part
	moveFocus()
end

function MapService.OnPlayerAdded(player: Player)
	if focus then
		player:AddReplicationFocus(focus)
	end
end

function MapService.OnPlayerRemoving(player: Player)
	visiting[player] = nil
end

return MapService
