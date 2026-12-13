--!strict
-- SkillService: dueño de qué habilidad tiene equipada cada jugador y de su recarga (4.8).
-- El cliente solo pide "usar" (sin argumentos) o "equipar esta"; el servidor decide si
-- se puede, con su propia fase, bando, estado y reloj.
-- Los atributos HumanSkill, ZombieSkill y SkillReadyAt solo se escriben aquí.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local SkillRules = require(ReplicatedStorage.Shared.SkillRules)
local Trove = require(ReplicatedStorage.Packages.Trove)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local Net = require(script.Parent.Parent.Net)
local GrabService = require(script.Parent.GrabService)
local InfectionService = require(script.Parent.InfectionService)
local PlayerStateService = require(script.Parent.PlayerStateService)

type TroveObject = typeof(Trove.new())
type Loadout = { [SkillRules.Side]: SkillRules.SkillId }

local equipped: { [Player]: Loadout } = {}
-- Hora (workspace:GetServerTimeNow) a partir de la cual se puede volver a usar.
local readyAt: { [Player]: number? } = {}
local playerTroves: { [Player]: TroveObject } = {}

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

-- El efecto de cada habilidad. Todavía no hace nada en el juego (llega en la Task 3).
local function runEffect(
	player: Player,
	skillId: SkillRules.SkillId,
	_parts: CharacterQuery.AliveParts
): nil
	if RunService:IsStudio() then
		print(("[SkillService] %s usa %s"):format(player.Name, skillId))
	end
	-- Devuelve nil para que pcall tenga un segundo valor tipado (el error, si lo hay).
	return nil
end

-- Fuera de la ronda nadie conserva recargas.
local function clearRound()
	for player in readyAt do
		setReadyAt(player, nil)
	end
end

-- Equipa una habilidad en el bando al que pertenece. `skillId` puede venir del cliente,
-- así que se valida. Vale en cualquier fase y no reinicia la recarga.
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

function SkillService.getEquipped(player: Player, side: SkillRules.Side): SkillRules.SkillId?
	local loadout = equipped[player]
	return if loadout then loadout[side] else nil
end

-- Intenta usar la habilidad equipada del bando actual. No cede (no espera nunca):
-- así dos peticiones seguidas no pueden saltarse la recarga.
function SkillService.tryUse(player: Player): SkillRules.SkillResult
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
	local result = SkillRules.canUse(
		ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?,
		rol,
		PlayerStateService.get(player)
	)
	if result ~= "Ok" then
		return result
	end
	if not rol then
		return "NoRol"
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

	-- 5. La habilidad equipada de su bando.
	local id = SkillService.getEquipped(player, rol)
	if not id then
		return "BadState"
	end

	-- 6. La recarga se gasta antes del efecto.
	setReadyAt(player, now + Config.SKILLS[id].cooldown)

	-- 7. El efecto. Si falla, se avisa; la recarga ya se gastó.
	local ok, problem = pcall(runEffect, player, id, parts)
	if not ok then
		warn(`[SkillService] falló {id} de {player.Name}: {tostring(problem)}`)
	end
	return "Ok"
end

-- Deja la habilidad lista. Solo para DevCommands (pruebas en Studio).
function SkillService.resetCooldown(player: Player)
	setReadyAt(player, nil)
end

function SkillService.Start()
	-- El manejador IGNORA cualquier argumento: solo importa quién lo manda.
	Net.on(RemoteNames.REQUEST_SKILL, Config.SKILL_MAX_PER_SECOND, function(player: Player)
		SkillService.tryUse(player)
	end)
	Net.on(
		RemoteNames.REQUEST_EQUIP_SKILL,
		Config.SKILL_EQUIP_MAX_PER_SECOND,
		function(player: Player, skillId: unknown)
			SkillService.equip(player, skillId)
		end
	)
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(function()
		if ReplicatedStorage:GetAttribute(Attributes.PHASE) ~= "Round" then
			clearRound()
		end
	end)
end

function SkillService.OnPlayerAdded(player: Player)
	-- Habilidades por defecto: la primera de cada bando.
	setEquipped(player, "Humano", Config.SKILL_ORDER.Humano[1] :: SkillRules.SkillId)
	setEquipped(player, "Zombie", Config.SKILL_ORDER.Zombie[1] :: SkillRules.SkillId)

	local trove = Trove.new()
	playerTroves[player] = trove
	-- Al cambiar de bando la recarga se borra: el convertido sigue jugando de inmediato.
	trove:Connect(player:GetAttributeChangedSignal(Attributes.ROL), function()
		setReadyAt(player, nil)
	end)
end

function SkillService.OnPlayerRemoving(player: Player)
	equipped[player] = nil
	readyAt[player] = nil
	local trove = playerTroves[player]
	if trove then
		playerTroves[player] = nil
		trove:Destroy()
	end
end

return SkillService
