--!strict
-- DataService: el ÚNICO que guarda datos de los jugadores (4.4). Nadie más habla con ProfileStore
-- ni cambia el perfil o el atributo Coins: los demás servicios le piden los cambios a este.
--
-- Qué es una "sesión": al entrar, este servidor "toma" el perfil del jugador y queda marcado como
-- suyo; al salir lo guarda y lo suelta. Así dos servidores nunca escriben el mismo perfil a la vez
-- (eso duplica o borra progreso).
--
-- Si la carga falla, se expulsa al jugador: jugar con un perfil vacío podría terminar pisando
-- sus datos reales.
--
-- ProfileStore ya hace el autoguardado, el bloqueo de sesión y el guardado al apagarse el servidor
-- (BindToClose), por eso aquí no hay bucle de guardado ni BindToClose propio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local DataRules = require(ReplicatedStorage.Shared.DataRules)
local SkillRules = require(ReplicatedStorage.Shared.SkillRules)

local STORE_BASE = "PlayerData"
-- Universe ID de producción; pendiente de N1. Con 0 todo usa el almacén "_DEV".
local PRODUCTION_GAME_ID = 0
local MAX_GRANT = 1000 -- monedas por pago, para atrapar errores
local RELOAD_TIMEOUT = 10 -- segundos
-- Al pasar "Cancel", ProfileStore quita su propio límite de espera: se pone uno aquí.
local LOAD_TIMEOUT = 120 -- segundos
local LOAD_FAIL_MESSAGE = "No pudimos cargar tus datos. Vuelve a entrar en un momento."
local SESSION_END_MESSAGE = "Tus datos se abrieron en otro servidor. Vuelve a entrar."

-- Tipos mínimos de lo que usamos de ProfileStore (los de Wally no siempre llegan con --!strict).
type Signal = {
	Connect: (Signal, (...any) -> ()) -> { Disconnect: (any) -> () },
}
type Profile = {
	Data: DataRules.ProfileData,
	Reconcile: (Profile) -> (),
	AddUserId: (Profile, number) -> (),
	EndSession: (Profile) -> (),
	IsActive: (Profile) -> boolean,
	OnSessionEnd: Signal,
	OnLastSave: Signal,
}
type Store = {
	StartSessionAsync: (Store, string, { Cancel: (() -> boolean)? }?) -> Profile?,
	Mock: Store,
}

local ProfileStore = (require :: any)(ServerScriptService.ServerPackages.ProfileStore)

local store: Store? = nil
local storeName = ""
local usingMock = false
local profiles: { [Player]: Profile } = {}
-- Jugadores cuya carga está en curso (evita pedir dos sesiones a la vez para el mismo jugador).
local loading: { [Player]: true } = {}
local reloading: { [Player]: true } = {}

local DataService = {}

-- Único lugar que escribe el atributo Coins (lo lee el cliente para mostrarlo).
local function setCoins(player: Player, value: number)
	player:SetAttribute(Attributes.COINS, value)
end

local function newTemplate(): DataRules.ProfileData
	return DataRules.template(Config.SKILL_ORDER.Humano[1], Config.SKILL_ORDER.Zombie[1])
end

local function isSkillFor(side: string, id: string): boolean
	return SkillRules.isSkillId(id, Config.SKILLS, Config.SKILL_ID_MAX_LENGTH)
		and Config.SKILLS[id].side == side
end

-- Abre la sesión del jugador y deja su perfil listo. Espera (puede tardar varios segundos).
local function loadProfile(player: Player)
	local currentStore = store
	if not currentStore then
		return
	end

	loading[player] = true
	local deadline = os.clock() + LOAD_TIMEOUT
	local ok, result = pcall(function(): Profile?
		return currentStore:StartSessionAsync(tostring(player.UserId), {
			Cancel = function()
				return player.Parent ~= Players or os.clock() > deadline
			end,
		})
	end)
	loading[player] = nil

	if not ok then
		warn(`[Data] Error al cargar a {player.Name}: {result}`)
	end
	local profile: Profile? = if ok then result :: Profile? else nil
	if not profile then
		if player.Parent == Players then
			player:Kick(LOAD_FAIL_MESSAGE)
		end
		return
	end

	-- El almacén de prueba (Mock) ignora Cancel: si el jugador ya se fue, se suelta la sesión.
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	DataRules.sanitize(profile.Data :: any, newTemplate(), isSkillFor)

	profile.OnSessionEnd:Connect(function()
		-- Si el perfil ya no está en la tabla, lo cerramos nosotros (salida o recarga):
		-- no hay que tocar el perfil nuevo ni expulsar a nadie.
		if profiles[player] ~= profile then
			return
		end
		profiles[player] = nil
		-- Al apagarse el servidor ProfileStore cierra todas las sesiones: ahí no se expulsa
		-- con el aviso de "otro servidor", porque no es lo que pasó.
		if not ProfileStore.IsClosing and not reloading[player] and player.Parent == Players then
			player:Kick(SESSION_END_MESSAGE)
		end
	end)
	profiles[player] = profile
	setCoins(player, profile.Data.Coins)

	if RunService:IsStudio() then
		print(`[Data] {player.Name} cargado ({storeName}, mock={usingMock})`)
	end
