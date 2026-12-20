--!strict
-- Animaciones del cuerpo para las habilidades y el agarre. Son propias: se dibujan con
-- scripts/arte/animaciones_cuerpo.luau y se suben desde la cuenta dueña del juego
-- (Roblox solo deja usar animaciones del mismo dueño).
-- id vacío = no se reproduce y no falla. `id` va con la forma "rbxassetid://123".

export type AnimationName =
	"WaterAim"
	| "WaterShoot"
	| "BatSwing"
	| "ZombieGrab"
	| "ZombieLeap"
	| "ZombieRoar"
	| "HumanStruggle"
export type AnimationInfo = {
	id: string,
	priority: Enum.AnimationPriority, -- gana la más alta: Action2 tapa a Action (disparar sobre apuntar)
	fadeIn: number, -- segundos para entrar en la pose (corto = golpe seco)
}

local HOLD = Enum.AnimationPriority.Action -- poses que se mantienen
local HIT = Enum.AnimationPriority.Action2 -- acciones de un solo golpe

local function animation(
	id: string,
	priority: Enum.AnimationPriority,
	fadeIn: number
): AnimationInfo
	return table.freeze({ id = id, priority = priority, fadeIn = fadeIn })
end

local Animations: { [AnimationName]: AnimationInfo } = {
	WaterAim = animation("rbxassetid://107161238979037", HOLD, 0.15),
	WaterShoot = animation("rbxassetid://127705387354195", HIT, 0.03),
	BatSwing = animation("rbxassetid://71608762565433", HIT, 0.04),
	ZombieGrab = animation("rbxassetid://119948747889307", HOLD, 0.12),
	ZombieLeap = animation("rbxassetid://139899111764753", HIT, 0.04),
	ZombieRoar = animation("rbxassetid://127425625905147", HIT, 0.1),
	-- Se mantiene, pero con prioridad alta: tapa un batazo o disparo que quedó a medias.
	HumanStruggle = animation("rbxassetid://108808335052690", HIT, 0.12),
}

return table.freeze(Animations)
