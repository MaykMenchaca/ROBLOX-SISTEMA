--!strict
-- TideController: sube y baja el agua del mapa (etiqueta "TideWater") durante la marea.
-- La altura sale de la hora del servidor: todos ven lo mismo sin mensajes. En reposo el agua
-- queda donde la puso el mapa; en la marea sube HighY - LowY studs.
-- FallReturnController pregunta aquí si estás en el agua.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Pieces = require(Shared:WaitForChild("Pieces"))
local TideRules = require(Shared:WaitForChild("TideRules"))

local MapEventState = require(script.Parent.Parent.MapEventState)

-- Lo más rápido que cambia la marea (por segundo). Solo se nota si el evento se corta a la
-- mitad: así el agua baja en vez de desaparecer de golpe.
local MAX_CHANGE = 0.5

local TideController = {}

local waters: { [BasePart]: TideRules.Plate } = {}
local plates: { TideRules.Plate } = {} -- los mismos, en lista
local shown = 0 -- marea dibujada: 0 = baja, 1 = alta

local function rebuild()
	table.clear(plates)
	for _, plate in waters do
		table.insert(plates, plate)
	end
end

local function place(part: BasePart, plate: TideRules.Plate)
	part.CFrame = plate.cframe + Vector3.new(0, plate.rise * shown, 0)
end

local function step(deltaTime: number)
	if #plates == 0 then
		shown = 0
		return
	end
	local state = MapEventState.get()
	local target = 0
	if state.kind == "Tide" then
		target = TideRules.level(state.now, state.startsAt, state.endsAt, Config.TIDE_RAMP)
	end
	if target == shown then
		return
	end
	local limit = MAX_CHANGE * deltaTime
	shown += math.clamp(target - shown, -limit, limit)
	for part, plate in waters do
		place(part, plate)
	end
end

function TideController.hasWater(): boolean
	return #plates > 0
end

-- ¿El agua te toca ahora?
function TideController.touches(position: Vector3): boolean
	for _, plate in plates do
		if TideRules.touches(plate, shown, position) then
			return true
		end
	end
	return false
end

-- ¿Ese lugar queda seco incluso con la marea alta?
function TideController.isHigh(position: Vector3): boolean
	return TideRules.isDry(plates, 1, position)
end

-- ¿Se puede regresar a alguien ahí ahora? Con marea (o aviso) solo cuentan los lugares altos.
function TideController.isDry(position: Vector3): boolean
	if shown > 0 or MapEventState.get().kind == "Tide" then
		return TideController.isHigh(position)
	end
	return TideRules.isDry(plates, 0, position)
end

function TideController.Start()
	Pieces.watch(Pieces.TAGS.TIDE_WATER, function(instance: Instance)
		if instance:IsA("BasePart") and not waters[instance] then
			local low = Pieces.number(instance, "LowY", 0)
			local high = Pieces.number(instance, "HighY", low)
			local plate = TideRules.plate(instance.CFrame, instance.Size, low, high)
			waters[instance] = plate
			place(instance, plate) -- pudo llegar a media marea
			rebuild()
		end
	end, function(instance: Instance)
		local part = instance :: BasePart
		local plate = waters[part]
		if plate then
			waters[part] = nil
			part.CFrame = plate.cframe -- por si vuelve la misma pieza
			rebuild()
		end
	end)
	RunService.PreSimulation:Connect(step)
end

return TideController
