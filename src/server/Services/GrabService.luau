--!strict
-- GrabService: ÚNICO dueño de las sesiones de agarre (un zombie abraza a un humano).
-- Cada sesión guarda todo lo temporal (soldadura, ancla, temporizador, conexiones) en su
-- propio Trove, y `finish` es el ÚNICO lugar donde un agarre termina.
-- Reglas: el estado se pide a PlayerStateService con trySet; la velocidad NUNCA se toca
-- aquí (es de MovementService); el atributo GrabEndsAt solo lo escribe setGrabEndsAt.
-- Los contadores de la ronda son de RoundStatsService: aquí solo se le avisa de cada conversión.
-- El agarre lo pide el zombie con RequestGrab; ya no hay bucle de detección.
-- Ninguna función de este módulo cede (task.wait) salvo el hilo del temporizador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local BuffRules = require(ReplicatedStorage.Shared.BuffRules)
local Config = require(ReplicatedStorage.Shared.Config)
local GrabRules = require(ReplicatedStorage.Shared.GrabRules)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Types = require(ReplicatedStorage.Shared.Types)

local Trove = require(ReplicatedStorage.Packages.Trove)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local GrabPhysics = require(script.Parent.Parent.GrabPhysics)
-- Se requiere al cargar el módulo: así los remotes existen desde que arranca el servidor.
local Net = require(script.Parent.Parent.Net)
local InfectionService = require(script.Parent.InfectionService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local RoundStatsService = require(script.Parent.RoundStatsService)

type TroveObject = typeof(Trove.new())

-- Una sesión de agarre. endsAt usa el reloj compartido (workspace:GetServerTimeNow) para
-- que el cliente pueda dibujar la barra; lastStruggleAt y startedAt usan os.clock().
type Session = {
	zombie: Player,
	victim: Player,
	endsAt: number,
	lastStruggleAt: number?,
	startedAt: number,
	trove: TroveObject,
	finished: boolean,
}

-- Copia de solo lectura que se entrega a otros servicios (nunca la sesión real).
export type SessionInfo = { zombie: Player, victim: Player, endsAt: number }

local sessions: { [Player]: Session } = {} -- por víctima
local sessionByZombie: { [Player]: Session } = {} -- por zombie
local cooldownUntil: { [Player]: number } = {} -- os.clock() hasta el que no puede volver a agarrar
local active = false -- ¿se permiten agarres nuevos? (solo durante la fase de juego)
-- ¿Está la posición en un lugar seguro? (nil = no hay lugares seguros)
local safeArea: ((position: Vector3) -> boolean)? = nil
-- Atrapa a un humano del mapa si hay uno al alcance (lo pone HumanNpcService).
local npcGrabber: ((zombie: Player, position: Vector3) -> boolean)? = nil

-- ¿Tiene la burbuja puesta? La pone BuffService; aquí solo se lee.
local function isShielded(player: Player): boolean
	return BuffRules.isShielded(
		player:GetAttribute(Attributes.SHIELD_UNTIL),
		workspace:GetServerTimeNow()
	)
end

-- ¿Va en el metro? Lo pone MetroService: tiene la pantalla tapada y no se puede defender.
local function isRiding(player: Player): boolean
	return player:GetAttribute(Attributes.METRO_RIDE) ~= nil
end

local GrabService = {}

-- ÚNICO lugar que escribe el atributo GrabEndsAt (nil = sin agarre).
local function setGrabEndsAt(victim: Player, value: number?)
	victim:SetAttribute(Attributes.GRAB_ENDS_AT, value)
end

-- El jugador espera GRAB_COOLDOWN segundos antes de poder volver a agarrar.
local function startCooldown(player: Player)
	cooldownUntil[player] = os.clock() + Config.GRAB_COOLDOWN
end

-- Cambia el estado solo si sigue siendo el esperado. Si PlayerStateService ya lo
-- reseteó (muerte, reaparición, fin de ronda), no hace nada.
local function releaseIf(player: Player, expected: Types.PlayerState, target: Types.PlayerState)
	if PlayerStateService.get(player) == expected then
		PlayerStateService.trySet(player, target)
	end
end

local function copyInfo(session: Session): SessionInfo
	return { zombie = session.zombie, victim = session.victim, endsAt = session.endsAt }
end

-- El ÚNICO final de un agarre. Se puede llamar varias veces: solo la primera cuenta.
local function finish(session: Session, reason: Types.GrabEndReason)
	-- 1. Solo una vez.
	if session.finished then
		return
	end
	session.finished = true

	local zombie = session.zombie
	local victim = session.victim

	-- 2. Quitar de las tablas solo si todavía apuntan a ESTA sesión.
	if sessions[victim] == session then
		sessions[victim] = nil
	end
	if sessionByZombie[zombie] == session then
		sessionByZombie[zombie] = nil
	end

	-- 3. Limpiar soldadura, ancla, temporizador y conexiones ANTES de tocar estados.
	session.trove:Destroy()

	-- 4. La barra del cliente desaparece.
	setGrabEndsAt(victim, nil)

	-- 5. Estados según el motivo (tabla del plan 3.3).
	if reason == "Converted" or reason == "VictimDied" then
		-- Primero se suelta y se recarga a los dos; la conversión va al final para que,
		-- si convert hace algo inesperado, el zombie ya no quede "Agarrando".
		releaseIf(victim, "Atrapado", "Libre")
		releaseIf(zombie, "Agarrando", "Libre")
		startCooldown(zombie)
		startCooldown(victim)
		-- Solo cuenta para los premios si de verdad se convirtió (ningún otro motivo cuenta).
		if InfectionService.convert(victim) then
			RoundStatsService.recordConversion(zombie, victim)
		end
	elseif reason == "Aborted" then
		-- El agarre no llegó a abrirse: los dos vuelven a Libre, sin conversión.
		releaseIf(victim, "Atrapado", "Libre")
		releaseIf(zombie, "Agarrando", "Libre")
		startCooldown(zombie)
	elseif reason == "ZombieGone" then
		releaseIf(victim, "Atrapado", "Inmune")
	elseif reason == "VictimGone" then
		releaseIf(zombie, "Agarrando", "Libre")
		startCooldown(zombie)
	elseif reason == "Rescued" then
		releaseIf(victim, "Atrapado", "Inmune")
		releaseIf(zombie, "Agarrando", "Aturdido")
	end
	-- "RoundEnd": no se toca nada; RoundService hace resetAll.

	-- 6. Mensaje de depuración solo en Studio.
	if RunService:IsStudio() then
		print(
			("[GrabService] fin %s: %s -> %s (%.1f s)"):format(
				reason,
				zombie.Name,
				victim.Name,
				os.clock() - session.startedAt
			)
		)
	end
end

-- Temporizador de la sesión (tryStart lo lanza con session.trove:Add(task.spawn(...))).
-- Espera hasta endsAt; si el forcejeo movió endsAt, vuelve a esperar lo que falte.
-- La conversión llega un instante DESPUÉS de endsAt (task.wait y task.defer no son
-- exactos); si la ronda cierra en ese hueco, endRound la convierte igual.
local function runTimer(session: Session)
	local remaining = session.endsAt - workspace:GetServerTimeNow()
	while remaining > 0 do
		task.wait(remaining)
		remaining = session.endsAt - workspace:GetServerTimeNow()
	end
	if sessions[session.victim] == session and not session.finished then
		-- task.defer: finish destruye el Trove que contiene ESTE hilo; no se llama desde aquí.
		task.defer(finish, session, "Converted")
	end
end

-- Conecta en el Trove de la sesión todo lo que puede cortar el agarre.
local function watchSession(session: Session, zombieHumanoid: Humanoid, victimHumanoid: Humanoid)
	local zombie = session.zombie
	local victim = session.victim
	local trove = session.trove

	local function zombieGone()
		finish(session, "ZombieGone")
	end
	local function victimDied()
		finish(session, "VictimDied")
	end

	trove:Connect(zombie.CharacterAdded, zombieGone)
	trove:Connect(zombieHumanoid.Died, zombieGone)
	trove:Connect(victim.CharacterAdded, victimDied)
	trove:Connect(victimHumanoid.Died, victimDied)

	-- Red de seguridad: si alguien cambió el estado, se compara el valor ACTUAL
	-- (los eventos llegan diferidos y pueden no coincidir con el valor de ahora).
	trove:Connect(zombie:GetAttributeChangedSignal(Attributes.STATE), function()
		if PlayerStateService.get(zombie) ~= "Agarrando" then
			zombieGone()
		end
	end)
	trove:Connect(victim:GetAttributeChangedSignal(Attributes.STATE), function()
		if PlayerStateService.get(victim) ~= "Atrapado" then
			victimDied()
		end
	end)
end

-- ÚNICA entrada a un agarre. El servidor revisa TODO de nuevo; si algo falla devuelve
-- false sin cambiar nada. No cede (no hay task.wait), así nadie cambia las tablas a mitad.
function GrabService.tryStart(zombie: Player, human: Player): boolean
	-- 1. Comprobaciones, en orden.
	if not active then
		return false
	end
	if zombie == human then
		return false
	end
	if zombie.Parent ~= Players or human.Parent ~= Players then
		return false
	end
	local zombieParts = CharacterQuery.getAlive(zombie)
	local humanParts = CharacterQuery.getAlive(human)
	if not zombieParts or not humanParts then
		return false
	end
	if
		InfectionService.getRol(zombie) ~= "Zombie"
		or InfectionService.getRol(human) ~= "Humano"
	then
		return false
	end
	if PlayerStateService.get(zombie) ~= "Libre" or PlayerStateService.get(human) ~= "Libre" then
		return false
	end
	if sessions[zombie] or sessionByZombie[zombie] or sessions[human] or sessionByZombie[human] then
		return false
	end
	if isShielded(human) or isRiding(human) then
		return false
	end
	if (cooldownUntil[zombie] or 0) > os.clock() then
		return false
	end
	if (zombieParts.root.Position - humanParts.root.Position).Magnitude > Config.GRAB_DISTANCE then
		return false
	end
	-- Estampida (GDD 11, regla 4): ningún agarre empieza en una zona segura,
	-- ni con el zombie dentro ni con el humano dentro.
	if safeArea and (safeArea(zombieParts.root.Position) or safeArea(humanParts.root.Position)) then
		return false
	end
	-- Nada de agarrar a través de paredes: un rayo del zombie al humano que ignora a
	-- los dos personajes; si choca con una pared sólida, hay un obstáculo en medio.
	if
		CharacterQuery.isBlocked(
			zombieParts.root.Position,
			humanParts.root.Position,
			{ zombieParts.character, humanParts.character }
		)
	then
		return false
	end

	-- Pedir los estados a PlayerStateService (el único que los escribe).
	if not PlayerStateService.trySet(zombie, "Agarrando") then
		return false
	end
	if not PlayerStateService.trySet(human, "Atrapado") then
		PlayerStateService.trySet(zombie, "Libre")
		return false
	end

	-- 2. Abrir la sesión, en este orden.
	-- 2.1 Crear y registrar la sesión.
	local session: Session = {
		zombie = zombie,
		victim = human,
		endsAt = workspace:GetServerTimeNow() + Config.GRAB_CONVERSION_TIME,
		lastStruggleAt = nil,
		startedAt = os.clock(),
		trove = Trove.new(),
		finished = false,
	}
	sessions[human] = session
	sessionByZombie[zombie] = session

	-- 2.2 Temporizador ANTES de inmovilizar: si algo falla después, finish limpia igual.
	session.trove:Add(task.spawn(runTimer, session))

	-- 2.3 a 2.5 van juntos ("todo o nada"): si cualquiera falla, finish("Aborted")
	-- deshace lo hecho y los dos vuelven a Libre. Nadie queda congelado.
	local ok, err = pcall(function()
		-- 2.3 Inmovilizar (ancla + soldadura); la limpieza queda en el Trove.
		session.trove:Add(
			GrabPhysics.pin(
				zombieParts.root,
				humanParts.character,
				humanParts.root,
				Config.GRAB_FACE_DISTANCE
			)
		)

		-- 2.4 Todo lo que puede cortar el agarre (muerte, reaparición, cambio de estado).
		watchSession(session, zombieParts.humanoid, humanParts.humanoid)

		-- 2.5 La barra del cliente aparece.
		setGrabEndsAt(human, session.endsAt)
	end)
	if not ok then
		finish(session, "Aborted")
		warn("[GrabService] no se pudo abrir el agarre:", err)
		return false
	end

	-- 2.6 Mensaje de depuración solo en Studio.
	if RunService:IsStudio() then
		print(("[GrabService] agarre: %s -> %s"):format(zombie.Name, human.Name))
	end
	return true
end

-- ¿Puede este jugador entrar en un agarre ahora mismo? (filtro rápido de tryGrab)
local function isCandidate(player: Player): boolean
	return InfectionService.getRol(player) ~= nil
		and PlayerStateService.get(player) == "Libre"
		and sessions[player] == nil
		and sessionByZombie[player] == nil
		and CharacterQuery.getAlive(player) ~= nil
end

-- El zombie pide agarrar (botón AGARRAR). El servidor decide todo: rol, estado, espera,
-- zona segura y a quién. No cede. Un intento sin nadie cerca cuesta GRAB_MISS_COOLDOWN.
function GrabService.tryGrab(zombie: Player): GrabRules.GrabRequestResult
	if zombie.Parent ~= Players then
		return "Dead"
	end
	local parts = CharacterQuery.getAlive(zombie)
	if not parts then
		return "Dead"
	end
	local root = parts.root

	local result = GrabRules.checkGrabRequest({
		active = active,
		rol = InfectionService.getRol(zombie),
		state = PlayerStateService.get(zombie),
		busy = GrabService.isInSession(zombie),
		cooldownUntil = cooldownUntil[zombie],
		now = os.clock(),
		safe = safeArea ~= nil and safeArea(root.Position),
	})
	if result ~= "Ok" then
		return result
	end

	-- Candidatos: humanos libres y fuera de zona segura (el id es el índice en la lista).
	local humanPlayers: { Player } = {}
	local candidates: { GrabRules.Candidate } = {}
	for _, player in Players:GetPlayers() do
		if
			player ~= zombie
			and isCandidate(player)
			and InfectionService.getRol(player) == "Humano"
			and not isShielded(player) -- así no tapa a otro humano en rango
			and not isRiding(player)
		then
			local humanParts = CharacterQuery.getAlive(player)
			if humanParts and not (safeArea and safeArea(humanParts.root.Position)) then
				table.insert(humanPlayers, player)
				table.insert(
					candidates,
					{ id = #humanPlayers, position = humanParts.root.Position }
				)
			end
		end
	end

	-- Del más cercano al más lejano (dentro de GRAB_DISTANCE): se agarra al primero con el
	-- que tryStart funcione (revisa todo de nuevo, paredes incluidas); si uno falla, el
	-- siguiente tiene su oportunidad. Solo si ninguno sirve se cobra la espera de fallo.
	while true do
		local id = GrabRules.nearestInRange(root.Position, candidates, Config.GRAB_DISTANCE)
		if id == nil then
			break
		end
		if GrabService.tryStart(zombie, humanPlayers[id]) then
			return "Ok"
		end
		for index, candidate in candidates do
			if candidate.id == id then
				table.remove(candidates, index)
				break
			end
		end
	end
	-- Primero los jugadores; si no hay ninguno, un humano del mapa (GDD 12).
	if npcGrabber and npcGrabber(zombie, root.Position) then
		startCooldown(zombie)
		return "Ok"
	end
	cooldownUntil[zombie] =
		math.max(cooldownUntil[zombie] or 0, os.clock() + Config.GRAB_MISS_COOLDOWN)
	return "Miss"
end

-- Define dónde no pueden empezar agarres (nil = en ningún lado hay protección).
-- La pone y la quita StampedeService; endRound no la borra.
function GrabService.setSafeArea(isSafe: ((position: Vector3) -> boolean)?)
	safeArea = isSafe
end

-- La llama HumanNpcService al arrancar: así GrabService no depende de él.
function GrabService.setNpcGrabber(grabber: (zombie: Player, position: Vector3) -> boolean)
	npcGrabber = grabber
end

-- Termina todos los agarres y cierra la ronda. Se puede llamar dos veces sin problema.
function GrabService.endRound()
	active = false
	-- Copia de la lista: finish borra de `sessions` mientras recorremos.
	local list: { Session } = {}
	for _, session in sessions do
		table.insert(list, session)
	end
	-- En orden de cuándo se llena cada barra: así las conversiones se cuentan como
	-- ocurrieron y "Último sobreviviente" no sale al revés.
	table.sort(list, function(a: Session, b: Session): boolean
		return a.endsAt < b.endsAt
	end)
	-- Si el tiempo de una sesión ya venció (el temporizador aún no llegó a cerrarla),
	-- la conversión cuenta; si no, el agarre a medias se corta sin convertir.
	local now = workspace:GetServerTimeNow()
	for _, session in list do
		if GrabRules.isDecided(session.endsAt, now) then
			finish(session, "Converted")
		else
			finish(session, "RoundEnd")
		end
	end
	cooldownUntil = {}
end

-- Activa los agarres (empieza limpio). No hay bucle: el zombie pide con RequestGrab.
function GrabService.enable()
	GrabService.endRound()
	active = true
end

-- Termina el agarre de esa víctima. Devuelve true si había sesión.
function GrabService.cancel(victim: Player, reason: Types.GrabEndReason): boolean
	local session = sessions[victim]
	if not session then
		return false
	end
	finish(session, reason)
	return true
end

function GrabService.getSession(victim: Player): SessionInfo?
	local session = sessions[victim]
	if not session then
		return nil
	end
	return copyInfo(session)
end

-- ¿Está este jugador en un agarre (como víctima o como zombie)?
function GrabService.isInSession(player: Player): boolean
	return sessions[player] ~= nil or sessionByZombie[player] ~= nil
end

function GrabService.listSessions(): { SessionInfo }
	local list: { SessionInfo } = {}
	for _, session in sessions do
		table.insert(list, copyInfo(session))
	end
	return list
end

-- ¿Sigue abierto este agarre? (sesión viva, barra sin llenar, víctima Atrapado)
-- La usan el forcejeo y el rescate, así los dos opinan igual sobre qué agarre está
-- abierto. Si la barra ya se llenó, la conversión está decidida: el toque llega tarde.
local function getOpenSession(victim: Player): Session?
	local session = sessions[victim]
	if not session or session.finished then
		return nil
	end
	if GrabRules.isDecided(session.endsAt, workspace:GetServerTimeNow()) then
		return nil
	end
	if PlayerStateService.get(victim) ~= "Atrapado" then
		return nil
	end
	return session
end

-- Un toque de forcejeo de la víctima: atrasa la conversión (nunca libera).
-- Devuelve true si el toque contó. No cede. Los toques demasiado seguidos
-- simplemente no cuentan, sin castigo (D-11).
function GrabService.struggle(victim: Player): boolean
	local session = getOpenSession(victim)
	if not session then
		return false
	end
	local now = os.clock()
	if not GrabRules.acceptStruggle(session.lastStruggleAt, now, Config.STRUGGLE_MIN_INTERVAL) then
		return false
	end
	session.lastStruggleAt = now
	session.endsAt = GrabRules.applyStruggle(
		session.endsAt,
		workspace:GetServerTimeNow(),
		Config.STRUGGLE_REDUCTION,
		Config.GRAB_CONVERSION_TIME
	)
	setGrabEndsAt(victim, session.endsAt)
	return true
end

-- Suelta a la víctima porque un humano la rescató. Devuelve true si el rescate contó.
-- Solo la llama RescueService (que ya validó al rescatador). Vuelve a revisar sesión y
-- barra en el último instante. No cede: entre revisar y terminar no corre otro hilo.
function GrabService.tryRescue(victim: Player): boolean
	local session = getOpenSession(victim)
	if not session then
		return false
	end
	-- finish pone al zombie Aturdido y a la víctima Inmune (sin recarga de agarre).
	finish(session, "Rescued")
	return true
end

-- Conecta los remotes del forcejeo y del agarre. Net ya limita la frecuencia; los
-- manejadores IGNORAN cualquier argumento que mande el cliente: solo importa quién lo manda.
function GrabService.Start()
	Net.on(RemoteNames.REQUEST_GRAB, Config.NET_MAX_PER_SECOND, function(player: Player)
		GrabService.tryGrab(player)
	end)
	Net.on(RemoteNames.REQUEST_STRUGGLE, Config.NET_MAX_PER_SECOND, function(player: Player)
		GrabService.struggle(player)
	end)
end

-- El arranque llama esto por orden de nombre: GrabService corre antes que
-- PlayerStateService, así releaseIf todavía ve los estados.
function GrabService.OnPlayerRemoving(player: Player)
	local asVictim = sessions[player]
	if asVictim then
		finish(asVictim, "VictimGone")
	end
	local asZombie = sessionByZombie[player]
	if asZombie then
		finish(asZombie, "ZombieGone")
	end
	cooldownUntil[player] = nil
	Net.forget(player)
end

return GrabService
