--!strict
-- Reglas puras de la tabla "Mejores de la semana" (sin servicios de Roblox, para probarlas con SelfTests).
--
-- Cómo se reinicia sola: cada semana tiene su propio número y su propio almacén. Al cambiar la
-- semana se empieza a escribir y a leer en uno nuevo, que está vacío; no hay que borrar nada.

export type Category = "Rescues" | "Catches"
export type Entry = { id: number, score: number }

local WeeklyRules = {}

WeeklyRules.CATEGORIES = table.freeze({ "Rescues", "Catches" } :: { Category })

local DAY = 86400
local WEEK = 7 * DAY
-- El tiempo de Unix empezó un jueves: con 3 días más, las semanas empiezan en lunes (hora UTC).
local MONDAY_SHIFT = 3 * DAY
local KEY_PREFIX = "User_"

-- Número de la semana de esa hora de Unix (segundos).
function WeeklyRules.week(now: number): number
	return (now + MONDAY_SHIFT) // WEEK
end

-- Segundos que faltan para que empiece la siguiente.
function WeeklyRules.secondsLeft(now: number): number
	return WEEK - (now + MONDAY_SHIFT) % WEEK
end

-- Almacén de una semana. `base` ya dice si es de pruebas o el de verdad.
function WeeklyRules.storeName(base: string, category: Category, week: number): string
	return `{base}_{category}_{week}`
end

-- La llave lleva el número del jugador para que Roblox pueda borrar sus datos si lo pide.
function WeeklyRules.key(userId: number): string
	return KEY_PREFIX .. string.format("%d", userId)
end

function WeeklyRules.userIdOf(key: unknown): number?
	if typeof(key) ~= "string" then
		return nil
	end
	local digits = string.match(key, `^{KEY_PREFIX}(%-?%d+)$`)
	return if digits then tonumber(digits) else nil
end

-- De mayor a menor, sin ceros y con un tope de lugares. En empate va primero el número menor,
-- para que el orden no brinque entre una lectura y otra.
function WeeklyRules.rank(entries: { Entry }, max: number): { Entry }
	local ranked: { Entry } = {}
	for _, entry in entries do
		if entry.score > 0 then
			table.insert(ranked, entry)
		end
	end
	table.sort(ranked, function(a, b)
		return if a.score == b.score then a.id < b.id else a.score > b.score
	end)
	for i = #ranked, max + 1, -1 do
		ranked[i] = nil
	end
	return ranked
end

-- "3 d 4 h", "5 h 10 min" o "8 min".
function WeeklyRules.timeText(seconds: number): string
	local minutes = math.max(1, math.ceil(seconds / 60))
	local days, hours = minutes // 1440, minutes % 1440 // 60
	if days > 0 then
		return `{days} d {hours} h`
	elseif hours > 0 then
		return `{hours} h {minutes % 60} min`
	end
	return `{minutes} min`
end

return WeeklyRules
