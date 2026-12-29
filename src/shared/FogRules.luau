--!strict
-- Reglas puras de la niebla: cómo se cierra la luz del mapa y cómo se mece la campana de aviso.
-- Todo sale de la hora del servidor, así todos ven lo mismo. Números: propuesta hasta el playtest.

local Maps = require(script.Parent.Maps)

-- Con esta densidad, a unos 35 studs aún se distingue una persona y a 90 ya casi no.
local FOG_DENSITY = 0.62
local FOG_HAZE = 2.6
local FOG_COLOR = Color3.fromRGB(150, 170, 205)
local FOG_DECAY = Color3.fromRGB(110, 128, 165)
local COLOR_MIX = 0.85 -- cuánto se acerca al color de la niebla (fracción)
local BRIGHTNESS_FACTOR = 0.85
local MIN_BRIGHTNESS = 0.4

local BELL_SWING = math.rad(32) -- lo más que se inclina a cada lado (radianes)
local BELL_PERIOD = 1.5 -- segundos por vaivén
local BELL_AFTER = 4 -- segundos que sigue sonando ya empezado el evento
local BELL_FADE = 1.5 -- segundos finales en los que se va deteniendo

local FogRules = {}

-- Devuelve una luz nueva con la niebla cerrada; no cambia la que recibe.
function FogRules.thicken(mood: Maps.Mood): Maps.Mood
	local fog = table.clone(mood)
	fog.brightness = math.max(mood.brightness * BRIGHTNESS_FACTOR, MIN_BRIGHTNESS)
	fog.airDensity = math.max(mood.airDensity, FOG_DENSITY)
	fog.airHaze = math.max(mood.airHaze, FOG_HAZE)
	fog.airColor = mood.airColor:Lerp(FOG_COLOR, COLOR_MIX)
	fog.airDecay = mood.airDecay:Lerp(FOG_DECAY, COLOR_MIX)
	return fog
end

-- Inclinación de la campana (radianes). `warning` = segundos de aviso antes de `startsAt`.
-- Empieza y termina en 0, y vale 0 fuera de tiempo.
function FogRules.bellAngle(now: number, startsAt: number, warning: number): number
	local elapsed = now - (startsAt - warning)
	local left = startsAt + BELL_AFTER - now
	if elapsed <= 0 or left <= 0 then
		return 0
	end
	local strength = math.min(1, left / BELL_FADE)
	return BELL_SWING * strength * math.sin(2 * math.pi * elapsed / BELL_PERIOD)
end

-- Número de la última campanada (0 = ninguna). Suena una por vaivén, al llegar a un lado.
function FogRules.bellStrike(now: number, startsAt: number, warning: number): number
	local elapsed = now - (startsAt - warning)
	if elapsed <= 0 or now >= startsAt + BELL_AFTER then
		return 0
	end
	return math.floor(elapsed / BELL_PERIOD - 0.25) + 1
end

return table.freeze(FogRules)
