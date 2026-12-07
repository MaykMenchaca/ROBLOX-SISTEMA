--!strict
-- Sonidos del agarre (3.5).
-- id vacío = no suena y no falla; los IDs se eligen en la biblioteca de audio de Roblox
-- (efectos subidos por Roblox), nunca modelos con scripts.
-- `id` va con la forma "rbxassetid://123"; `volume` de 0 a 1.

export type SoundName = "Grab" | "Struggle" | "Convert" | "Rescue"
export type SoundInfo = { id: string, volume: number }

local Sounds: { [SoundName]: SoundInfo } = {
	Grab = table.freeze({ id = "", volume = 0.6 }),
	Struggle = table.freeze({ id = "", volume = 0.3 }),
	Convert = table.freeze({ id = "", volume = 0.7 }),
	Rescue = table.freeze({ id = "", volume = 0.8 }),
}

return table.freeze(Sounds)
