--!strict
-- MapService: dice dónde aparecen los jugadores en la ronda y los lleva ahí.
-- Es un módulo pasivo (sin Init/Start): RoundService lo llama cuando lo necesita.
-- Si el equipo aún no hizo el mapa, usa un anillo de respaldo alrededor del Baseplate.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local RoundRules = require(ReplicatedStorage.Shared.RoundRules)

-- Cuántos puntos al azar se prueban en el anillo de respaldo para elegir el más lejano.
local FALLBACK_CANDIDATES = 8

local rng = Random.new()
local warnedNoBaseplate = false

local MapService = {}

-- Punto al azar en un anillo alrededor del centro del Baseplate.
local function randomRingPosition(baseplate: BasePart): Vector3
	local maxRadius = Config.MAP_FALLBACK_RADIUS
	local minRadius = Config.MAP_FALLBACK_MIN_RADIUS
	local angle = rng:NextNumber(0, 2 * math.pi)
	-- La raíz cuadrada reparte los puntos de forma pareja en el anillo.
	local radius = math.sqrt(rng:NextNumber((minRadius * minRadius) / (maxRadius * maxRadius), 1))
		* maxRadius
	local center = baseplate.Position
	local topY = center.Y + baseplate.Size.Y / 2
	return Vector3.new(
		center.X + math.cos(angle) * radius,
		topY + Config.SPAWN_HEIGHT_OFFSET,
		center.Z + math.sin(angle) * radius
	)
end

-- Devuelve un punto de aparición en el mapa. Se busca el mapa en cada llamada,
-- porque el equipo puede agregarlo después en Studio.
-- Si `avoid` trae puntos (p. ej. humanos), elige el punto más lejano a ellos.
function MapService.getSpawnCFrame(avoid: { Vector3 }?): CFrame
	local hasAvoid = avoid ~= nil and #avoid > 0
	local mapa = Workspace:FindFirstChild("Mapa")
	local spawns = mapa and mapa:FindFirstChild("Spawns")
	if spawns then
		local parts: { BasePart } = {}
		for _, child in spawns:GetChildren() do
			if child:IsA("BasePart") then
				table.insert(parts, child)
			end
		end
		if #parts > 0 then
			local index = rng:NextInteger(1, #parts)
			if hasAvoid then
				local positions: { Vector3 } = {}
				for i, part in parts do
					positions[i] = part.Position
				end
				index = RoundRules.pickFarthest(positions, avoid :: { Vector3 }) or index
			end
			local part = parts[index]
			return part.CFrame * CFrame.new(0, part.Size.Y / 2 + Config.SPAWN_HEIGHT_OFFSET, 0)
		end
	end

	-- Respaldo: punto al azar en un anillo alrededor del centro del Baseplate.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		local position = randomRingPosition(baseplate)
		if hasAvoid then
			local candidates: { Vector3 } = { position }
			for i = 2, FALLBACK_CANDIDATES do
				candidates[i] = randomRingPosition(baseplate)
			end
			position = candidates[RoundRules.pickFarthest(candidates, avoid :: { Vector3 }) or 1]
		end
		return CFrame.new(position)
	end

	if not warnedNoBaseplate then
		warnedNoBaseplate = true
		warn("[MapService] No hay Workspace.Mapa.Spawns ni Baseplate: se usa el origen.")
	end
	return CFrame.new(0, Config.SPAWN_HEIGHT_OFFSET, 0)
end

-- Mueve al jugador al mapa. Devuelve true si lo movió. No espera al personaje.
function MapService.teleportToMap(player: Player, avoid: { Vector3 }?): boolean
	local character = player.Character
	if not character then
		return false
	end
	if not character:FindFirstChild("HumanoidRootPart") then
		return false
	end
	character:PivotTo(MapService.getSpawnCFrame(avoid))
	return true
end

-- Reaparecer = volver al SpawnLocation del lobby.
-- LoadCharacter puede tardar; quien la llame debe usar task.spawn.
function MapService.sendToLobby(player: Player): ()
	if player.Parent ~= Players then
		return
	end
	local ok, err = pcall(function()
		player:LoadCharacter()
	end)
	if not ok then
		warn("[MapService] No se pudo reaparecer a " .. player.Name .. ": " .. tostring(err))
	end
end

return MapService
