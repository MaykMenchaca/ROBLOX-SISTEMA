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
local ShopRules = require(ReplicatedStorage.Shared.ShopRules)
local SkillRules = require(ReplicatedStorage.Shared.SkillRules)

local STORE_BASE = "PlayerData"
-- Universe ID de producción; pendiente de N1. Con 0 todo usa el almacén "_DEV".
local PRODUCTION_GAME_ID = 0
local MAX_GRANT = 1000 -- monedas por pago, para atrapar errores
local MAX_SPEND = 10000 -- monedas por compra, para atrapar errores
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
-- Quien quiera enterarse de que los datos de un jugador ya están listos (también tras reload).
local loadedHandlers: { (Player) -> () } = {}

local DataService = {}

-- Único lugar que escribe el atributo Coins (lo lee el cliente para mostrarlo).
local function setCoins(player: Player, value: number)
	player:SetAttribute(Attributes.COINS, value)
end

-- Único lugar que escribe el atributo Owned (lo comprado, para que el cliente dibuje la tienda).
local function setOwned(player: Player, profile: Profile)
	player:SetAttribute(Attributes.OWNED, ShopRules.encodeOwned(profile.Data.Inventory))
end

-- Único lugar que escribe los atributos HumanSkin y ZombieSkin ("" = sin skin).
local function setSkinAttribute(player: Player, side: ShopRules.Side, id: string)
	local name = if side == "Humano" then Attributes.HUMAN_SKIN else Attributes.ZOMBIE_SKIN
	player:SetAttribute(name, id)
end

-- Único lugar que escribe el atributo TutorialDone (el cliente decide si empieza la práctica).
local function setTutorialDone(player: Player, done: boolean)
	player:SetAttribute(Attributes.TUTORIAL_DONE, done)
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
	setOwned(player, profile)
	setSkinAttribute(player, "Humano", profile.Data.EquippedSkin.Humano)
	setSkinAttribute(player, "Zombie", profile.Data.EquippedSkin.Zombie)
	setTutorialDone(player, profile.Data.TutorialDone)

	if RunService:IsStudio() then
		print(`[Data] {player.Name} cargado ({storeName}, mock={usingMock})`)
	end
	for _, handler in loadedHandlers do
		task.spawn(handler, player)
	end
end

-- Nombre real de un almacén: agrega "_DEV" fuera del juego de producción. Lo usa también
-- LeaderboardService, para que las pruebas nunca se mezclen con la tabla de verdad.
function DataService.storeName(base: string): string
	return DataRules.storeName(base, RunService:IsStudio(), game.GameId, PRODUCTION_GAME_ID)
end

function DataService.Init()
	storeName = DataService.storeName(STORE_BASE)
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

-- Suma una copia de un zombie coleccionable. Devuelve cuántas tiene ya, o nil si no se pudo.
-- No valida el catálogo: el id lo sortea HumanNpcService.
function DataService.addZombie(player: Player, id: string): number?
	local profile = profiles[player]
	if not profile or #id > DataRules.ID_MAX_LENGTH then
		return nil
	end
	local zombies = profile.Data.Zombies
	local copies = math.min((zombies[id] or 0) + 1, DataRules.COUNT_MAX)
	zombies[id] = copies
	if RunService:IsStudio() then
		print(`[Data] {player.Name} ganó el zombie {id} (x{copies})`)
	end
	return copies
end

-- El jugador terminó o saltó la práctica para nuevos: ya no le vuelve a salir sola.
function DataService.finishTutorial(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	profile.Data.TutorialDone = true
	setTutorialDone(player, true)
	return true
end

-- Avisa cuando los datos de un jugador terminan de cargar.
function DataService.onLoaded(handler: (player: Player) -> ())
	table.insert(loadedHandlers, handler)
end

-- Solo mira lo comprado. Lo gratis (precio 0) nunca está en el inventario: quien valide equipados
-- debe usar ShopRules.isOwned(item, DataService.owns(...)).
function DataService.owns(player: Player, kind: ShopRules.ItemKind, id: string): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	local owned = if kind == "Skin"
		then profile.Data.Inventory.Skins
		else profile.Data.Inventory.Skills
	return rawget(owned, id) == true
end

-- Cobra y entrega un artículo. No valida el catálogo: el precio lo trae ShopService.
function DataService.purchase(
	player: Player,
	kind: ShopRules.ItemKind,
	id: string,
	price: number
): boolean
	if not DataRules.isValidGrant(price, MAX_SPEND) then
		warn(`[Data] Precio no válido para {player.Name}: {price} ({id})`)
		return false
	end
	if #id > DataRules.ID_MAX_LENGTH then
		return false
	end
	local profile = profiles[player]
	if not profile or DataService.owns(player, kind, id) then
		return false
	end

	local data = profile.Data
	if data.Coins < price then
		return false
	end

	-- Cobrar y dar en el mismo paso, sin task.wait en medio: si el hilo se cortara entre los dos
	-- (o el jugador se fuera), podría perder las monedas sin recibir el artículo, o llevárselo gratis.
	data.Coins -= price
	local owned = if kind == "Skin" then data.Inventory.Skins else data.Inventory.Skills
	owned[id] = true
	setCoins(player, data.Coins)
	setOwned(player, profile)
	if RunService:IsStudio() then
		print(`[Data] {player.Name} compró {id} por {price} = {data.Coins}`)
	end
	return true
end

function DataService.getEquipped(
	player: Player,
	kind: ShopRules.ItemKind,
	side: ShopRules.Side
): string?
	local profile = profiles[player]
	if not profile then
		return nil
	end
	local equipped = if kind == "Skin"
		then profile.Data.EquippedSkin
		else profile.Data.EquippedSkill
	return equipped[side]
end

-- Guarda lo que el jugador lleva puesto. No valida el catálogo (eso es de ShopService).
function DataService.setEquipped(
	player: Player,
	kind: ShopRules.ItemKind,
	side: ShopRules.Side,
	id: string
): boolean
	if side ~= "Humano" and side ~= "Zombie" then
		return false
	end
	if typeof(id) ~= "string" or #id > DataRules.ID_MAX_LENGTH then
		return false
	end
	if kind == "Skill" and id == "" then
		return false
	end
	local profile = profiles[player]
	if not profile then
		return false
	end

	if kind == "Skin" then
		profile.Data.EquippedSkin[side] = id
		setSkinAttribute(player, side, id)
	elseif kind == "Skill" then
		profile.Data.EquippedSkill[side] = id
	else
		return false
	end
	return true
end

-- Texto con los datos del jugador, para los comandos de desarrollo.
function DataService.describe(player: Player): string
	local profile = profiles[player]
	if not profile then
		return `{player.Name}: sin datos`
	end
	local data = profile.Data
	local zombies: { string } = {}
	for id, copies in data.Zombies do
		table.insert(zombies, `{id}x{copies}`)
	end
	return `{player.Name}: Coins={data.Coins} RoundsWon={data.RoundsWon} `
		.. `Infections={data.Infections} WelcomeClaimed={data.WelcomeClaimed} TutorialDone={data.TutorialDone} `
		.. `Owned={ShopRules.encodeOwned(data.Inventory)} HumanSkin={data.EquippedSkin.Humano} `
		.. `ZombieSkin={data.EquippedSkin.Zombie} HumanSkill={data.EquippedSkill.Humano} `
		.. `ZombieSkill={data.EquippedSkill.Zombie} `
		.. `Zombies={table.concat(zombies, ",")} `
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
