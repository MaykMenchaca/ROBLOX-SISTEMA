--!strict
-- FallReturnController: si caes al agua o a un hoyo del mapa, te regresa al último piso firme.
-- El mapa dice hasta dónde se puede caer con el atributo "FallY" (altura del centro del
-- personaje). También regresa a quien toca el agua de la marea (TideController), a un lugar que
-- siga seco. Sin "FallY" ni agua no hace nada. Solo mueve a TU personaje: no manda nada al
-- servidor, que en la marea además saca a quien se quede en el agua (MapEventService).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pieces = require(Shared:WaitForChild("Pieces"))

local LocalPush = require(script.Parent.Parent.LocalPush)
local TideController = require(script.Parent.TideController)

local INTERVAL = 0.1 -- cada cuánto se revisa (segundos)
local SAFE_AGE = 0.5 -- se regresa a donde estabas hace este tiempo, no al puro borde (segundos)
local HISTORY = 12 -- cuántos lugares firmes se recuerdan
local GROUND_RAY = Vector3.new(0, -6, 0)
local LIFT = 1 -- studs extra al regresar
local UNSAFE = "Unsafe" -- atributo de los pisos que se apagan: ahí no se regresa a nadie

type Spot = { at: number, cframe: CFrame }

local FallReturnController = {}

local spots: { Spot } = {}
-- Igual, pero solo lugares que la marea alta no tapa: si llevas rato en una isla baja, `spots`
-- ya no tiene ninguno seco.
local highSpots: { Spot } = {}
-- Mapa y personaje de esos lugares: si alguno cambia, ya no sirven.
local spotsMap: Instance? = nil
local spotsCharacter: Instance? = nil
local params = RaycastParams.new()

local function push(list: { Spot }, spot: Spot)
	table.insert(list, spot)
	if #list > HISTORY then
		table.remove(list, 1)
	end
end

local function remember(root: BasePart, character: Instance)
	params.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(root.Position, GROUND_RAY, params)
	if
		not hit
		or hit.Instance:GetAttribute(UNSAFE)
		-- Un puente que se mueve puede no estar ahí cuando te regresen.
		or CollectionService:HasTag(hit.Instance, Pieces.TAGS.EVENT_DOOR)
	then
		return
	end
	local spot = { at = os.clock(), cframe = root.CFrame }
	push(spots, spot)
	if TideController.isHigh(root.Position) then
		push(highSpots, spot)
	end
end

-- El lugar seco más reciente con al menos SAFE_AGE de antigüedad; si no hay, el más viejo.
local function pickSpot(list: { Spot }): CFrame?
	local now = os.clock()
	local oldest: CFrame? = nil
	for index = #list, 1, -1 do
		local spot = list[index]
		if TideController.isDry(spot.cframe.Position) then
			if now - spot.at >= SAFE_AGE then
				return spot.cframe
			end
			oldest = spot.cframe
		end
	end
	return oldest
end

-- Sin lugares recordados: el punto de regreso del mapa o, si está bajo el agua, el punto de
-- aparición seco más cercano.
local function pickFallback(mapa: Instance, position: Vector3): CFrame?
	local fallback = mapa:GetAttribute("FallReturn")
	if typeof(fallback) == "Vector3" and TideController.isDry(fallback) then
		return CFrame.new(fallback)
	end
	local best: Vector3? = nil
	local spawns = mapa:FindFirstChild("Spawns")
	for _, part in if spawns then spawns:GetChildren() else {} do
		if part:IsA("BasePart") then
			local point = part.Position + Vector3.new(0, Config.SPAWN_HEIGHT_OFFSET, 0)
			if
				TideController.isDry(point)
				and (not best or (point - position).Magnitude < (best - position).Magnitude)
			then
				best = point
			end
		end
	end
	if best then
		return CFrame.new(best)
	end
	-- Todo está mojado: mejor el punto del mapa que seguir cayendo.
	return if typeof(fallback) == "Vector3" then CFrame.new(fallback) else nil
end

local function forget()
	table.clear(spots)
	table.clear(highSpots)
end

local function check()
	local mapa = Workspace:FindFirstChild("Mapa")
	local character = Players.LocalPlayer.Character
	if mapa ~= spotsMap or character ~= spotsCharacter then
		spotsMap = mapa
		spotsCharacter = character
		forget()
	end
	local root, humanoid = LocalPush.getRoot()
	if not mapa or not root or not humanoid then
		return -- anclado por un agarre: se conservan los lugares para cuando lo suelten
	end
	local fallY = mapa:GetAttribute("FallY")
	if typeof(fallY) ~= "number" and not TideController.hasWater() then
		return
	end
	if root.Position.Z > Config.LOBBY_MIN_Z then
		forget()
		return
	end
	local fell = typeof(fallY) == "number" and root.Position.Y < fallY
	if not fell and not TideController.touches(root.Position) then
		if humanoid.FloorMaterial ~= Enum.Material.Air then
			remember(root, root.Parent :: Instance)
		end
		return
	end
	local target = pickSpot(spots) or pickSpot(highSpots) or pickFallback(mapa, root.Position)
	if not target then
		return
	end
	local localPush = root:FindFirstChild("LocalPush")
	if localPush then
		localPush:Destroy()
	end
	root.AssemblyLinearVelocity = Vector3.zero
	if character and character:IsA("Model") then
		character:PivotTo(target + Vector3.new(0, LIFT, 0))
	end
end

function FallReturnController.Start()
	params.FilterType = Enum.RaycastFilterType.Exclude
	task.spawn(function()
		while true do
			check()
			task.wait(INTERVAL)
		end
	end)
end

return FallReturnController
