--!strict
-- CameraWallController: acerca la cámara cuando una pared queda entre ella y tu personaje.
-- Roblox ya lo hace con las piezas visibles que chocan, pero en los mapas dibujados en Blender
-- lo que se ve no choca y lo que choca es invisible (carpeta "Choques"): ahí no la detiene nada.
-- Corre por cuadro, después de la cámara normal, y solo cambia esta pantalla.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CameraRules"))

local STEP = "CameraWalls"
local WORLDS = { "Mapa", "Lobby" }
local MAX_SKIPS = 5 -- barandales y postes que se pueden atravesar con la vista
local SKIP = 0.05 -- cuánto se avanza dentro de una pieza para seguir buscando (studs)

local CameraWallController = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local folders: { Instance } = {}

-- Carpetas de choque que hay ahora. Solo se vuelve a armar el filtro si cambió alguna.
local function refreshFolders()
	local current: { Instance } = {}
	for _, name in WORLDS do
		local world = Workspace:FindFirstChild(name)
		local folder = world and world:FindFirstChild("Choques")
		if folder then
			table.insert(current, folder)
		end
	end
	if #current ~= #folders or current[1] ~= folders[1] or current[2] ~= folders[2] then
		folders = current
		params.FilterDescendantsInstances = current
	end
end

-- Distancia desde `origin` a la primera pared en esa dirección; nil si no hay ninguna.
local function wallDistance(origin: Vector3, direction: Vector3, length: number): number?
	local from = 0
	for _ = 1, MAX_SKIPS do
		local left = length - from
		if left <= 0 then
			return nil
		end
		local hit = Workspace:Raycast(origin + direction * from, direction * left, params)
		if not hit then
			return nil
		end
		from += hit.Distance
		if CameraRules.blocksView(hit.Instance.Size) then
			return from
		end
		from += SKIP -- un rayo que empieza dentro de una pieza ya no la toca
	end
	return nil
end

local function update()
	local camera = Workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	refreshFolders()
	if #folders == 0 then
		return
	end
	local origin = camera.Focus.Position
	local offset = camera.CFrame.Position - origin
	local length = offset.Magnitude
	if length < 1 then
		return -- primera persona
	end
	local wall = wallDistance(origin, offset.Unit, length)
	if wall then
		local distance = CameraRules.distance(length, wall)
		camera.CFrame = camera.CFrame.Rotation + (origin + offset.Unit * distance)
	end
end

function CameraWallController.Start()
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, update)
end

return CameraWallController
