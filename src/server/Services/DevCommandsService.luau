--!strict
-- DevCommandsService: comandos de prueba SOLO para Studio.
-- Crea un BindableFunction en ServerStorage (no es un Remote: los clientes no lo ven).
-- En el juego publicado no crea nada. Uso desde la barra de comandos del servidor:
--   game.ServerStorage.DevCommands:Invoke("speed", "NombreJugador")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerStateRules = require(ReplicatedStorage.Shared.PlayerStateRules)
local BuffService = require(script.Parent.BuffService)
local DataService = require(script.Parent.DataService)
local GrabService = require(script.Parent.GrabService)
local HumanNpcService = require(script.Parent.HumanNpcService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local MapEventService = require(script.Parent.MapEventService)
local MetroService = require(script.Parent.MetroService)
local MovementService = require(script.Parent.MovementService)
local PlayerStateService = require(script.Parent.PlayerStateService)
local RescueService = require(script.Parent.RescueService)
local RewardService = require(script.Parent.RewardService)
local RoundService = require(script.Parent.RoundService)
local RoundStatsService = require(script.Parent.RoundStatsService)
local ShopService = require(script.Parent.ShopService)
local SkillService = require(script.Parent.SkillService)
local SprintService = require(script.Parent.SprintService)

local FUNCTION_NAME = "DevCommands"
local MAX_ID_LENGTH = 50
-- Id de modificador reservado: lo maneja solo PlayerStateService.
local RESERVED_ID = "State"

local HELP = table.concat({
	"Comandos:",
	"state <jugador> <Estado>",
	"reset <jugador>",
	"mod <jugador> <id> <multiplicador> [segundos]",
	"freeze <jugador> <id>",
	"unmod <jugador> <id>",
	"speed <jugador>",
	"selftest",
	"grab <zombie> <humano>",
	"grabnow <zombie>  (como el botón AGARRAR; responde Ok, Miss, Cooldown...)",
	"struggle <jugador>",
	"rescue <rescatador>",
	"grabs",
	"skill <jugador> [skillId]  (usa la del bando actual; skillId la equipa sin revisar compra: solo pruebas; del otro bando solo se equipa)",
	"buy <jugador> <itemId>  (compra como el cliente; responde Ok, Closed, Unknown, NoData, Owned o NotEnough)",
	"equip <jugador> <itemId>  (equipa; la skin puesta se quita)",
	"skillready <jugador>  (borra la recarga)",
	"stats  (rescates y conversiones de la ronda)",
	"zombie <jugador>  (siempre entre los zombies iniciales)",
	"zombie off  (vuelve al sorteo normal)",
	"solo on|off  (rondas con una sola persona; usa zombie <jugador> para empezar de zombie)",
	"npcs  (dónde están los humanos del mapa y qué hacen)",
	"mode stampede|infection|off  (fija el modo de la próxima ronda)",
	"map <Ciudad|Esmeralda|Arcade|Pueblo|Hospital|Salon>|off  (fija el mapa de las próximas rondas; sin ronda en marcha)",
	"week add <jugador> <rescates> <atrapados>  (suma a los mejores de la semana)",
	"week next|now  (salta a la semana que viene o vuelve a la de hoy)",
	"event start|stop  (corre o corta ya el evento del mapa puesto, haya ronda o no)",
	"metro now  (el aviso del metro empieza ya)",
	"coins <jugador> <n>  (suma monedas; entero de 1 a 1000)",
	"data <jugador>  (monedas, estadísticas y almacén)",
	"datareload <jugador>  (cierra y vuelve a abrir sus datos: como salir y volver)",
	"group <jugador> on|off|auto  (fuerza el bono de grupo para probar)",
	"buffnow [tipo]  (crea ya un power-up en la ronda: Energy, Shield, Recharge o Scent)",
	"buff <tipo> <jugador>  (aplica el efecto; debe ser de su bando)",
	"exhaust <jugador> [segundos]  (lo deja sin energía, como el rugido)",
	`El id "{RESERVED_ID}" es de PlayerStateService: no se puede usar en mod, freeze ni unmod.`,
}, "\n")

local DevCommandsService = {}

local bindable: BindableFunction? = nil

-- Busca un jugador por nombre exacto; devuelve nil si no existe.
local function findPlayer(name: unknown): Player?
	if typeof(name) ~= "string" or name == "" then
		return nil
	end
	local found = Players:FindFirstChild(name)
	if found and found:IsA("Player") then
		return found
	end
	return nil
end

-- Convierte a número finito >= 0, o nil.
local function toNumber(value: unknown): number?
	local n = tonumber(value)
	if n == nil or n ~= n or math.abs(n) == math.huge or n < 0 then
		return nil
	end
	return n
end

-- Un id válido es un texto no vacío y corto, y no es el reservado "State".
local function validId(id: unknown): string?
	if typeof(id) == "string" and id ~= "" and #id <= MAX_ID_LENGTH and id ~= RESERVED_ID then
		return id
	end
	return nil
end

local function isKnownState(state: unknown): boolean
	for _, known in PlayerStateRules.ALL_STATES do
		if known == state then
			return true
		end
	end
	return false
end

local function run(command: unknown, a: unknown, b: unknown, c: unknown, d: unknown): string
	if typeof(command) ~= "string" then
		return HELP
	end

	if command == "selftest" then
		local SelfTests = require(script.Parent.Parent.Dev.SelfTests)
		local passed, total = SelfTests.run()
		return `{passed}/{total}`
	end

	if command == "grabs" then
		local lines: { string } = {}
		local now = workspace:GetServerTimeNow()
		for _, info in GrabService.listSessions() do
			table.insert(
				lines,
				("%s -> %s: %.1f s"):format(
					info.zombie.Name,
					info.victim.Name,
					math.max(0, info.endsAt - now)
				)
			)
		end
		if #lines == 0 then
			return "sin agarres"
		end
		return table.concat(lines, "\n")
	end

	if command == "npcs" then
		return HumanNpcService.describe()
	end

	if command == "solo" then
		if a ~= "on" and a ~= "off" then
			return HELP
		end
		RoundService.setSoloTest(a == "on")
		return `solo: {a}`
	end

	if command == "stats" then
		return RoundStatsService.describe()
	end

	if command == "map" then
		local id = if typeof(a) == "string" and a ~= "off" then a else nil
		if not RoundService.setForcedMap(id) then
			return "no se pudo: hay ronda en marcha o el mapa no existe"
		end
		return `mapa fijo: {id or "ninguno (al azar)"}`
	end

	if command == "event" then
		if a == "start" then
			return if MapEventService.force()
				then "evento: aviso en marcha"
				else "este mapa no tiene evento o le faltan las piezas"
		elseif a == "stop" then
			MapEventService.cancel()
			return "evento: cortado"
		end
		return HELP
	end

	if command == "week" then
		if a == "next" or a == "now" then
			LeaderboardService.setTestWeeks(if a == "next" then 1 else 0)
			return `semana: {a}`
		end
		local target, rescues, catches = findPlayer(b), toNumber(c), toNumber(d)
		if a ~= "add" or not target or not rescues or not catches then
			return HELP
		end
		LeaderboardService.add(target, "Rescues", math.floor(rescues))
		LeaderboardService.add(target, "Catches", math.floor(catches))
		LeaderboardService.finishRound()
		return "sumado: la tabla cambia en unos segundos"
	end

	if command == "metro" then
		if a ~= "now" then
			return HELP
		end
		return if MetroService.callNow()
			then "metro: aviso en marcha"
			else "este mapa no tiene dos paradas"
	end

	if command == "zombie" and (a == nil or a == "off") then
		RoundService.setForcedZombie(nil)
		return "zombie fijo: apagado (sorteo normal)"
	end

	if command == "mode" then
		if a == "off" then
			RoundService.setForcedMode(nil)
			return "modo fijo: apagado (se alterna)"
		end
		if a ~= "stampede" and a ~= "infection" then
			return HELP
		end
		RoundService.setForcedMode(if a == "stampede" then "Stampede" else "Infection")
		return `modo fijo: {a} desde la próxima ronda (Estampida necesita 3 jugadores y zonas)`
	end

	if command == "buffnow" then
		return BuffService.forceSpawn(a) or "sin ronda o sin punto libre"
	end

	if command == "buff" then
		local taker = findPlayer(b)
		if not taker then
			return HELP
		end
		return if BuffService.give(taker, a) then "ok" else "no puede"
	end

	local player = findPlayer(a)
	if not player then
		return HELP
	end

	if command == "coins" then
		local amount = toNumber(b)
		if not amount then
			return HELP
		end
		-- DataService valida el resto: entero y dentro del máximo por pago.
		local ok = DataService.addCoins(player, amount, "Prueba")
		return `{ok} monedas={DataService.getCoins(player)}`
	elseif command == "data" then
		return DataService.describe(player)
	elseif command == "datareload" then
		DataService.reload(player) -- espera hasta que se guarde y se vuelva a cargar
		return DataService.describe(player)
	elseif command == "group" then
		if b ~= "on" and b ~= "off" and b ~= "auto" then
			return HELP
		end
		local forced: boolean? = nil -- "auto": vuelve a lo real
		if b ~= "auto" then
			forced = b == "on"
		end
		return tostring(RewardService.setForcedGroupMember(player, forced))
	end

	if command == "zombie" then
		RoundService.setForcedZombie(player)
		return `zombie fijo: {player.Name} desde la próxima ronda`
	end

	if command == "grab" then
		local human = findPlayer(b)
		if not human then
			return HELP
		end
		return tostring(GrabService.tryStart(player, human))
	elseif command == "grabnow" then
		return GrabService.tryGrab(player)
	elseif command == "struggle" then
		return tostring(GrabService.struggle(player))
	elseif command == "skill" then
		if b ~= nil and not SkillService.equip(player, b) then
			return HELP
		end
		return SkillService.tryUse(player)
	elseif command == "buy" then
		return ShopService.tryBuy(player, b)
	elseif command == "equip" then
		return ShopService.tryEquip(player, b)
	elseif command == "skillready" then
		SkillService.resetCooldown(player)
		return "ok"
	elseif command == "rescue" then
		local victim = RescueService.tryRescue(player)
		return if victim then victim.Name else "false"
	elseif command == "state" then
		if not isKnownState(b) then
			return HELP
		end
		return tostring(PlayerStateService.trySet(player, b :: any))
	elseif command == "reset" then
		PlayerStateService.reset(player)
		return "ok"
	elseif command == "mod" then
		local id = validId(b)
		local multiplier = toNumber(c)
		if not id or not multiplier then
			return HELP
		end
		local seconds: number? = nil
		if d ~= nil then
			seconds = toNumber(d)
			if not seconds then
				return HELP
			end
		end
		return tostring(MovementService.add(player, id, { walkMultiplier = multiplier }, seconds))
	elseif command == "freeze" then
		local id = validId(b)
		if not id then
			return HELP
		end
		return tostring(MovementService.add(player, id, { walkOverride = 0, jumpOverride = 0 }))
	elseif command == "unmod" then
		local id = validId(b)
		if not id then
			return HELP
		end
		MovementService.remove(player, id)
		return "ok"
	elseif command == "exhaust" then
		local seconds = if b ~= nil then toNumber(b) else Config.ROAR_EXHAUST_TIME
		if not seconds then
			return HELP
		end
		SprintService.exhaust(player, math.clamp(seconds, 0, 30))
		return "ok"
	elseif command == "speed" then
		return `State={tostring(PlayerStateService.get(player))} walk={MovementService.getWalkSpeed(
			player
		)} jump={MovementService.getJumpHeight(player)}`
	end
	return HELP
end

function DevCommandsService.Init()
	if not RunService:IsStudio() then
		return
	end
	local previous = ServerStorage:FindFirstChild(FUNCTION_NAME)
	if previous then
		previous:Destroy()
	end
	local created = Instance.new("BindableFunction")
	created.Name = FUNCTION_NAME
	created.Parent = ServerStorage
	bindable = created
end

function DevCommandsService.Start()
	local current = bindable
	if not current then
		return
	end
	current.OnInvoke = function(
		command: unknown,
		a: unknown,
		b: unknown,
		c: unknown,
		d: unknown
	): string
		local ok, result = pcall(run, command, a, b, c, d)
		local message = if ok then tostring(result) else `error: {tostring(result)}`
		print("[DevCommands]", message)
		return message
	end
end

return DevCommandsService
