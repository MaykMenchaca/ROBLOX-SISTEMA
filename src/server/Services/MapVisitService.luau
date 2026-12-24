--!strict
-- MapVisitService: deja que el dueño del juego elija un mapa y lo recorra para revisarlo.
-- El cliente (MapPickerController) solo pide un texto; aquí se revisa quién lo pide, que el
-- mapa exista y que no haya ronda. Elegir un mapa también lo fija para las próximas rondas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Shared.Maps)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local Net = require(script.Parent.Parent.Net)
local FriendAccessService = require(script.Parent.FriendAccessService)
local MapService = require(script.Parent.MapService)
local RoundService = require(script.Parent.RoundService)

local MAX_PER_SECOND = 2 -- tope de peticiones por jugador (mensajes/segundo)
-- Peticiones que no son un mapa.
local AUTO = "auto" -- volver a elegir al azar
local LOBBY = "lobby" -- volver al lobby

local MapVisitService = {}

local chooser: Player? = nil -- quién dejó fijo el mapa
local busy = false -- una visita a la vez: el viaje espera a que cargue el mapa

local function onRequest(player: Player, request: unknown)
	if typeof(request) ~= "string" or busy or not FriendAccessService.isOwner(player) then
		return
	end
	if not RoundService.canChangeMap() then
		return
	end
	if request == AUTO then
		RoundService.setForcedMap(nil)
		chooser = nil
	elseif request == LOBBY then
		MapService.sendToLobby(player)
	elseif Maps.get(request) and RoundService.setForcedMap(request) then
		chooser = player
		busy = true
		local ok, err = pcall(MapService.visit, player, RoundService.canChangeMap)
		busy = false
		if not ok then
			warn("[MapVisitService] la visita falló:", err)
		end
	end
end

function MapVisitService.Start()
	Net.on(RemoteNames.REQUEST_MAP, MAX_PER_SECOND, onRequest)
end

-- Si se va quien fijó el mapa, nadie más podría quitarlo: vuelve a ser al azar.
function MapVisitService.OnPlayerRemoving(player: Player)
	if chooser == player then
		chooser = nil
		RoundService.setForcedMap(nil)
	end
end

return MapVisitService
