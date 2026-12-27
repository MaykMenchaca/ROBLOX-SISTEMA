--!strict
-- Arranque único del servidor de "Atrapa al Humano".
--
-- Qué hace, en orden:
--   1. Carga (require) cada ModuleScript de la carpeta Services, ordenados por nombre
--      para que el arranque sea siempre igual.
--   2. Llama Init() de todos: aquí cada servicio se prepara (crea remotes, lee Config)
--      sin depender todavía de los demás.
--   3. Llama Start() de todos: aquí ya pueden usarse entre sí y empezar a trabajar.
--      REGLA: Start() no debe esperar (nada de task.wait ni llamadas lentas). Si un
--      servicio necesita un bucle o algo lento, lo lanza con task.spawn dentro de Start.
--      Así, cuando llega el primer jugador, todos los servicios ya terminaron Start.
--   4. Reparte la entrada y salida de jugadores a los servicios que tengan
--      OnPlayerAdded / OnPlayerRemoving, para que nadie conecte su propio PlayerAdded.
--
-- Para agregar un servicio nuevo basta con crear src/server/Services/MiService.luau.

local Players = game:GetService("Players")

type Service = {
	Init: (() -> ())?,
	Start: (() -> ())?,
	OnPlayerAdded: ((player: Player) -> ())?,
	OnPlayerRemoving: ((player: Player) -> ())?,
}

local servicesFolder = script:WaitForChild("Services")

local modules = {}
for _, child in servicesFolder:GetChildren() do
	if child:IsA("ModuleScript") then
		table.insert(modules, child)
	end
end
table.sort(modules, function(a, b)
	return a.Name < b.Name
end)

local services: { Service } = {}
for _, module in modules do
	local service = (require :: any)(module)
	assert(type(service) == "table", `El servicio {module.Name} debe devolver una tabla`)
	table.insert(services, service)
end

-- Fase 1: Init. Si un servicio falla aquí, el error se ve en la consola y el arranque se detiene.
for _, service in services do
	if service.Init then
		service.Init()
	end
end

-- Fase 2: Start, en orden y sin esperar (ver la REGLA de arriba).
for _, service in services do
	if service.Start then
		service.Start()
	end
end

-- Jugadores: se avisa a cada servicio, también por los que ya estaban conectados.
local function onPlayerAdded(player: Player)
	for _, service in services do
		local callback = service.OnPlayerAdded
		if callback then
			task.spawn(callback, player)
		end
	end
end

local function onPlayerRemoving(player: Player)
	for _, service in services do
		local callback = service.OnPlayerRemoving
		if callback then
			task.spawn(callback, player)
		end
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

print("[Atrapa al Humano] servidor iniciado")