end

function DataService.Init()
	storeName =
		DataRules.storeName(STORE_BASE, RunService:IsStudio(), game.GameId, PRODUCTION_GAME_ID)
	local created: Store = ProfileStore.New(storeName, newTemplate())
	-- Copia local sin publicar: datos en memoria que se borran al detener la prueba.
	usingMock = RunService:IsStudio() and game.PlaceId == 0
	store = if usingMock then created.Mock else created
end

function DataService.OnPlayerAdded(player: Player)
	loadProfile(player)
end

function DataService.OnPlayerRemoving(player: Player)
	local profile = profiles[player]
	profiles[player] = nil
	reloading[player] = nil
	if profile then
		profile:EndSession()
	end
end

function DataService.isLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

function DataService.getCoins(player: Player): number?
	local profile = profiles[player]
	return if profile then profile.Data.Coins else nil
end

-- Suma monedas. Devuelve false si la cantidad no es válida o el jugador no tiene datos cargados.
function DataService.addCoins(player: Player, amount: number, reason: string): boolean
	if not DataRules.isValidGrant(amount, MAX_GRANT) then
		warn(`[Data] Cantidad no válida para {player.Name}: {amount} ({reason})`)
		return false
	end
	local profile = profiles[player]
	if not profile then
		return false
	end

	local data = profile.Data
	data.Coins = math.min(data.Coins + amount, DataRules.COUNT_MAX)
	setCoins(player, data.Coins)
	if RunService:IsStudio() then
		print(`[Data] {player.Name} +{amount} ({reason}) = {data.Coins}`)
	end
	return true
end

-- Suma 1 a una estadística del jugador.
function DataService.increment(player: Player, stat: "RoundsWon" | "Infections"): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end

	local data = profile.Data
	if stat == "RoundsWon" then
		data.RoundsWon = math.min(data.RoundsWon + 1, DataRules.COUNT_MAX)
	elseif stat == "Infections" then
		data.Infections = math.min(data.Infections + 1, DataRules.COUNT_MAX)
	else
		return false
	end
	return true
end

-- Bono de bienvenida: una sola vez en la vida. Marca y paga en el mismo paso (sin esperas en
-- medio), así no se puede cobrar dos veces.
function DataService.claimWelcome(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or profile.Data.WelcomeClaimed then
		return false
	end
	if not DataRules.isValidGrant(amount, MAX_GRANT) then
		warn(`[Data] Bienvenida no válida para {player.Name}: {amount}`)
		return false
	end

	profile.Data.WelcomeClaimed = true
	return DataService.addCoins(player, amount, "bienvenida")
end

-- Texto con los datos del jugador, para los comandos de desarrollo.
function DataService.describe(player: Player): string
	local profile = profiles[player]
	if not profile then
		return `{player.Name}: sin datos`
	end
	local data = profile.Data
	return `{player.Name}: Coins={data.Coins} RoundsWon={data.RoundsWon} `
		.. `Infections={data.Infections} WelcomeClaimed={data.WelcomeClaimed} `
		.. `store={storeName} mock={usingMock}`
end

-- Solo Studio: cierra la sesión y la vuelve a abrir, para probar "salir y volver". Espera.
function DataService.reload(player: Player): boolean
	if not RunService:IsStudio() or loading[player] or reloading[player] then
		return false
	end

	reloading[player] = true
	local profile = profiles[player]
	profiles[player] = nil
	if profile then
		local saving = false
		local connection = profile.OnLastSave:Connect(function()
			saving = true
		end)
		profile:EndSession()
		-- ProfileStore atiende las operaciones de una misma clave en orden: la carga de abajo
		-- queda en la cola detrás de este último guardado.
		local deadline = os.clock() + RELOAD_TIMEOUT
		while not saving and os.clock() < deadline do
			task.wait(0.1)
		end
		connection:Disconnect()
	end

	if player.Parent == Players then
		loadProfile(player)
	end
	reloading[player] = nil
	return profiles[player] ~= nil
end

return DataService
