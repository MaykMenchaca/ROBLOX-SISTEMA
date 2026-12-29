--!strict
-- Luz del apagón: toma la luz del mapa y la vuelve una noche azul.
-- Nunca queda en negro: hay pisos de brillo para que se pueda jugar en un teléfono.

local Maps = require(script.Parent.Maps)

local NIGHT_CLOCK = 0
local MIN_BRIGHTNESS = 0.4
local MIN_EXPOSURE = -0.5
local NIGHT_AMBIENT = Color3.fromRGB(112, 118, 180)
local NIGHT_OUTDOOR = Color3.fromRGB(125, 130, 192)
local NIGHT_AIR = Color3.fromRGB(48, 52, 105)

-- Un mapa que ya es de noche (poca luz) se oscurece desde lo suyo: con los valores de arriba,
-- el apagón lo dejaría más claro que antes.
local NIGHT_MAP = 0.8 -- brillo por debajo del cual el mapa ya es de noche
local DEEP_BRIGHTNESS = 0.2
local DEEP_AMBIENT = Color3.fromRGB(58, 66, 98)
local DEEP_OUTDOOR = Color3.fromRGB(60, 70, 110)

local BlackoutRules = {}

-- Devuelve una luz nueva; no cambia la que recibe. Se hace de noche de golpe, como si alguien
-- apagara el sol: el cielo con estrellas dice "apagón" desde cualquier lado del mapa.
function BlackoutRules.darken(mood: Maps.Mood): Maps.Mood
	local dark = table.clone(mood)
	if mood.brightness < NIGHT_MAP then
		-- La hora no se toca: de noche Roblox apaga el cielo pintado del mapa.
		dark.brightness = DEEP_BRIGHTNESS
		dark.ambient = DEEP_AMBIENT
		dark.outdoorAmbient = DEEP_OUTDOOR
		return dark
	end
	dark.clockTime = NIGHT_CLOCK
	dark.brightness = math.max(mood.brightness * 0.25, MIN_BRIGHTNESS)
	dark.exposure = math.max(mood.exposure - 0.35, MIN_EXPOSURE)
	dark.ambient = mood.ambient:Lerp(NIGHT_AMBIENT, 0.85)
	dark.outdoorAmbient = mood.outdoorAmbient:Lerp(NIGHT_OUTDOOR, 0.85)
	dark.airColor = mood.airColor:Lerp(NIGHT_AIR, 0.8)
	dark.airDecay = mood.airDecay:Lerp(NIGHT_AIR, 0.8)
	return dark
end

return table.freeze(BlackoutRules)
