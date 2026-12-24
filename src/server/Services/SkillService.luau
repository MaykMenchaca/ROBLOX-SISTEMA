--!strict
-- SkillService: dueño de qué habilidad tiene equipada cada jugador y de su recarga (4.8).
-- El cliente solo pide "usar" (con la dirección de la mira, opcional); el servidor decide si se puede, con su
-- propia fase, bando, estado y reloj. `equip` solo lo llaman ShopService y DevCommands
-- (confía en que el dueño ya revisó la compra).
-- Los atributos HumanSkill, ZombieSkill, SkillReadyAt y TrialSkill solo se escriben aquí.
-- En el lobby, quien no tiene bando puede practicar con una habilidad prestada
-- (TrainingService llama a setTrial): usa el mismo código, pero golpea a los muñecos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AimRules = require(ReplicatedStorage.Shared.AimRules)
local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local SkillRules = require(ReplicatedStorage.Shared.SkillRules)
local Trove = require(ReplicatedStorage.Packages.Trove)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local Net = require(script.Parent.Parent.Net)
local SkillPhysics = require(script.Parent.Parent.SkillPhysics)
local TrainingDummies = require(script.Parent.Parent.TrainingDummies)
local GrabService = require(script.Parent.GrabService)
local HeldItemService = require(script.Parent.HeldItemService)
local InfectionService = require(script.Parent.InfectionService)
local MovementService = require(script.Parent.MovementService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local SprintService = require(script.Parent.SprintService)

type TroveObject = typeof(Trove.new())
type Loadout = { [SkillRules.Side]: SkillRules.SkillId }
-- Algo que se puede golpear: un zombie o un muñeco de práctica.
type Target = {
	position: Vector3,
	push: (origin: Vector3, look: Vector3, distance: number) -> (),
}
type Effect = (player: Player, parts: CharacterQuery.AliveParts, aim: Vector3?) -> ()

-- Ids de los modificadores de MovementService.
local SLOW_ID = "SkillSlow" -- freno del agua, el empujador y el rugido
local ROAR_WINDUP_ID = "RoarWindup" -- zombie más lento (y sin saltar) mientras avisa que va a rugir

-- Por debajo de este largo horizontal una dirección se considera vertical (sin rumbo).
local AIM_FACING_EPSILON = 0.01

local equipped: { [Player]: Loadout } = {}
-- Habilidad prestada para practicar en el lobby (nil = ninguna).
local trials: { [Player]: SkillRules.SkillId? } = {}
-- Hora (workspace:GetServerTimeNow) a partir de la cual se puede volver a usar.
local readyAt: { [Player]: number? } = {}
local playerTroves: { [Player]: TroveObject } = {}
-- Empuje o salto activo de cada jugador (un Trove por empuje).
local motions: { [Player]: TroveObject } = {}
-- Hora (os.clock) hasta la que un zombie empujado no se puede volver a empujar.
local protectedUntil: { [Player]: number? } = {}
-- Rugidos en su aviso, todavía sin lanzar.
local windups: { [Player]: thread } = {}

local SkillService = {}

-- Único lugar que cambia la recarga (tabla interna y atributo visible).
local function setReadyAt(player: Player, value: number?)
	readyAt[player] = value
	player:SetAttribute(Attributes.SKILL_READY_AT, value)
end

-- Único lugar que cambia la habilidad equipada (tabla interna y atributo visible).
local function setEquipped(player: Player, side: SkillRules.Side, id: SkillRules.SkillId)
	local loadout = equipped[player]
	if not loadout then
		loadout = {}
		equipped[player] = loadout
	end
	loadout[side] = id
	local attribute = if side == "Humano" then Attributes.HUMAN_SKILL else Attributes.ZOMBIE_SKILL
	player:SetAttribute(attribute, id)
end

-- Quita el empuje o salto activo del jugador, si tiene uno.
local function stopMotion(player: Player)
	local trove = motions[player]
	if trove then
		motions[player] = nil
		trove:Destroy()
	end
end

-- Mueve al jugador (empujón o salto). Se corta si cambia su State: así un salto que
-- termina en agarre no lanza a nadie al soltarse.
local function startMotion(player: Player, root: BasePart, velocity: Vector3, duration: number)
	stopMotion(player)

	local trove = Trove.new()
	motions[player] = trove
	local startState = PlayerStateService.get(player)
	trove:Add(SkillPhysics.push(root, velocity, duration, Config.PUSH_MAX_FORCE))
	trove:Connect(player:GetAttributeChangedSignal(Attributes.STATE), function()
		if motions[player] == trove and PlayerStateService.get(player) ~= startState then
			stopMotion(player)
		end
	end)
	-- Al terminar el tiempo se suelta también la conexión (si no lo reemplazó otro).
	task.delay(duration, function()
		if motions[player] == trove then
			stopMotion(player)
		end
	end)
end

-- Todos los personajes, para que ningún jugador en medio cuente como pared.
local function allCharacters(): { Instance }
	local list: { Instance } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(list, character)
		end
	end
	return list
end

-- Empuja a un zombie lejos de `origin`, lo frena y lo protege un momento.
local function pushZombie(
	target: Player,
	targetRoot: BasePart,
	origin: Vector3,
	look: Vector3,
	distance: number
)
	local direction = SkillRules.flatDirection(origin, targetRoot.Position, look)
	startMotion(
		target,
		targetRoot,
		SkillRules.pushVelocity(distance, Config.PUSH_TIME, direction),
		Config.PUSH_TIME
	)
	MovementService.add(
		target,
		SLOW_ID,
		{ walkMultiplier = Config.PUSH_SLOW_MULTIPLIER },
		Config.PUSH_SLOW_TIME
	)
	protectedUntil[target] = os.clock() + Config.PUSH_PROTECTION_TIME
end

-- Los muñecos del lobby, como objetivos.
local function dummyTargets(): { Target }
	local targets: { Target } = {}
	for index, position in TrainingDummies.positions() do
		table.insert(targets, {
			position = position,
			push = function(origin: Vector3, look: Vector3, _: number)
				local direction = SkillRules.flatDirection(origin, position, look)
				TrainingDummies.hit(index, direction, Config.TRAINING_HIT_ANGLE)
			end,
		})
	end
	return targets
end

-- Zombies que `shooter` puede empujar ahora: vivos, sin agarrar y sin protección.
local function zombieTargets(shooter: Player): { Target }
	local now = os.clock()
	local targets: { Target } = {}
	for _, player in Players:GetPlayers() do
		local protected = protectedUntil[player]
		if
			player ~= shooter
			and InfectionService.getRol(player) == "Zombie"
			and PlayerStateService.get(player) ~= "Agarrando"
			and (protected == nil or now >= protected)
		then
			local targetParts = CharacterQuery.getAlive(player)
			if targetParts then
				local root = targetParts.root
				table.insert(targets, {
					position = root.Position,
					push = function(origin: Vector3, look: Vector3, distance: number)
						pushZombie(player, root, origin, look, distance)
					end,
				})
			end
		end
	end
	return targets
end

-- A quién puede golpear `shooter`: si practica en el lobby, solo a los muñecos (nunca a
-- otros jugadores). El id de cada Candidate es su índice en la primera lista.
local function findTargets(shooter: Player): ({ Target }, { AimRules.Candidate })
	local targets = if trials[shooter] then dummyTargets() else zombieTargets(shooter)
	local candidates: { AimRules.Candidate } = {}
	for index, target in targets do
		table.insert(candidates, { id = index, position = target.position })
	end
	return targets, candidates
end

-- Objetivos que alcanza `shooter` con un cono hacia donde mira, del más cercano al más
-- lejano. Todo se decide con las posiciones que ve el servidor.
local function findPushTargets(
	shooter: Player,
	parts: CharacterQuery.AliveParts,
	range: number,
	cone: number
): { Target }
	local origin = parts.root.Position
	local targets, candidates = findTargets(shooter)

	local ids = SkillRules.pickInCone(origin, parts.root.CFrame.LookVector, candidates, range, cone)
	local ignore = allCharacters()
	local reached: { Target } = {}
	for _, id in ids do
		if not CharacterQuery.isBlocked(origin, candidates[id].position, ignore) then
			table.insert(reached, targets[id])
		end
	end
	return reached
end

-- Chorro de agua: va hacia donde apunta la cruz (`aim`, ya limpia) o, sin ella, hacia
-- donde mira el personaje. Empuja solo al primer zombie acertado que no tenga pared.
local function useWater(player: Player, parts: CharacterQuery.AliveParts, aim: Vector3?)
	local origin = parts.root.Position
	local look = parts.root.CFrame.LookVector
	local flatLook = SkillRules.flatDirection(Vector3.zero, look, look)
	local dir = flatLook
	if aim then
		-- Nadie dispara a su espalda: si la mira horizontal forma más de 90° con hacia
		-- donde mira el personaje, se ignora (si alguna es casi vertical, no se revisa).
		local flatAim = Vector3.new(aim.X, 0, aim.Z)
		local flatFacing = Vector3.new(look.X, 0, look.Z)
		local checkable = flatAim.Magnitude > AIM_FACING_EPSILON
			and flatFacing.Magnitude > AIM_FACING_EPSILON
		if not checkable or flatAim.Unit:Dot(flatFacing.Unit) >= Config.WATER_AIM_MIN_FACING then
			dir = aim
		end
	end

	local targets, candidates = findTargets(player)
	local ids = AimRules.pickAimTargets(origin, dir, candidates, {
		range = Config.WATER_RANGE,
		coneDegrees = Config.WATER_AIM_CONE,
		radius = if trials[player] then Config.WATER_PRACTICE_RADIUS else Config.WATER_AIM_RADIUS,
		verticalSlack = Config.WATER_AIM_VERTICAL_SLACK,
	})

	local ignore = allCharacters()
	for _, id in ids do
		local target = targets[id]
		if CharacterQuery.isBlocked(origin, target.position, ignore) then
			continue
		end
		target.push(origin, dir, Config.WATER_PUSH)
		Net.fireAll(RemoteNames.SKILL_FEEDBACK, "Water", origin, target.position, player, true)
		Net.fireClient(RemoteNames.SKILL_FEEDBACK, player, "Hit", target.position)
		return
	end

	-- Sin acierto: el chorro llega a la primera pared o a su alcance máximo.
	local beamEnd = CharacterQuery.firstHit(origin, dir * Config.WATER_RANGE, ignore)
		or origin + dir * Config.WATER_RANGE
	Net.fireAll(RemoteNames.SKILL_FEEDBACK, "Water", origin, beamEnd, player, false)
end

-- Bate inflable: empuja a todos los zombies que tiene delante.
local function usePusher(player: Player, parts: CharacterQuery.AliveParts)
	local origin = parts.root.Position
	local look = parts.root.CFrame.LookVector

	HeldItemService.swing(player)
	-- La estela y el golpe los dibuja cada cliente (HitFx): aquí solo se avisa dónde fueron.
	Net.fireAll(RemoteNames.SKILL_FEEDBACK, "Swing", origin, look, player)
	local range = Config.PUSHER_RANGE + Config.PUSHER_LAG_SLACK
	for _, target in findPushTargets(player, parts, range, Config.PUSHER_CONE) do
		target.push(origin, look, Config.PUSHER_PUSH)
		Net.fireAll(RemoteNames.SKILL_FEEDBACK, "Bonk", target.position, look, player)
	end
end

-- Salto del zombie hacia donde mira. Las paredes las frena la física.
local function useLeap(player: Player, parts: CharacterQuery.AliveParts)
	local look = parts.root.CFrame.LookVector
	local direction = SkillRules.flatDirection(Vector3.zero, look, look)
	startMotion(
		player,
		parts.root,
		SkillRules.pushVelocity(Config.LEAP_DISTANCE, Config.LEAP_TIME, direction),
		Config.LEAP_TIME
	)
	Net.fireAll(RemoteNames.SKILL_FEEDBACK, "Leap", parts.root.Position, direction, player)
end

-- Rugido de práctica: los muñecos cercanos se estremecen.
local function releasePracticeRoar(player: Player, origin: Vector3)
	if PlayerStateService.get(player) ~= "Libre" or not CharacterQuery.getAlive(player) then
		return
	end
	for index, position in TrainingDummies.positions() do
		if (position - origin).Magnitude <= Config.ROAR_RADIUS then
			local direction = SkillRules.flatDirection(origin, position, Vector3.zAxis)
			TrainingDummies.hit(index, direction, Config.TRAINING_ROAR_ANGLE)
		end
	end
	Net.fireAll(RemoteNames.SKILL_FEEDBACK, "Roar", origin)
end

-- Termina el aviso del rugido: cansa a los humanos cercanos (ignora paredes: es un sonido).
-- Se quedan sin energía (no pueden correr ni recargan un rato) y caminan un poco más lento.
local function releaseRoar(player: Player, character: Model, origin: Vector3)
	-- Durante el aviso pudo cambiar todo: se vuelve a revisar.
	if
		player.Character ~= character
		or ReplicatedStorage:GetAttribute(Attributes.PHASE) ~= "Round"
		or InfectionService.getRol(player) ~= "Zombie"
		or PlayerStateService.get(player) ~= "Libre"
	then
		return
	end
	local parts = CharacterQuery.getAlive(player)
	if not parts then
		return
	end

	local humans: { Player } = {}
	local candidates: { SkillRules.Candidate } = {}
	for _, other in Players:GetPlayers() do
		if
			InfectionService.getRol(other) == "Humano"
			and PlayerStateService.get(other) ~= "Atrapado"
		then
			local otherParts = CharacterQuery.getAlive(other)
			if otherParts then
				table.insert(humans, other)
				table.insert(candidates, { id = #humans, position = otherParts.root.Position })
			end
		end
	end

	local look = parts.root.CFrame.LookVector
	for _, id in SkillRules.pickInCone(origin, look, candidates, Config.ROAR_RADIUS, 360) do
		MovementService.add(
			humans[id],
			SLOW_ID,
			{ walkMultiplier = Config.ROAR_SLOW_MULTIPLIER },
			Config.ROAR_SLOW_TIME
		)
		SprintService.exhaust(humans[id], Config.ROAR_EXHAUST_TIME)
	end
	Net.fireAll(RemoteNames.SKILL_FEEDBACK, "Roar", origin)
end

local function cancelWindup(player: Player)
	local thread = windups[player]
	if thread then
		windups[player] = nil
		task.cancel(thread)
	end
end

-- Rugido: el zombie avisa (se ve el área y camina más lento, sin saltar); después cansa.
local function useRoar(player: Player, parts: CharacterQuery.AliveParts)
	cancelWindup(player)
	-- Se guardan ahora: el rugido sale de donde se dibujó el aviso y del mismo personaje.
	local character = parts.character
	local origin = parts.root.Position
	MovementService.add(
		player,
		ROAR_WINDUP_ID,
		{ walkMultiplier = Config.ROAR_WINDUP_WALK, jumpOverride = 0 },
		Config.ROAR_WINDUP
	)
	Net.fireAll(RemoteNames.SKILL_FEEDBACK, "RoarWarn", origin)
	windups[player] = task.delay(Config.ROAR_WINDUP, function()
		-- Primero se olvida el hilo: así nadie intenta cancelarlo mientras corre.
		windups[player] = nil
		if trials[player] then
			releasePracticeRoar(player, origin)
		else
			releaseRoar(player, character, origin)
		end
	end)
end

local EFFECTS: { [SkillRules.SkillId]: Effect } = {
	Water = useWater,
	Pusher = usePusher,
	Leap = useLeap,
	Roar = useRoar,
}

-- El efecto de cada habilidad. No cede: el rugido espera en otro hilo.
local function runEffect(
	player: Player,
	skillId: SkillRules.SkillId,
	parts: CharacterQuery.AliveParts,
	aim: Vector3?
): nil
	if RunService:IsStudio() then
		print(("[SkillService] %s usa %s"):format(player.Name, skillId))
	end
	EFFECTS[skillId](player, parts, aim)
	-- Devuelve nil para que pcall tenga un segundo valor tipado (el error, si lo hay).
	return nil
end

-- Fuera de la ronda no quedan recargas, rugidos pendientes, empujes ni protecciones.
local function clearRound()
	for player in readyAt do
		setReadyAt(player, nil)
	end
	for player in windups do
		cancelWindup(player)
	end
	for player in motions do
		stopMotion(player)
	end
	table.clear(protectedUntil)
end

-- Equipa una habilidad en el bando al que pertenece. Solo la llaman ShopService y DevCommands;
-- no revisa la compra. `skillId` se valida igual. Vale en cualquier fase y no reinicia la recarga.
function SkillService.equip(player: Player, skillId: unknown): boolean
	if player.Parent ~= Players then
		return false
	end
	if not SkillRules.isSkillId(skillId, Config.SKILLS, Config.SKILL_ID_MAX_LENGTH) then
		return false
	end
	local id = skillId :: SkillRules.SkillId
	setEquipped(player, Config.SKILLS[id].side, id)
	return true
end

-- Presta una habilidad para practicar en el lobby (o la quita con nil). Solo la llama
-- TrainingService. Quien ya está jugando nunca tiene una prestada.
function SkillService.setTrial(player: Player, skillId: string?)
	local id: SkillRules.SkillId? = nil
	if
		player.Parent == Players
		and InfectionService.getRol(player) == nil
		and SkillRules.isSkillId(skillId, Config.SKILLS, Config.SKILL_ID_MAX_LENGTH)
	then
		id = skillId :: SkillRules.SkillId
	end
	if trials[player] == id then
		return
	end
	cancelWindup(player)
	trials[player] = id
	setReadyAt(player, nil)
	player:SetAttribute(Attributes.TRIAL_SKILL, id)
end

function SkillService.getEquipped(player: Player, side: SkillRules.Side): SkillRules.SkillId?
	local loadout = equipped[player]
	return if loadout then loadout[side] else nil
end

-- Intenta usar la habilidad equipada del bando actual. No cede (no espera nunca):
-- así dos peticiones seguidas no pueden saltarse la recarga.
-- `aim` es la dirección que manda el cliente (hostil): se limpia aquí; si no sirve, es nil.
function SkillService.tryUse(player: Player, aim: unknown?): SkillRules.SkillResult
	-- 1. En el juego y vivo.
	if player.Parent ~= Players then
		return "Dead"
	end
	local parts = CharacterQuery.getAlive(player)
	if not parts then
		return "Dead"
	end

	-- 2. Fase, bando y estado.
	local rol = InfectionService.getRol(player)
	local state = PlayerStateService.get(player)
	local trial = trials[player]
	local practicing = SkillRules.canTry(rol, state, trial)
	if not practicing then
		local result = SkillRules.canUse(
			ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?,
			rol,
			state
		)
		if result ~= "Ok" then
			return result
		end
	end

	-- 3. Dentro de un agarre no se usan habilidades.
	if GrabService.isInSession(player) then
		return "BadState"
	end

	-- 4. Recarga.
	local now = workspace:GetServerTimeNow()
	if not SkillRules.isReady(readyAt[player], now) then
		return "Cooldown"
	end

	-- 5. La habilidad equipada de su bando (o la prestada, si practica).
	local id = if rol then SkillService.getEquipped(player, rol) else trial
	if not id then
		return "BadState"
	end

	-- 6. La recarga se gasta antes del efecto.
	local cooldown = if practicing then Config.TRAINING_COOLDOWN else Config.SKILLS[id].cooldown
	setReadyAt(player, now + cooldown)

	-- 7. El efecto. Si falla, se avisa; la recarga ya se gastó.
	local aimDir = AimRules.sanitizeAim(aim, Config.WATER_AIM_MIN_Y, Config.AIM_UNIT_TOLERANCE)
	local ok, problem = pcall(runEffect, player, id, parts, aimDir)
	if not ok then
		warn(`[SkillService] falló {id} de {player.Name}: {tostring(problem)}`)
	end
	return "Ok"
end

-- Deja la habilidad lista. La usan BuffService (power-up Recarga) y DevCommands (pruebas).
function SkillService.resetCooldown(player: Player)
	setReadyAt(player, nil)
end

function SkillService.Start()
	-- El único argumento es la dirección de la mira; tryUse la valida (tipo, NaN, rango).
	Net.on(
		RemoteNames.REQUEST_SKILL,
		Config.SKILL_MAX_PER_SECOND,
		function(player: Player, aim: unknown)
			SkillService.tryUse(player, aim)
		end
	)
	-- SkillFeedback solo va del servidor al cliente: si un cliente lo dispara, se ignora.
	Net.on(RemoteNames.SKILL_FEEDBACK, Config.NET_MAX_PER_SECOND, function() end)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(function()
		if ReplicatedStorage:GetAttribute(Attributes.PHASE) ~= "Round" then
			clearRound()
		end
	end)
end

function SkillService.OnPlayerAdded(player: Player)
	-- Habilidades por defecto (la primera de cada bando), solo si ShopService aún no puso una.
	if SkillService.getEquipped(player, "Humano") == nil then
		setEquipped(player, "Humano", Config.SKILL_ORDER.Humano[1] :: SkillRules.SkillId)
	end
	if SkillService.getEquipped(player, "Zombie") == nil then
		setEquipped(player, "Zombie", Config.SKILL_ORDER.Zombie[1] :: SkillRules.SkillId)
	end

	local trove = Trove.new()
	playerTroves[player] = trove
	-- Al cambiar de bando la recarga se borra: el convertido sigue jugando de inmediato.
	trove:Connect(player:GetAttributeChangedSignal(Attributes.ROL), function()
		setReadyAt(player, nil)
		SkillService.setTrial(player, nil) -- al empezar a jugar se acaba la práctica
	end)
end

function SkillService.OnPlayerRemoving(player: Player)
	cancelWindup(player)
	stopMotion(player)
	protectedUntil[player] = nil
	equipped[player] = nil
	trials[player] = nil
	readyAt[player] = nil
	local trove = playerTroves[player]
	if trove then
		playerTroves[player] = nil
		trove:Destroy()
	end
end

return SkillService
