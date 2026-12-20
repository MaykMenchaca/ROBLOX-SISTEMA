--!strict
-- Sonidos del agarre (3.5).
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
	-- id vacío hasta elegir un silbato de la Creator Store (solo audio).
	Whistle = table.freeze({ id = "", volume = 0.8 }),
	-- ids vacíos hasta elegir sonidos de la Creator Store (solo audio).
	Hit = table.freeze({ id = "", volume = 0.7 }),
	-- Sonidos propios del bate (archivos en scripts/arte/sonidos).
	Bonk = table.freeze({ id = "rbxassetid://119915585161806", volume = 0.9 }),
	BatSwing = table.freeze({ id = "rbxassetid://123364466177614", volume = 0.5 }),
	-- ids vacíos hasta elegir sonidos de la Creator Store (solo audio).
	Streak = table.freeze({ id = "", volume = 0.6 }),
	Tick = table.freeze({ id = "", volume = 0.4 }),
	NearMiss = table.freeze({ id = "", volume = 0.6 }),
	SprintStart = table.freeze({ id = "", volume = 0.6 }),
	BuffPickup = table.freeze({ id = "", volume = 0.7 }),
}

return table.freeze(Sounds)
