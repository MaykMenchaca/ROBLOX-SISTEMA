--!strict
-- Controlador de ejemplo: comprueba que el arranque del cliente funciona.

local Players = game:GetService("Players")

local HelloController = {}

function HelloController.Start()
	print(`[HelloController] ¡Hola desde el cliente, {Players.LocalPlayer.Name}!`)
end

return HelloController
