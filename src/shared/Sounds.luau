--!strict
-- Sonidos del juego: agarre (3.5), habilidades y avisos.
-- id vacío = no suena y no falla. IDs elegidos por el equipo (2026-12-07) en la Creator Store;
-- solo audio, nunca modelos con scripts.
-- `id` va con la forma "rbxassetid://123"; `volume` de 0 a 1.

export type SoundName =
	"Grab"
	| "Struggle"
	| "Convert"
	| "Rescue"
	| "Whistle"
	| "Hit"
	| "Bonk"
	| "BatSwing"
	| "WaterShot"
	| "WaterSplash"
	| "Leap"
	| "LeapLand"
	| "RoarWarn"
	| "Roar"
	| "Streak"
	| "Tick"
	| "NearMiss"
	| "SprintStart"
	| "BuffPickup"
export type SoundInfo = { id: string, volume: number }

local Sounds: { [SoundName]: SoundInfo } = {
	Grab = table.freeze({ id = "rbxassetid://121066883602737", volume = 0.6 }),
	Struggle = table.freeze({ id = "rbxassetid://9118742207", volume = 0.3 }),
	Convert = table.freeze({ id = "rbxassetid://127809799844346", volume = 0.7 }),
	Rescue = table.freeze({ id = "rbxassetid://99465753537158", volume = 0.8 }),
	Whistle = table.freeze({ id = "", volume = 0.8 }),
	Hit = table.freeze({ id = "", volume = 0.4 }),
	-- Sonidos propios del bate (archivos en scripts/arte/sonidos).
	Bonk = table.freeze({ id = "rbxassetid://119915585161806", volume = 0.9 }),
	BatSwing = table.freeze({ id = "rbxassetid://123364466177614", volume = 0.5 }),
	-- Habilidades (también propios).
	WaterShot = table.freeze({ id = "", volume = 0.5 }),
	WaterSplash = table.freeze({ id = "", volume = 0.7 }),
	Leap = table.freeze({ id = "", volume = 0.6 }),
	LeapLand = table.freeze({ id = "", volume = 0.7 }),
	RoarWarn = table.freeze({ id = "", volume = 0.6 }),
	Roar = table.freeze({ id = "", volume = 0.9 }),
	-- Avisos (también propios).
	Streak = table.freeze({ id = "", volume = 0.6 }),
	Tick = table.freeze({ id = "", volume = 0.4 }),
	NearMiss = table.freeze({ id = "", volume = 0.6 }),
	SprintStart = table.freeze({ id = "", volume = 0.4 }),
	BuffPickup = table.freeze({ id = "", volume = 0.7 }),
}

return table.freeze(Sounds)
