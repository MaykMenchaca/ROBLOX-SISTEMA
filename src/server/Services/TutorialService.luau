--!strict
-- TutorialService: recuerda quién ya hizo (o saltó) la práctica para jugadores nuevos.
-- La práctica ocurre entera en la pantalla del jugador (TutorialController); aquí solo
-- llega el aviso de que terminó. No da ningún premio, así que no hay nada que validar:
-- quien mienta solo se pierde su propia práctica.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local Net = require(script.Parent.Parent.Net)
local DataService = require(script.Parent.DataService)

local MAX_PER_SECOND = 2 -- tope de avisos por jugador (mensajes/segundo)

local TutorialService = {}

function TutorialService.Start()
	-- Se ignora cualquier argumento: solo importa quién lo manda.
	Net.on(RemoteNames.TUTORIAL_FINISHED, MAX_PER_SECOND, function(player: Player)
		DataService.finishTutorial(player)
	end)
end

return TutorialService
