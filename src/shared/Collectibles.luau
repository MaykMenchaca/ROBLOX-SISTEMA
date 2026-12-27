--!strict
-- Zombies coleccionables (D-24): catálogo, rarezas y reglas puras (GDD 12).
-- Un zombie nuevo = una entrada en LIST, su id en ORDER y su modelo en ServerStorage.SkinModels.
-- El sorteo lo hace solo el servidor; el cliente usa esto para mostrar nombres y probabilidades.

export type Rarity = "Comun" | "Raro" | "Epico" | "Legendario"
export type RarityInfo = {
	label: string,
	weight: number, -- parte del sorteo que le toca a toda la rareza (%)
	color: Color3,
}
export type ZombieInfo = {
	name: string,
	rarity: Rarity,
	model: string, -- nombre del modelo en ServerStorage.SkinModels
	friendsOnly: boolean?, -- true = de prueba: solo sale al dueño del juego y a sus amigos
}
export type LevelInfo = { copies: number, label: string }

local RARITIES: { [Rarity]: RarityInfo } = {
	Comun = { label = "COMÚN", weight = 60, color = Color3.fromRGB(150, 225, 120) },
	Raro = { label = "RARO", weight = 30, color = Color3.fromRGB(70, 175, 255) },
	Epico = { label = "ÉPICO", weight = 9, color = Color3.fromRGB(200, 95, 255) },
	Legendario = { label = "LEGENDARIO", weight = 1, color = Color3.fromRGB(255, 200, 40) },
}

-- Los ids se guardan en los datos del jugador: no se cambian ni se reutilizan.
local LIST: { [string]: ZombieInfo } = {
	Karateka = {
		name = "KARATEKA",
		rarity = "Comun",
		model = "ZombiePrueba",
		friendsOnly = true,
	},
	Guerrero = {
		name = "GUERRERO",
		rarity = "Raro",
		model = "Guerrero",
		friendsOnly = true,
	},
}

-- Repetidos: con estas copias tu zombie cambia de versión, sin perder ninguna.
local LEVELS: { LevelInfo } = {
	{ copies = 1, label = "NORMAL" },
	{ copies = 3, label = "DORADO" },
	{ copies = 9, label = "NEÓN" },
}

local Collectibles = {
	ORDER = table.freeze({ "Karateka", "Guerrero" }),
	LIST = LIST,
	RARITIES = RARITIES,
	LEVELS = LEVELS,
}

function Collectibles.get(id: unknown): ZombieInfo?
	if typeof(id) ~= "string" then
		return nil
	end
	return LIST[id]
end

-- Probabilidad de cada zombie (0 a 1; suman 1) si solo pueden salir los de `ids`.
-- El peso de una rareza se reparte entre sus zombies; las rarezas vacías no cuentan.
function Collectibles.chances(ids: { string }): { [string]: number }
	local perRarity: { [Rarity]: number } = {}
	for _, id in ids do
		local rarity = LIST[id].rarity
		perRarity[rarity] = (perRarity[rarity] or 0) + 1
	end
	local total = 0
	for rarity in perRarity do
		total += RARITIES[rarity].weight
	end
	local chances: { [string]: number } = {}
	for _, id in ids do
		local rarity = LIST[id].rarity
		chances[id] = RARITIES[rarity].weight / perRarity[rarity] / total
	end
	return chances
end

-- Elige un zombie con `roll`, un número al azar de 0 a 1. nil si la lista está vacía.
function Collectibles.pick(ids: { string }, roll: number): string?
	local chances = Collectibles.chances(ids)
	local sum = 0
	for _, id in ids do
		sum += chances[id]
		if roll < sum then
			return id
		end
	end
	return ids[#ids] -- roll = 1, o el redondeo de los decimales
end

-- Versión según las copias: 0 = no lo tienes, 1 = normal, 2 = dorado, 3 = neón.
function Collectibles.level(copies: number): number
	local level = 0
	for index, info in LEVELS do
		if copies >= info.copies then
			level = index
		end
	end
	return level
end

-- Las tres líneas del aviso al ganar un zombie (la última puede ir vacía).
function Collectibles.wonText(id: string, copies: number): (string, string, string)
	local info = LIST[id]
	local level = Collectibles.level(copies)
	local title = "¡OTRA VEZ!"
	if copies == 1 then
		title = "¡ZOMBIE NUEVO!"
	elseif copies == LEVELS[level].copies then
		title = `¡AHORA ES {LEVELS[level].label}!`
	end
	local following = LEVELS[level + 1]
	local progress = if following
		then `{copies} de {following.copies} para {following.label}`
		else `Ya tienes {copies}`
	return title, info.name, progress
end

return table.freeze(Collectibles)
