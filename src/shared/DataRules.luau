--!strict
-- Reglas puras del perfil del jugador (sin require y sin servicios de Roblox, para probarlas con SelfTests).
--
-- "Esquema" es la forma que debe tener lo que guardamos de cada jugador: qué campos hay, de qué tipo y
-- con qué valor empiezan. SCHEMA_VERSION sube cuando esa forma cambia, para saber cómo leer datos viejos.

local DataRules = {}

export type SidePair = { Humano: string, Zombie: string }

export type ProfileData = {
	SchemaVersion: number,
	Coins: number,
	RoundsWon: number,
	Infections: number,
	WelcomeClaimed: boolean,
	TutorialDone: boolean,
	Inventory: { Skins: { [string]: boolean }, Skills: { [string]: boolean } },
	EquippedSkin: SidePair,
	EquippedSkill: SidePair,
	Zombies: { [string]: number }, -- copias de cada zombie coleccionable (desde la versión 2)
}

DataRules.SCHEMA_VERSION = 2
-- Tope de monedas y contadores.
DataRules.COUNT_MAX = 1e9
-- Largo máximo del identificador de una skin o habilidad.
DataRules.ID_MAX_LENGTH = 32

local SIDES = { "Humano", "Zombie" }
local COUNTERS = { "Coins", "RoundsWon", "Infections" }
local FLAGS = { "WelcomeClaimed", "TutorialDone" }
local INVENTORY_KINDS = { "Skins", "Skills" }

-- Perfil de un jugador nuevo. Devuelve tablas nuevas en cada llamada: si dos jugadores
-- compartieran una tabla, los cambios de uno aparecerían en el otro.
function DataRules.template(humanSkill: string, zombieSkill: string): ProfileData
	return {
		SchemaVersion = DataRules.SCHEMA_VERSION,
		Coins = 0,
		RoundsWon = 0,
		Infections = 0,
		WelcomeClaimed = false,
		TutorialDone = false,
		Inventory = { Skins = {}, Skills = {} },
		EquippedSkin = { Humano = "", Zombie = "" },
		EquippedSkill = { Humano = humanSkill, Zombie = zombieSkill },
		Zombies = {},
	}
end

-- El almacén real solo se usa en la experiencia de producción publicada; todo lo demás va a "_DEV".
function DataRules.storeName(
	base: string,
	isStudio: boolean,
	gameId: number,
	productionGameId: number
): string
	if not isStudio and productionGameId ~= 0 and gameId == productionGameId then
		return base
	end
	return base .. "_DEV"
end

-- ¿Es una cantidad de monedas que se puede entregar? Número entero entre 1 y max.
function DataRules.isValidGrant(amount: unknown, max: number): boolean
	if typeof(amount) ~= "number" then
		return false
	end
	-- NaN es el único número distinto de sí mismo; el infinito queda fuera por el máximo.
	if amount ~= amount then
		return false
	end
	return amount >= 1 and amount <= max and amount == math.floor(amount)
end

local function isShortString(value: unknown): boolean
	return typeof(value) == "string" and #value <= DataRules.ID_MAX_LENGTH
end

-- Revisa un perfil cargado y devuelve cuántos arreglos hizo.
-- Se arregla en el lugar (sin crear otra tabla) porque ProfileStore guarda justo esa tabla:
-- una copia arreglada se perdería. Se llama después de Reconcile, que solo agrega los campos
-- que faltan y no corrige los que tienen un valor inválido.
function DataRules.sanitize(
	data: { [string]: any },
	defaults: ProfileData,
	isSkillFor: (side: string, id: string) -> boolean
): number
	local fixes = 0

	-- Una versión mayor se respeta: la escribió un servidor con código más nuevo.
	local version: unknown = data.SchemaVersion
	if typeof(version) ~= "number" or not (version >= DataRules.SCHEMA_VERSION) then
		data.SchemaVersion = DataRules.SCHEMA_VERSION
		fixes += 1
	end

	for _, key in COUNTERS do
		local value: unknown = data[key]
		local clean = 0
		-- `value >= 0` es falso con NaN.
		if typeof(value) == "number" and value >= 0 and value < math.huge then
			clean = math.min(math.floor(value), DataRules.COUNT_MAX)
		end
		if value ~= clean then
			data[key] = clean
			fixes += 1
		end
	end

	for _, key in FLAGS do
		if typeof(data[key]) ~= "boolean" then
			data[key] = false
			fixes += 1
		end
	end

	if typeof(data.Inventory) ~= "table" then
		data.Inventory = { Skins = {}, Skills = {} }
		fixes += 1
	end
	for _, kind in INVENTORY_KINDS do
		local owned: any = data.Inventory[kind]
		if typeof(owned) ~= "table" then
			data.Inventory[kind] = {}
			fixes += 1
			continue
		end
		-- En Luau se puede borrar (poner nil) una clave mientras se recorre la tabla.
		for id: unknown, has: unknown in owned :: { [any]: unknown } do
			if not isShortString(id) or has ~= true then
				owned[id] = nil
				fixes += 1
			end
		end
	end

	if typeof(data.EquippedSkin) ~= "table" then
		data.EquippedSkin = { Humano = "", Zombie = "" }
		fixes += 1
	end
	for _, side in SIDES do
		if not isShortString(data.EquippedSkin[side]) then
			data.EquippedSkin[side] = ""
			fixes += 1
		end
	end

	if typeof(data.EquippedSkill) ~= "table" then
		data.EquippedSkill = table.clone(defaults.EquippedSkill)
		fixes += 1
	end
	for _, side in SIDES do
		local id: unknown = data.EquippedSkill[side]
		if typeof(id) ~= "string" or not isSkillFor(side, id) then
			data.EquippedSkill[side] = (defaults.EquippedSkill :: any)[side]
			fixes += 1
		end
	end

	-- Un perfil de la versión 1 llega sin esta tabla: Reconcile la agrega vacía.
	if typeof(data.Zombies) ~= "table" then
		data.Zombies = {}
		fixes += 1
	end
	for id: unknown, copies: unknown in data.Zombies :: { [any]: unknown } do
		if not isShortString(id) or not DataRules.isValidGrant(copies, DataRules.COUNT_MAX) then
			data.Zombies[id] = nil
			fixes += 1
		end
	end

	return fixes
end

return DataRules
