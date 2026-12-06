--!strict
-- GrabService: ÚNICO dueño de las sesiones de agarre (un zombie abraza a un humano).
-- Cada sesión guarda todo lo temporal (soldadura, ancla, temporizador, conexiones) en su
-- propio Trove, y `finish` es el ÚNICO lugar donde un agarre termina.
-- Reglas: el estado se pide a PlayerStateService con trySet; la velocidad NUNCA se toca
-- aquí (es de MovementService); el atributo GrabEndsAt solo lo escribe setGrabEndsAt.
-- Ninguna función de este módulo cede (task.wait) salvo el hilo del temporizador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)

local Trove = require(ReplicatedStorage.Packages.Trove)

local InfectionService = require(script.Parent.InfectionService)
local PlayerStateService = require(script.Parent.PlayerStateService)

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
local cooldownUntil: { [Player]: number } = {} -- os.clock() hasta el que no puede agarrar

local GrabService = {}

-- ÚNICO lugar que escribe el atributo GrabEndsAt (nil = sin agarre).
local function setGrabEndsAt(victim: Player, value: number?)
	victim:SetAttribute(Attributes.GRAB_ENDS_AT, value)
end

-- El jugador espera GRAB_COOLDOWN segundos antes de poder volver a agarrar o ser agarrado.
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
		releaseIf(victim, "Atrapado", "Libre")
		InfectionService.convert(victim)
		releaseIf(zombie, "Agarrando", "Libre")
		startCooldown(zombie)
		startCooldown(victim)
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

-- Temporizador de la sesión (la Task 4 lo lanza con session.trove:Add(task.spawn(...))).
-- Espera hasta endsAt; si el forcejeo movió endsAt, vuelve a esperar lo que falte.
-- selene: allow(unused_variable)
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
-- selene: allow(unused_variable)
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
end

return GrabService
