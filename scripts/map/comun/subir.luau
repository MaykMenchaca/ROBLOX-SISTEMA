-- Sube a Roblox las mallas de un mapa que todavía no tienen id. Son privadas del juego y gratis.
-- Devuelve {"archivo.mesh": id}: júntalo con el ids.json del mapa y vuelve a empaquetar.

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")

local A_LA_VEZ = 6

return function(datos, prefijo)
	local cola, ids, fallas = {}, {}, {}
	for _, malla in datos.mallas do
		if not malla.id then
			table.insert(cola, malla)
		end
	end
	local activos = 0
	local function trabajar()
		activos += 1
		while #cola > 0 do
			local malla = table.remove(cola)
			local ok, err = pcall(function()
				local editable =
					AssetService:CreateEditableMeshAsync(Content.fromUri(prefijo .. malla.archivo))
				local resultado, id = AssetService:CreateAssetAsync(editable, Enum.AssetType.Mesh, {
					Name = `{datos.id} {malla.nombre}`,
					Description = `Modelo del mapa {datos.id}`,
				})
				editable:Destroy()
				assert(resultado == Enum.CreateAssetResult.Success, tostring(resultado))
				ids[malla.archivo] = tostring(id)
			end)
			if not ok then
				table.insert(fallas, malla.archivo .. ": " .. tostring(err))
			end
		end
		activos -= 1
	end
	for _ = 1, A_LA_VEZ do
		task.spawn(trabajar)
	end
	while activos > 0 do
		task.wait(0.2)
	end
	return HttpService:JSONEncode({ ids = ids, fallas = fallas })
end
