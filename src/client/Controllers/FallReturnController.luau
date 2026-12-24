--!strict
-- FallReturnController: si caes al agua o a un hoyo del mapa, te regresa al último piso firme.
-- El mapa dice hasta dónde se puede caer con el atributo "FallY" (altura del centro del
-- personaje); sin él no hace nada. Solo mueve a TU personaje: no manda nada al servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local LocalPush = require(script.Parent.Parent.LocalPush)

local INTERVAL = 0.1 -- cada cuánto se revisa (segundos)
local SAFE_AGE = 0.5 -- se regresa a donde estabas hace este tiempo, no al puro borde (segundos)
local HISTORY = 12 -- cuántos lugares firmes se recuerdan
local GROUND_RAY = Vector3.new(0, -6, 0)
local LIFT = 1 -- studs extra al regresar
local UNSAFE = "Unsafe" -- atributo de los pisos que se apagan: ahí no se regresa a nadie

type Spot = { at: number, cframe: CFrame }

local FallReturnController = {}

local spots: { Spot } = {}
-- Mapa y personaje de esos lugares: si alguno cambia, ya no sirven.
local spotsMap: Instance? = nil
local spotsCharacter: Instance? = nil
local params = RaycastParams.new()

local function remember(root: BasePart, character: Instance)
	params.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(root.Position, GROUND_RAY, params)
	if not hit or hit.Instance:GetAttribute(UNSAFE) then
		return
	end
	table.insert(spots, { at = os.clock(), cframe = root.CFrame })
	if #spots > HISTORY then
		table.remove(spots, 1)
	end
end

-- El lugar firme más reciente con al menos SAFE_AGE de antigüedad; si no hay, el más viejo.
local function pickSpot(): CFrame?
	local now = os.clock()
	for index = #spots, 1, -1 do
		if now - spots[index].at >= SAFE_AGE then
			return spots[index].cframe
		end
	end
	return if spots[1] then spots[1].cframe else nil
end

local function check()
	local mapa = Workspace:FindFirstChild("Mapa")
	local character = Players.LocalPlayer.Character
	if mapa ~= spotsMap or character ~= spotsCharacter then
		spotsMap = mapa
		spotsCharacter = character
		table.clear(spots)
	end
	local fallY = mapa and mapa:GetAttribute("FallY")
	local root, humanoid = LocalPush.getRoot()
	if typeof(fallY) ~= "number" or not root or not humanoid then
		return -- anclado por un agarre: se conservan los lugares para cuando lo suelten
	end
	if root.Position.Y > Config.LOBBY_MIN_Y then
		table.clear(spots)
		return
	end
	if root.Position.Y >= fallY then
		if humanoid.FloorMaterial ~= Enum.Material.Air then
			remember(root, root.Parent :: Instance)
		end
		return
	end
	local target = pickSpot()
	if not target then
		local fallback = mapa and mapa:GetAttribute("FallReturn")
		if typeof(fallback) ~= "Vector3" then
			return
		end
		target = CFrame.new(fallback)
	end
	local push = root:FindFirstChild("LocalPush")
	if push then
		push:Destroy()
	end
	root.AssemblyLinearVelocity = Vector3.zero
	if character and character:IsA("Model") then
		character:PivotTo((target :: CFrame) + Vector3.new(0, LIFT, 0))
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
