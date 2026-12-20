--!strict
-- LobbyReturnController: mueve solo a TU personaje al punto de aparición del lobby si te
-- caes de la isla; corre en el cliente porque cada cliente mueve su personaje; no manda
-- nada al servidor ni cambia el estado del juego.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local TAG = "LobbyReturn"
local TARGET_ATTRIBUTE = "ReturnCFrame"
local COOLDOWN = 1 -- segundos entre regresos
local LIFT = 3 -- studs sobre el SpawnLocation cuando se usa el respaldo

local LobbyReturnController = {}

local connections: { [Instance]: RBXScriptConnection } = {}
local lastReturn = 0
local warnedMissingSpawn = false

-- True si el CFrame tiene una posición finita y razonable (evita valores raros puestos a mano).
local function isFinitePosition(cframe: CFrame): boolean
	local p = cframe.Position
	return p.X == p.X
		and math.abs(p.X) < 1e6
		and p.Y == p.Y
		and math.abs(p.Y) < 1e6
		and p.Z == p.Z
		and math.abs(p.Z) < 1e6
end

-- Devuelve el destino: el atributo de la pieza si es un CFrame válido o, como respaldo,
-- el primer SpawnLocation que no esté dentro del mapa.
local function findTarget(pad: BasePart): CFrame?
	local value = pad:GetAttribute(TARGET_ATTRIBUTE)
	if typeof(value) == "CFrame" and isFinitePosition(value) then
		return value
	end

	local mapa = Workspace:FindFirstChild("Mapa")
	for _, instance in Workspace:GetDescendants() do
		if instance:IsA("SpawnLocation") and (not mapa or not instance:IsDescendantOf(mapa)) then
			return instance.CFrame + Vector3.new(0, LIFT, 0)
		end
	end

	if not warnedMissingSpawn then
		warn("[LobbyReturn] sin SpawnLocation fuera del mapa; no se puede devolver al jugador")
		warnedMissingSpawn = true
	end
	return nil
end

local function sendHome(pad: BasePart, hit: BasePart)
	local character = Players.LocalPlayer.Character
	if not character or not hit:IsDescendantOf(character) then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or root.Anchored then
		return
	end

	if os.clock() - lastReturn < COOLDOWN then
		return
	end

	local target = findTarget(pad)
	if not target then
		return
	end

	lastReturn = os.clock()
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(target)
end

local function watch(instance: Instance)
	if not instance:IsA("BasePart") or connections[instance] then
		return
	end
	connections[instance] = instance.Touched:Connect(function(hit)
		sendHome(instance, hit)
	end)
end

local function unwatch(instance: Instance)
	local connection = connections[instance]
	if connection then
		connection:Disconnect()
		connections[instance] = nil
	end
end

function LobbyReturnController.Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(unwatch)
	for _, instance in CollectionService:GetTagged(TAG) do
		watch(instance)
	end
end

return LobbyReturnController
