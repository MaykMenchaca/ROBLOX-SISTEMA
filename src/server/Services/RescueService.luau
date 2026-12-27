--!strict
-- RescueService: dueño de QUIÉN puede rescatar, A QUIÉN y del impulso de velocidad
-- que reciben los dos al rescatar (D-16). El fin del agarre (aturdir al zombie, dar
-- inmunidad a la víctima) lo hace GrabService, el único dueño de las sesiones.
-- El cliente solo pide "quiero rescatar" (RequestRescue, sin argumentos): el servidor
-- elige a la víctima con sus propias posiciones.
-- No guarda nada por jugador: el impulso es un modificador con duración de
-- MovementService, que se borra solo (también al morir, salir o terminar la ronda).
-- Nada de este módulo cede (no espera nunca): dos rescates a la vez no se pisan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local GrabRules = require(ReplicatedStorage.Shared.GrabRules)
local MomentRules = require(ReplicatedStorage.Shared.MomentRules)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local Net = require(script.Parent.Parent.Net)
local GrabService = require(script.Parent.GrabService)
local InfectionService = require(script.Parent.InfectionService)
local MovementService = require(script.Parent.MovementService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local RoundStatsService = require(script.Parent.RoundStatsService)

-- Id del modificador de velocidad del rescate (el mismo para rescatador y víctima).
local BOOST_ID = "RescueBoost"
-- Se lleva a un humano del mapa si hay uno al alcance (lo pone HumanNpcService).
local npcRescuer: ((rescuer: Player, position: Vector3) -> boolean)? = nil

local RescueService = {}

-- Intenta que `rescuer` rescate al atrapado más cercano. Devuelve la víctima rescatada,
-- o nil en silencio si cualquier regla falla. No cede.
function RescueService.tryRescue(rescuer: Player): Player?
	-- 1. En el juego y vivo.
	if rescuer.Parent ~= Players then
		return nil
	end
	local rescuerParts = CharacterQuery.getAlive(rescuer)
	if not rescuerParts then
		return nil
	end

	-- 2. Humano y Libre (D-16: Inmune, Atrapado o Agarrando no rescatan).
	if InfectionService.getRol(rescuer) ~= "Humano" then
		return nil
	end
	if PlayerStateService.get(rescuer) ~= "Libre" then
		return nil
	end

	-- 3. Candidatos: víctimas de sesiones abiertas, vivas y con la barra sin llenar.
	-- Tres listas paralelas: el id de cada Candidate es su índice en `victims`.
	local now = workspace:GetServerTimeNow()
	local victims: { GrabService.SessionInfo } = {}
	local victimParts: { CharacterQuery.AliveParts } = {}
	local candidates: { GrabRules.Candidate } = {}
	for _, info in GrabService.listSessions() do
		if info.victim ~= rescuer and not GrabRules.isDecided(info.endsAt, now) then
			local parts = CharacterQuery.getAlive(info.victim)
			if parts then
				table.insert(victims, info)
				table.insert(victimParts, parts)
				table.insert(candidates, { id = #victims, position = parts.root.Position })
			end
		end
	end

	-- 4. El atrapado más cercano dentro del alcance (con margen por latencia).
	local index = GrabRules.nearestInRange(
		rescuerParts.root.Position,
		candidates,
		Config.RESCUE_DISTANCE + Config.RESCUE_DISTANCE_MARGIN
	)
	if not index then
		-- Primero los jugadores; si no hay ninguno, un humano del mapa (GDD 12).
		if npcRescuer then
			npcRescuer(rescuer, rescuerParts.root.Position)
		end
		return nil
	end
	local info = victims[index]
	local parts = victimParts[index]
	local victim = info.victim

	-- 5. Sin pared en medio: solo las paredes bloquean. El rayo ignora a TODOS los
	-- personajes (rescatador, víctima, el zombie que la abraza y cualquier otro jugador
	-- que pase por en medio); si no, alguien parado entre los dos taparía el rescate.
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(ignore, character)
		end
	end
	if CharacterQuery.isBlocked(rescuerParts.root.Position, parts.root.Position, ignore) then
		return nil
	end

	-- Cuánto llevaba la barra, medido antes de que el agarre termine.
	local progress =
		GrabRules.progress(info.endsAt, workspace:GetServerTimeNow(), Config.GRAB_CONVERSION_TIME)

	-- 6. GrabService vuelve a revisar la sesión y termina el agarre.
	if not GrabService.tryRescue(victim) then
		return nil
	end
	local streak = RoundStatsService.recordRescue(rescuer) -- cuenta para los premios de la ronda
	if MomentRules.isNearMiss(progress, Config.NEAR_MISS_PROGRESS) then
		-- Desde el 2.º rescate ya sale su racha en el mismo lugar: no se tapa.
		if streak < 2 then
			Net.fireClient(RemoteNames.ROUND_MOMENT, rescuer, "NearMiss", 0)
		end
		Net.fireClient(RemoteNames.ROUND_MOMENT, victim, "NearMiss", 0)
	end

	-- 7. Impulso de velocidad a los dos (D-16) y mensaje solo en Studio.
	MovementService.add(
		rescuer,
		BOOST_ID,
		{ walkMultiplier = Config.RESCUE_BOOST_MULTIPLIER },
		Config.RESCUE_BOOST_TIME
	)
	MovementService.add(
		victim,
		BOOST_ID,
		{ walkMultiplier = Config.RESCUE_BOOST_MULTIPLIER },
		Config.RESCUE_BOOST_TIME
	)
	if RunService:IsStudio() then
		print(("[RescueService] rescate: %s -> %s"):format(rescuer.Name, victim.Name))
	end
	return victim
end

-- La llama HumanNpcService al arrancar: así RescueService no depende de él.
function RescueService.setNpcRescuer(rescue: (rescuer: Player, position: Vector3) -> boolean)
	npcRescuer = rescue
end

-- Conecta el remote del rescate. Net ya limita la frecuencia; el manejador IGNORA
-- cualquier argumento que mande el cliente: solo importa quién lo manda.
function RescueService.Start()
	Net.on(RemoteNames.REQUEST_RESCUE, Config.NET_MAX_PER_SECOND, function(player: Player)
		RescueService.tryRescue(player)
	end)
end

return RescueService
