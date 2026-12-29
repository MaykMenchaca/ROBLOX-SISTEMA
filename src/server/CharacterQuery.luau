--!strict
-- CharacterQuery: preguntas sobre personajes que comparten varios servicios
-- (¿está vivo?, ¿hay pared en medio?). Módulo de apoyo: el arranque no lo carga
-- como servicio. No guarda estado y no hace require de ningún servicio.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ObstacleRules = require(ReplicatedStorage.Shared.ObstacleRules)
local Pieces = require(ReplicatedStorage.Shared.Pieces)

local CharacterQuery = {}

-- Las partes de un personaje vivo que necesitan el agarre y el rescate.
export type AliveParts = { character: Model, humanoid: Humanoid, root: BasePart }

-- Devuelve personaje, Humanoid y raíz solo si el jugador está vivo; si falta algo, nil.
function CharacterQuery.getAlive(player: Player): AliveParts?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	return { character = character, humanoid = humanoid, root = root }
end

-- Las puertas del elevador se mueven solo en cada pantalla: aquí siempre están cerradas.
-- Por eso las que ya van a la mitad o más de abrirse se suman a lo que el rayo ignora.
local function withOpenLiftDoors(ignore: { Instance }): { Instance }
	local all = table.clone(ignore)
	local now = workspace:GetServerTimeNow()
	for _, door in CollectionService:GetTagged(Pieces.TAGS.LIFT_DOOR) do
		local period = Pieces.number(door, "Period", 16)
		local phase = Pieces.number(door, "Phase", 0)
		local stop = Pieces.number(door, "Stop", 1)
		if ObstacleRules.liftDoor(now, period, phase, stop) >= 0.5 then
			table.insert(all, door)
		end
	end
	return all
end

-- Parámetros de rayo comunes: solo paredes sólidas, sin agua, ignorando `ignore`.
local function solidParams(ignore: { Instance }): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = withOpenLiftDoors(ignore)
	params.RespectCanCollide = true
	params.IgnoreWater = true
	return params
end

-- ¿Hay una pared sólida entre `from` y `to`? Lanza un rayo que ignora lo que haya en
-- `ignore` (por ejemplo, los dos personajes); si choca con algo, hay un obstáculo.
-- Solo cuentan paredes sólidas: se ignoran el agua y las partes que no chocan
-- (zonas invisibles).
function CharacterQuery.isBlocked(from: Vector3, to: Vector3, ignore: { Instance }): boolean
	return workspace:Raycast(from, to - from, solidParams(ignore)) ~= nil
end

-- Punto donde un rayo de `from` a `from + offset` choca con algo sólido (mismas reglas
-- que `isBlocked`), o nil si no choca con nada.
function CharacterQuery.firstHit(from: Vector3, offset: Vector3, ignore: { Instance }): Vector3?
	local result = workspace:Raycast(from, offset, solidParams(ignore))
	return if result then result.Position else nil
end

return CharacterQuery
