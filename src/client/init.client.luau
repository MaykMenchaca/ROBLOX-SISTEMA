--!strict
-- Arranque único del cliente de "Atrapa al Humano".
-- Igual que en el servidor: carga cada ModuleScript de Controllers (ordenados por nombre),
-- llama Init() de todos y luego Start() de todos. Start() no debe esperar: lo lento
-- se lanza con task.spawn dentro de Start.
-- El cliente solo pide y muestra: las decisiones del juego las toma el servidor.

type Controller = {
	Init: (() -> ())?,
	Start: (() -> ())?,
}

local controllersFolder = script:WaitForChild("Controllers")

local modules = {}
for _, child in controllersFolder:GetChildren() do
	if child:IsA("ModuleScript") then
		table.insert(modules, child)
	end
end
table.sort(modules, function(a, b)
	return a.Name < b.Name
end)

local controllers: { Controller } = {}
for _, module in modules do
	local controller = (require :: any)(module)
	assert(type(controller) == "table", `El controlador {module.Name} debe devolver una tabla`)
	table.insert(controllers, controller)
end

for _, controller in controllers do
	if controller.Init then
		controller.Init()
	end
end

for _, controller in controllers do
	if controller.Start then
		controller.Start()
	end
end

print("[Atrapa al Humano] cliente iniciado")
