-- Pone cabellos en personajes de prueba dentro de Studio (modo Edit), sin subir nada a Roblox.
-- Lo empaqueta estudio.py: cada carpeta hija es un cabello (p, n, u, i, datos).
-- Todo queda en workspace.PruebaCabellos, con luz de día; con "quitar" se borra y vuelve la luz que había.
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local FOLDER_NAME = "PruebaCabellos"
local SKIN = Color3.fromRGB(214, 170, 140)
local LIMBS = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }
local BODIES = { clasico = 0, alto = 1 } -- BodyTypeScale y ProportionScale de cada cuerpo de prueba
local BODY_ORDER = { "clasico", "alto" }
local DAYLIGHT = {
	ClockTime = 14,
	GeographicLatitude = 20,
	Brightness = 2,
	ExposureCompensation = 0,
	Ambient = Color3.fromRGB(120, 120, 120),
	OutdoorAmbient = Color3.fromRGB(150, 150, 150),
	EnvironmentDiffuseScale = 0, -- con cielo, todo sale azulado y no se juzga bien el color
	EnvironmentSpecularScale = 0,
}

local function buildMesh(source)
	local positions, normals = require(source.p), require(source.n)
	local uvs, indices = require(source.u), require(source.i)
	-- de Blender (frente = -Y, arriba = +Z) a Roblox (frente = -Z, arriba = +Y)
	local points = {}
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for k = 1, #positions, 3 do
		local point = Vector3.new(-positions[k], positions[k + 2], positions[k + 1])
		table.insert(points, point)
		low, high = low:Min(point), high:Max(point)
	end
	-- Hay que centrarla a mano: el importador lo hace solo, pero CreateMeshPartAsync no y el cabello saldría corrido.
	local center = (low + high) / 2
	local mesh = AssetService:CreateEditableMesh()
	local vertexIds, normalIds, uvIds = {}, {}, {}
	for k, point in points do
		local a, b = 3 * k - 2, 2 * k - 1
		vertexIds[k] = mesh:AddVertex(point - center)
		normalIds[k] = mesh:AddNormal(Vector3.new(-normals[a], normals[a + 2], normals[a + 1]))
		uvIds[k] = mesh:AddUV(Vector2.new(uvs[b], 1 - uvs[b + 1]))
	end
	for k = 1, #indices, 3 do
		local a, b, c = indices[k] + 1, indices[k + 1] + 1, indices[k + 2] + 1
		local face = mesh:AddTriangle(vertexIds[a], vertexIds[b], vertexIds[c])
		mesh:SetFaceNormals(face, { normalIds[a], normalIds[b], normalIds[c] })
		mesh:SetFaceUVs(face, { uvIds[a], uvIds[b], uvIds[c] })
	end
	local options = { CollisionFidelity = Enum.CollisionFidelity.Box }
	return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), options), center
end

local function buildAccessory(source)
	local data = require(source.datos)
	local handle, center = buildMesh(source)
	handle.Name, handle.CanCollide, handle.Massless = "Handle", false, true
	handle.Material = Enum.Material.Plastic
	handle.TextureID = data.textura
	local attachment = Instance.new("Attachment")
	attachment.Name = "HairAttachment"
	attachment.Position = Vector3.new(table.unpack(data.HairAttachment_en_la_malla))
	attachment.Parent = handle
	local accessory = Instance.new("Accessory")
	accessory.Name, accessory.AccessoryType = source.Name, Enum.AccessoryType.Hair
	handle.Parent = accessory
	-- El centro que calculó Blender y el de aquí tienen que ser el mismo punto.
	local offset = (Vector3.new(0, 0.59, 0) - center - attachment.Position).Magnitude
	return accessory, offset
end

local function buildCharacter(scale)
	local description = Instance.new("HumanoidDescription")
	description.BodyTypeScale, description.ProportionScale = scale, scale
	for _, limb in LIMBS do
		description[limb .. "Color"] = SKIN
	end
	return Players:CreateHumanoidModelFromDescriptionAsync(
		description,
		Enum.HumanoidRigType.R15,
		Enum.AssetTypeVerification.Default
	)
end

local function remove()
	local folder = workspace:FindFirstChild(FOLDER_NAME)
	if not folder then
		return "No había nada que quitar"
	end
	for property in DAYLIGHT do
		Lighting[property] = folder:GetAttribute(property)
	end
	for _, effect in folder.Efectos:GetChildren() do
		effect.Parent = Lighting
	end
	folder:Destroy()
	return "Quitado"
end

local function place()
	remove()
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	local effects = Instance.new("Folder")
	effects.Name, effects.Parent = "Efectos", folder
	for property, value in DAYLIGHT do
		folder:SetAttribute(property, Lighting[property])
		Lighting[property] = value
	end
	folder.Parent = workspace
	for _, effect in Lighting:GetChildren() do
		effect.Parent = effects
	end
	local report, x = {}, 0
	for _, source in script:GetChildren() do
		local accessory, offset = buildAccessory(source)
		for _, body in BODY_ORDER do
			local character = buildCharacter(BODIES[body])
			character.Name = source.Name .. "_" .. body
			character.HumanoidRootPart.Anchored = true
			character:PivotTo(CFrame.new(x, 500, 0))
			character.Parent = folder
			character.Humanoid:AddAccessory(accessory:Clone())
			x += 4
			table.insert(report, {
				nombre = character.Name,
				tamano = tostring(accessory.Handle.Size),
				cabeza = tostring(character.Head.Position),
				error_de_posicion = offset,
			})
		end
		accessory:Destroy()
	end
	return report
end

return function(action)
	return if action == "quitar" then remove() else place()
end
