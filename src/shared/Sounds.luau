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
	Whistle = table.freeze({ id = "rbxassetid://103870413623009", volume = 0.8 }),
	Hit = table.freeze({ id = "rbxassetid://91655164212683", volume = 0.4 }),
	-- Sonidos propios del bate (archivos en scripts/arte/sonidos).
	Bonk = table.freeze({ id = "rbxassetid://119915585161806", volume = 0.9 }),
	BatSwing = table.freeze({ id = "rbxassetid://123364466177614", volume = 0.5 }),
	-- Habilidades (también propios).
	WaterShot = table.freeze({ id = "rbxassetid://131706591448896", volume = 0.5 }),
	WaterSplash = table.freeze({ id = "rbxassetid://132113343331993", volume = 0.7 }),
	Leap = table.freeze({ id = "rbxassetid://76138621013092", volume = 0.6 }),
	LeapLand = table.freeze({ id = "rbxassetid://117653596294507", volume = 0.7 }),
	RoarWarn = table.freeze({ id = "rbxassetid://108018026236143", volume = 0.6 }),
	Roar = table.freeze({ id = "rbxassetid://117403225670097", volume = 0.9 }),
	-- Avisos (también propios).
	Streak = table.freeze({ id = "rbxassetid://77443916872334", volume = 0.6 }),
	Tick = table.freeze({ id = "rbxassetid://134848517870075", volume = 0.4 }),
	NearMiss = table.freeze({ id = "rbxassetid://81210225867425", volume = 0.6 }),
	SprintStart = table.freeze({ id = "rbxassetid://139129667234272", volume = 0.4 }),
	BuffPickup = table.freeze({ id = "rbxassetid://110535173875593", volume = 0.7 }),
}

return table.freeze(Sounds)
