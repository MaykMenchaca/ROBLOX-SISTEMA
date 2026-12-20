--!strict
-- Net: el único lugar que crea y escucha los remotes del juego.
-- Módulo de apoyo del servidor (no es un servicio: el arranque no lo carga).
--
-- Al primer require crea la carpeta ReplicatedStorage.Remotes con un
-- RemoteEvent por cada nombre de RemoteNames.ALL. Cada mensaje del cliente
-- pasa primero por un límite de frecuencia (por jugador y por remote);
-- si lo supera, se descarta en silencio. Validar los argumentos es trabajo
-- de cada manejador: Net solo cuenta mensajes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

-- Segundos mínimos entre dos avisos del mismo jugador (para no llenar la consola).
local WARN_COOLDOWN = 10
-- Duración de la ventana de conteo, en segundos.
local WINDOW = 1

type Counter = { windowStart: number, count: number }

local Net = {}

-- Contadores por jugador y por remote (ventana fija de 1 s).
local counters: { [Player]: { [string]: Counter } } = {}
-- Última vez (os.clock) que avisamos de un jugador que abusa.
local lastWarnAt: { [Player]: number } = {}
-- RemoteEvents creados, por nombre.
local remotes: { [string]: RemoteEvent } = {}

-- Crea la carpeta y los remotes. Si ya había una carpeta (por ejemplo,
-- de una prueba anterior), la borra para empezar limpio.
local function build()
	local old = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER)
	if old then
		old:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = RemoteNames.FOLDER
	for _, name in RemoteNames.ALL do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		remotes[name] = remote
	end
	-- Se pone en ReplicatedStorage al final, ya con todos los remotes dentro.
	folder.Parent = ReplicatedStorage
end

-- Devuelve true si el mensaje entra en el límite; false si hay que descartarlo.
local function allow(player: Player, name: string, maxPerSecond: number): boolean
	-- Un jugador que ya salió no cuenta: así no se crean contadores que nadie borraría.
	if player.Parent ~= Players then
		return false
	end
	local now = os.clock()

	local byRemote = counters[player]
	if not byRemote then
		byRemote = {}
		counters[player] = byRemote
	end

	local counter = byRemote[name]
	if not counter or now - counter.windowStart >= WINDOW then
		-- Empieza una ventana nueva de 1 s.
		counter = { windowStart = now, count = 0 }
		byRemote[name] = counter
	end

	counter.count += 1
	if counter.count > maxPerSecond then
		-- Aviso limitado: como mucho uno cada WARN_COOLDOWN segundos por jugador.
		local last = lastWarnAt[player]
		if last == nil or now - last >= WARN_COOLDOWN then
			lastWarnAt[player] = now
			warn(`[Net] {player.Name} supera el límite de {name}`)
		end
		return false
	end
	return true
end

-- Conecta un manejador a un remote. Si el nombre no está en RemoteNames.ALL
-- es un error del programador y se lanza un error.
function Net.on(
	name: string,
	maxPerSecond: number,
	handler: (player: Player, ...any) -> ()
): RBXScriptConnection
	assert(
		maxPerSecond > 0 and maxPerSecond < math.huge,
		`[Net] maxPerSecond de "{name}" debe ser un número positivo y finito`
	)
	local remote = remotes[name]
	if not remote then
		error(`[Net] el remote "{name}" no está en RemoteNames.ALL`)
	end

	return remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if not allow(player, name, maxPerSecond) then
			return
		end
		handler(player, ...)
	end)
end

-- Envía un mensaje del servidor a todos los clientes. Si el nombre no está en
-- RemoteNames.ALL es un error del programador y se lanza un error.
function Net.fireAll(name: string, ...: any)
	local remote = remotes[name]
	if not remote then
		error(`[Net] el remote "{name}" no está en RemoteNames.ALL`)
	end
	remote:FireAllClients(...)
end

-- Envía un mensaje del servidor a un solo cliente. Si el nombre no está en
-- RemoteNames.ALL es un error del programador; si el jugador ya salió, no hace nada.
function Net.fireClient(name: string, player: Player, ...: any)
	local remote = remotes[name]
	if not remote then
		error(`[Net] el remote "{name}" no está en RemoteNames.ALL`)
	end
	if player.Parent ~= Players then
		return
	end
	remote:FireClient(player, ...)
end

-- Borra los contadores y avisos de un jugador (llamar al salir del juego).
function Net.forget(player: Player)
	counters[player] = nil
	lastWarnAt[player] = nil
end

build()

return Net
