--!strict
-- Animaciones de las habilidades y del agarre (más emoción).
-- id vacío = no se reproduce y no falla. Roblox solo deja usar animaciones del mismo
-- dueño del juego: hay que subirlas desde la cuenta que lo publica y pegar aquí su id.
-- `id` va con la forma "rbxassetid://123".

export type AnimationName =
	"WaterAim"
	| "WaterShoot"
	| "BatSwing"
	| "ZombieGrab"
	| "ZombieLeap"
	| "ZombieRoar"
export type AnimationInfo = { id: string }

local Animations: { [AnimationName]: AnimationInfo } = {
	-- Vacíos hasta subir las animaciones propias.
	WaterAim = table.freeze({ id = "" }),
	WaterShoot = table.freeze({ id = "" }),
	BatSwing = table.freeze({ id = "" }),
	ZombieGrab = table.freeze({ id = "" }),
	ZombieLeap = table.freeze({ id = "" }),
	ZombieRoar = table.freeze({ id = "" }),
}

return table.freeze(Animations)
