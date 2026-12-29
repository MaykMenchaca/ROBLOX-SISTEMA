--!strict
-- DoorController: mueve en esta pantalla las puertas y puentes del mapa (etiqueta "EventDoor").
-- Cuándo se abren y se cierran lo decide DoorService; aquí solo se calcula dónde van con la hora
-- del servidor, para que se vea suave.
-- Mientras se mueve, la pieza no choca; al llegar, primero saca a TU personaje si quedó en medio
-- y después vuelve a chocar. Así no aplasta ni encierra a nadie.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local DoorRules = require(Shared:WaitForChild("DoorRules"))
local Pieces = require(Shared:WaitForChild("Pieces"))

local LocalPush = require(script.Parent.Parent.LocalPush)

type Door = {
	closed: CFrame,
	offset: Vector3,
	collides: boolean, -- ¿choca cuando está quieta?
	amount: number, -- lo último que se dibujó (0 = cerrada, 1 = abierta)
	solid: boolean, -- false = falta devolverle el choque
}

local DoorController = {}

local doors: { [BasePart]: Door } = {}

local function timeOf(part: BasePart, name: string): number?
	local value = part:GetAttribute(name)
	return if typeof(value) == "number" then value else nil
end

-- Devuelve el choque a una pieza quieta. Si tu personaje estorba, primero lo saca; si está
-- anclado por un agarre, espera a que lo suelten.
local function solidify(part: BasePart, door: Door)
	local character = Players.LocalPlayer.Character
	local anyRoot = character and character:FindFirstChild("HumanoidRootPart")
	if character and anyRoot and anyRoot:IsA("BasePart") then
		local out = DoorRules.pushOut(part.CFrame, part.Size, anyRoot.Position)
		if out then
			if not LocalPush.getRoot() then
				return
			end
			character:PivotTo(character:GetPivot() + out)
		end
	end
	door.solid = true
	part.CanCollide = true
end

local function step()
	if next(doors) == nil then
		return
	end
	local now = Workspace:GetServerTimeNow()
	for part, door in doors do
		local amount = DoorRules.amount(
			now,
			timeOf(part, Attributes.DOOR_OPENED_AT),
			timeOf(part, Attributes.DOOR_CLOSES_AT),
			Config.DOOR_MOVE_TIME
		)
		if amount ~= door.amount then
			door.amount = amount
			part.CFrame = door.closed + door.offset * amount
			if door.collides and door.solid then
				door.solid = false
				part.CanCollide = false
			end
		elseif not door.solid then
			solidify(part, door)
		end
	end
end

local function add(instance: Instance)
	if not instance:IsA("BasePart") or doors[instance] then
		return
	end
	-- La pieza pudo llegar ya abierta: su lugar cerrado lo dice el servidor.
	local closed = instance:GetAttribute(Attributes.DOOR_CLOSED)
	doors[instance] = {
		closed = if typeof(closed) == "CFrame" then closed else instance.CFrame,
		offset = Pieces.vector(instance, "Offset", Vector3.new(0, instance.Size.Y, 0)),
		collides = instance.CanCollide,
		amount = -1, -- así el primer cuadro la pone en su lugar
		solid = true,
	}
end

local function remove(instance: Instance)
	local part = instance :: BasePart
	local door = doors[part]
	if door then
		doors[part] = nil
		-- Por si vuelve la misma pieza.
		part.CFrame = door.closed
		part.CanCollide = door.collides
	end
end

function DoorController.Start()
	Pieces.watch(Pieces.TAGS.EVENT_DOOR, add, remove)
	RunService.PreSimulation:Connect(step)
end

return DoorController
