--!strict
-- Reglas puras de las monedas (4.5): cuánto toca pagar en cada hito.
-- No usan servicios ni require, así SelfTests las puede probar solas.
-- Los números (monedas, topes) llegan como argumentos; viven en Config.

local RewardRules = {}

export type EndInput = { moved: boolean, isSurvivor: boolean, isZombie: boolean, winner: string }
export type EndValues = { roundCoins: number, humanWinCoins: number, zombieWinCoins: number }
export type EndPayout = { round: number, win: number }

-- Distancia recorrida en el suelo (X y Z, sin contar la altura) entre dos muestras.
-- Un salto mayor que maxStep es un teletransporte (o una posición inválida) y vale 0.
function RewardRules.horizontalStep(from: Vector3, to: Vector3, maxStep: number): number
	local dx = to.X - from.X
	local dz = to.Z - from.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	-- Se compara con <= para que NaN también termine en 0.
	if distance <= maxStep then
		return distance
	end
	return 0
end

-- Pago con tope por ronda: después de `cap` pagos ya no se da nada.
function RewardRules.cappedAmount(paidCount: number, cap: number, amount: number): number
	if paidCount < cap then
		return amount
	end
	return 0
end

-- Sobrevivir solo se paga a un humano vivo que de verdad se ha movido (no AFK).
function RewardRules.shouldPaySurvive(
	isHuman: boolean,
	isAlive: boolean,
	movedStuds: number,
	minMove: number
): boolean
	return isHuman and isAlive and movedStuds >= minMove
end

-- Pagos del final: uno por jugar la ronda (si se movió) y otro por ganar.
function RewardRules.endOfRound(input: EndInput, values: EndValues): EndPayout
	local round = if input.moved then values.roundCoins else 0
	local win = 0
	if input.winner == "Humanos" and input.isSurvivor then
		win = values.humanWinCoins
	elseif input.winner == "Zombies" and input.isZombie then
		win = values.zombieWinCoins
	end
	return { round = round, win = win }
end

-- Monedas extra por ser del grupo (percent es un porcentaje; se redondea hacia abajo).
function RewardRules.groupBonus(earned: number, isMember: boolean, percent: number): number
	if not isMember or earned <= 0 or percent <= 0 then
		return 0
	end
	return math.floor(earned * percent / 100)
end

return RewardRules
