--!strict
-- CharacterQuery: preguntas sobre personajes que comparten varios servicios
-- (¿está vivo?, ¿hay pared en medio?). Módulo de apoyo: el arranque no lo carga
-- como servicio. No guarda estado y no hace require de ningún servicio.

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

-- ¿Hay una pared sólida entre `from` y `to`? Lanza un rayo que ignora lo que haya en
-- `ignore` (por ejemplo, los dos personajes); si choca con algo, hay un obstáculo.
-- Solo cuentan paredes sólidas: se ignoran el agua y las partes que no chocan
-- (zonas invisibles).
function CharacterQuery.isBlocked(from: Vector3, to: Vector3, ignore: { Instance }): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	params.IgnoreWater = true
	return workspace:Raycast(from, to - from, params) ~= nil
end

return CharacterQuery
