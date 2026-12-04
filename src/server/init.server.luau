--!strict
-- Arranque único del servidor de "El Zombie".
--
-- Qué hace, en orden:
--   1. Carga (require) cada ModuleScript de la carpeta Services.
--   2. Llama Init() de todos: aquí cada servicio se prepara (crea remotes, lee Config)
--      sin depender todavía de los demás.
--   3. Llama Start() de todos: aquí ya pueden usarse entre sí y empezar a trabajar.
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

local services: { [string]: Service } = {}
for _, child in servicesFolder:GetChildren() do
	if child:IsA("ModuleScript") then
		services[child.Name] = (require :: any)(child)
	end
end

-- Fase 1: Init. Si un servicio falla aquí, el error se ve en la consola y el arranque se detiene.
for _, service in services do
	if service.Init then
		service.Init()
	end
end

-- Fase 2: Start. Cada uno en su propio hilo para que uno que espera no frene a los demás.
for _, service in services do
	local start = service.Start
	if start then
		task.spawn(start)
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

print("[El Zombie] servidor iniciado")
