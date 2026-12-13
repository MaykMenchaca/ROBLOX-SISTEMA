--!strict
-- TrampolineController: hace rebotar al personaje local en las piezas con la etiqueta
-- "Trampoline". La fuerza (studs/s hacia arriba) la dice el atributo "BouncePower".
-- Corre en el cliente porque cada cliente simula el movimiento de su propio personaje:
-- no manda nada al servidor ni toca el estado del juego.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local TAG = "Trampoline"
local POWER_ATTRIBUTE = "BouncePower"
local DEFAULT_POWER = 70 -- por si la pieza no tiene el atributo (studs/s)
local MAX_POWER = 120 -- tope por si alguien escribe un número enorme en Studio (studs/s)
local BOUNCE_COOLDOWN = 0.4 -- segundos entre rebotes

local TrampolineController = {}

local connections: { [Instance]: RBXScriptConnection } = {}
local lastBounce = 0

local function bounce(pad: BasePart, hit: BasePart)
	local character = Players.LocalPlayer.Character
	if not character or not hit:IsDescendantOf(character) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end
	-- Anclado = agarrando o atrapado: no rebota.
	if root.Anchored or os.clock() - lastBounce < BOUNCE_COOLDOWN then
		return
	end
	lastBounce = os.clock()

	local value = pad:GetAttribute(POWER_ATTRIBUTE)
	local power = if typeof(value) == "number"
		then math.clamp(value, 0, MAX_POWER)
		else DEFAULT_POWER

	-- En "caída libre" el Humanoid deja de pegarse al suelo y respeta la velocidad.
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	local velocity = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(velocity.X, power, velocity.Z)
end

local function watch(instance: Instance)
	if not instance:IsA("BasePart") or connections[instance] then
		return
	end
	connections[instance] = instance.Touched:Connect(function(hit)
		bounce(instance, hit)
	end)
end

local function unwatch(instance: Instance)
	local connection = connections[instance]
	if connection then
		connection:Disconnect()
		connections[instance] = nil
	end
end

function TrampolineController.Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(unwatch)
	for _, instance in CollectionService:GetTagged(TAG) do
		watch(instance)
	end
end

return TrampolineController
