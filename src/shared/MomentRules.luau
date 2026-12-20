--!strict
-- Reglas puras de los momentos de emoción (rachas, "¡por poco!", cuenta final).
-- Sin require ni servicios: así se prueban en SelfTests.

export type MomentKind = "Rescue" | "Converted" | "NearMiss"

local MomentRules = {}

-- Valida lo que llega por el remote: tipo conocido y conteo entero entre 0 y maxCount.
function MomentRules.readMoment(
	kind: unknown,
	count: unknown,
	maxCount: number
): (MomentKind?, number)
	local validKind: MomentKind
	if kind == "Rescue" then
		validKind = "Rescue"
	elseif kind == "Converted" then
		validKind = "Converted"
	elseif kind == "NearMiss" then
		validKind = "NearMiss"
	else
		return nil, 0
	end
	if typeof(count) ~= "number" then
		return nil, 0
	end
	local n: number = count
	-- n ~= n descarta NaN; math.huge cae por el tope.
	if n ~= n or n < 0 or n > maxCount or n ~= math.floor(n) then
		return nil, 0
	end
	return validKind, n
end

-- Texto de la racha; nil si no hay nada nuevo que anunciar.
function MomentRules.streakText(kind: MomentKind, count: number): string?
	if kind == "Rescue" and count >= 2 then
		return `¡x{count} RESCATES!`
	elseif kind == "Converted" and count >= 2 then
		return `¡x{count} CONVERSIONES!`
	end
	return nil
end

-- Color de la racha: sube con el conteo y se queda en el último de la paleta.
function MomentRules.streakColor(count: number, palette: { Color3 }): Color3
	return palette[math.clamp(count - 1, 1, #palette)]
end

-- ¿La barra estaba lo bastante llena para decir "¡por poco!"?
function MomentRules.isNearMiss(progress: number, threshold: number): boolean
	return progress == progress and progress >= threshold
end

-- Número de la cuenta final, o nil si no toca contar.
-- En Estampida solo cuenta durante un cruce (el descanso también usa TimeLeft).
function MomentRules.countdownNumber(
	phase: string?,
	mode: string?,
	crossTarget: string?,
	timeLeft: number?,
	from: number
): number?
	if phase ~= "Round" or timeLeft == nil then
		return nil
	end
	if mode == "Stampede" and (crossTarget == nil or crossTarget == "") then
		return nil
	end
	if timeLeft ~= timeLeft or timeLeft ~= math.floor(timeLeft) then
		return nil
	end
	if timeLeft < 1 or timeLeft > from then
		return nil
	end
	return timeLeft
end

return table.freeze(MomentRules)
