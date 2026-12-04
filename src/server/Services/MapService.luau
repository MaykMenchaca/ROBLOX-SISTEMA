--!strict
-- MapService: dice dónde aparecen los jugadores en la ronda y los lleva ahí.
-- Es un módulo pasivo (sin Init/Start): RoundService lo llama cuando lo necesita.
-- Si el equipo aún no hizo el mapa, usa un anillo de respaldo alrededor del Baseplate.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local rng = Random.new()
local warnedNoBaseplate = false

local MapService = {}

-- Devuelve un punto de aparición en el mapa. Se busca el mapa en cada llamada,
-- porque el equipo puede agregarlo después en Studio.
function MapService.getSpawnCFrame(): CFrame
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
			local part = parts[rng:NextInteger(1, #parts)]
			return part.CFrame * CFrame.new(0, part.Size.Y / 2 + Config.SPAWN_HEIGHT_OFFSET, 0)
		end
	end

	-- Respaldo: punto al azar en un anillo alrededor del centro del Baseplate.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		local maxRadius = Config.MAP_FALLBACK_RADIUS
		local minRadius = Config.MAP_FALLBACK_MIN_RADIUS
		local angle = rng:NextNumber(0, 2 * math.pi)
		-- La raíz cuadrada reparte los puntos de forma pareja en el anillo.
		local radius = math.sqrt(
			rng:NextNumber((minRadius * minRadius) / (maxRadius * maxRadius), 1)
		) * maxRadius
		local center = baseplate.Position
		local topY = center.Y + baseplate.Size.Y / 2
		return CFrame.new(
			center.X + math.cos(angle) * radius,
			topY + Config.SPAWN_HEIGHT_OFFSET,
			center.Z + math.sin(angle) * radius
		)
	end

	if not warnedNoBaseplate then
		warnedNoBaseplate = true
		warn("[MapService] No hay Workspace.Mapa.Spawns ni Baseplate: se usa el origen.")
	end
	return CFrame.new(0, Config.SPAWN_HEIGHT_OFFSET, 0)
end

-- Mueve al jugador al mapa. Devuelve true si lo movió. No espera al personaje.
function MapService.teleportToMap(player: Player): boolean
	local character = player.Character
	if not character then
		return false
	end
	if not character:FindFirstChild("HumanoidRootPart") then
		return false
	end
	character:PivotTo(MapService.getSpawnCFrame())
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
