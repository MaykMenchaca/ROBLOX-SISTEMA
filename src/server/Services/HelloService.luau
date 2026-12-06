--!strict
-- Servicio de ejemplo: sirve para comprobar que el arranque funciona.
-- Cuando existan los servicios reales (rondas, infección) se puede borrar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local HelloService = {}

function HelloService.Init()
	print("[HelloService] Init")
end

function HelloService.Start()
	print(`[HelloService] ¡Hola desde el servidor! ({Config.GAME_NAME})`)
end

function HelloService.OnPlayerAdded(player: Player)
	print(`[HelloService] entró {player.Name}`)
end

return HelloService
