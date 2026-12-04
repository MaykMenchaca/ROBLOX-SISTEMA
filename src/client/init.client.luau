--!strict
-- Arranque único del cliente de "El Zombie".
-- Igual que en el servidor: carga cada ModuleScript de Controllers,
-- llama Init() de todos y luego Start() de todos.
-- El cliente solo pide y muestra: las decisiones del juego las toma el servidor.

type Controller = {
	Init: (() -> ())?,
	Start: (() -> ())?,
}

local controllersFolder = script:WaitForChild("Controllers")

local controllers: { [string]: Controller } = {}
for _, child in controllersFolder:GetChildren() do
	if child:IsA("ModuleScript") then
		controllers[child.Name] = (require :: any)(child)
	end
end

for _, controller in controllers do
	if controller.Init then
		controller.Init()
	end
end

for _, controller in controllers do
	local start = controller.Start
	if start then
		task.spawn(start)
	end
end

print("[El Zombie] cliente iniciado")
