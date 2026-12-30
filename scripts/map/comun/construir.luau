-- Arma un mapa dibujado en Blender y lo deja en ServerStorage.Mapas (o lo cambia ahí mismo si es
-- el que está puesto en Workspace). Qué significa cada marca: docs/mapas/interactivo.md.
-- Repetirlo rehace el mapa sin duplicar. Si algo falla, el anterior queda intacto.

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local CENTRO = Vector3.new(300, 1, 0)

-- Colores que brillan. Lo demás es liso y toma su color de la malla.
local NEON = {
	Focos = Color3.fromRGB(255, 225, 130),
	Grietas = Color3.fromRGB(170, 255, 70),
	Ventanas = Color3.fromRGB(255, 226, 150),
	Cristales = Color3.fromRGB(120, 255, 210),
}
local SE_APAGAN = { Focos = true } -- en el apagón
local SIN_SOMBRA =
	{ "Lejos", "Nube", "Flores", "Grietas", "Focos", "Ventanas", "Agua", "Letras", "Cables" }

local function lugar(x, y, z, giro)
	return CFrame.new(CENTRO + Vector3.new(x, y, z)) * CFrame.Angles(0, giro or 0, 0)
end

local function empieza(nombre, lista)
	for _, inicio in lista do
		if string.find(nombre, inicio, 1, true) == 1 then
			return true
		end
	end
	return false
end

-- Pieza invisible: choca (piso, paredes) o marca un lugar con función.
local function invisible(nombre, forma, donde, medida, choca)
	local parte = Instance.new("Part")
	parte.Name = nombre
	parte.Anchored = true
	parte.Transparency = 1
	parte.CastShadow = false
	parte.CanCollide = choca
	parte.CanQuery = choca
	parte.CanTouch = false
	if forma == "cyl" then
		parte.Shape = Enum.PartType.Cylinder
		parte.Size = Vector3.new(medida.Y, medida.X, medida.Z)
		parte.CFrame = donde * CFrame.Angles(0, 0, math.rad(90))
	else
		parte.Size = medida
		parte.CFrame = donde
	end
	return parte
end

local function buscar(lista, nombre)
	for _, dato in lista or {} do
		if dato.n == nombre then
			return dato
		end
	end
	return nil
end

-- Piezas que se mueven solas (las mueve ObstacleController en cada pantalla).
-- `sitio` es dónde quedó la copia y `escala` su tamaño: con Local, todo se mide desde ahí.
local function animar(pieza, movil, numero, sitio, escala)
	for clave, valor in movil do
		if clave == "FromCross" then
			pieza:SetAttribute(clave, if valor == 0 then numero else valor)
		elseif clave == "Pivot" then
			local punto = Vector3.new(unpack(valor))
			pieza:SetAttribute(
				clave,
				if movil.Local then sitio * (punto * escala) else CENTRO + punto
			)
		elseif movil.Local and (clave == "Offset" or clave == "Axis") then
			local giro = sitio:VectorToWorldSpace(Vector3.new(unpack(valor)))
			pieza:SetAttribute(clave, if clave == "Offset" then giro * escala else giro)
		elseif clave ~= "n" and clave ~= "Local" and clave ~= "Solid" then
			pieza:SetAttribute(
				clave,
				if typeof(valor) == "table" then Vector3.new(unpack(valor)) else valor
			)
		end
	end
	if movil.Kind == "Fan" then -- aspas: las gira WindController cuando hay viento
		CollectionService:AddTag(pieza, "WindFan")
		return
	end
	if movil.Kind ~= "Spin" and not movil.Phase then
		pieza:SetAttribute("Phase", numero * 1.3) -- que no vayan todas al mismo tiempo
	end
	if movil.Kind == "LiftDoor" then
		pieza:SetAttribute("Stop", numero) -- la primera es la de abajo
		CollectionService:AddTag(pieza, "LiftDoor") -- el servidor pregunta por ellas al agarrar
	end
	if table.find({ "Blink", "Swing", "LiftDoor" }, movil.Kind) or movil.Solid then
		pieza.CanCollide = true
	end
	CollectionService:AddTag(pieza, "Obstacle")
end

-- Puerta o puente: la propia malla choca y la mueve DoorService.
local function hacerPuerta(pieza, puertas)
	local mejor, cerca = nil, math.huge
	for _, puerta in puertas do
		local distancia = (CENTRO + Vector3.new(unpack(puerta.centro)) - pieza.Position).Magnitude
		if puerta.n == pieza.Name and distancia < cerca then
			mejor, cerca = puerta, distancia
		end
	end
	pieza.CanCollide = true
	pieza.CanQuery = true
	pieza:SetAttribute("Group", mejor.grupo)
	pieza:SetAttribute("Offset", Vector3.new(unpack(mejor.recorrido)))
	if mejor.duracion and mejor.duracion >= 5 then -- segundos abierta; menos es error de dedo
		pieza:SetAttribute("Duration", mejor.duracion)
	end
	CollectionService:AddTag(pieza, "EventDoor")
end

-- `prefijo` dice de dónde salen las mallas que aún no se suben a Roblox (solo para revisar).
return function(datos, prefijo)
	local mapa = Instance.new("Model")
	mapa.Name = datos.id
	local carpetas = {}
	local neon = table.clone(NEON)
	for nombre, c in datos.neon or {} do
		neon[nombre] = Color3.fromRGB(unpack(c))
	end
	for _, nombre in { "Vista", "Choques", "Marcas", "Spawns", "BuffSpawns" } do
		local carpeta = Instance.new("Folder")
		carpeta.Name = nombre
		carpeta.Parent = mapa
		carpetas[nombre] = carpeta
	end

	-- 1) Lo que se ve.
	local fallas, piezas, faltan = {}, 0, #datos.mallas
	for _, malla in datos.mallas do
		task.spawn(function()
			local ok, err = pcall(function()
				local nombre = malla.nombre
				local uri = if malla.id
					then "rbxassetid://" .. malla.id
					else prefijo .. malla.archivo
				local base = AssetService:CreateMeshPartAsync(Content.fromUri(uri), {
					CollisionFidelity = Enum.CollisionFidelity.Box,
					RenderFidelity = Enum.RenderFidelity.Automatic,
				})
				local esAgua = datos.agua ~= nil and datos.agua.n == nombre
				base.Name = nombre
				base.Anchored = true
				base.CanCollide = false
				base.CanTouch = false
				base.CanQuery = false
				base.Material = if neon[nombre]
					then Enum.Material.Neon
					elseif esAgua then Enum.Material.Glass
					else Enum.Material.SmoothPlastic
				base.Color = neon[nombre] or Color3.new(1, 1, 1)
				base.CastShadow = not neon[nombre] and not empieza(nombre, SIN_SOMBRA)
				local centro = Vector3.new(unpack(malla.centro))
				local movil = buscar(datos.moviles, nombre)
				local esPuerta = buscar(datos.puertas, nombre) ~= nil
				for numero, i in malla.lugares do
					local pieza = base:Clone()
					local destino: Instance = carpetas.Vista
					pieza.Size = base.Size * i[5]
					pieza.CFrame = lugar(i[1], i[2], i[3], i[4]) * CFrame.new(centro * i[5])
					if movil then
						animar(pieza, movil, numero, lugar(i[1], i[2], i[3], i[4]), i[5])
					end
					if esPuerta then
						hacerPuerta(pieza, datos.puertas)
					end
					if SE_APAGAN[nombre] then
						CollectionService:AddTag(pieza, "EventLight")
					end
					if nombre == "Campana" then -- la mece BellController; se oye desde todo el mapa
						local sitio = lugar(i[1], i[2], i[3], i[4])
						pieza:SetAttribute("Pivot", sitio.Position)
						pieza:SetAttribute("Axis", sitio.RightVector)
						CollectionService:AddTag(pieza, "EventBell")
						local campanario = Instance.new("Model")
						campanario.Name = "Campanario"
						campanario.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
						campanario.Parent = carpetas.Vista
						destino = campanario
					end
					if esAgua then
						pieza.Transparency = 0.25
						pieza:SetAttribute("LowY", CENTRO.Y + datos.agua.bajo)
						pieza:SetAttribute("HighY", CENTRO.Y + datos.agua.alto)
						CollectionService:AddTag(pieza, "TideWater")
					end
					pieza.Parent = destino
					piezas += 1
				end
			end)
			if not ok then
				table.insert(fallas, malla.nombre .. ": " .. tostring(err))
			end
			faltan -= 1
		end)
	end
	local inicio = os.clock()
	while faltan > 0 and os.clock() - inicio < 90 do
		task.wait(0.1)
	end
	assert(faltan == 0 and #fallas == 0, "No se cargaron: " .. table.concat(fallas, " | "))

	-- 2) Lo que choca.
	for _, c in datos.choques do
		local medida = Vector3.new(c[6], c[7], c[8])
		invisible("Choque", c[1], lugar(c[2], c[3], c[4], c[5]), medida, true).Parent =
			carpetas.Choques
	end

	-- Zonas seguras de la Estampida.
	if datos.zonas then
		local zonas = Instance.new("Folder")
		zonas.Name = "Zonas"
		zonas.Parent = mapa
		for _, z in datos.zonas do
			local centro, medida = Vector3.new(unpack(z.centro)), Vector3.new(unpack(z.medida))
			local sitio = lugar(centro.X, centro.Y, centro.Z)
			invisible(z.n, "box", sitio, medida, false).Parent = zonas
		end
	end

	-- Mar lejano: una malla mide 2048 como máximo, así que el horizonte se completa con losas.
	if datos.agua then
		for x = -1, 1 do
			for z = -1, 1 do
				if x ~= 0 or z ~= 0 then
					local losa = invisible(
						"Horizonte",
						"box",
						lugar(x * 2034, datos.agua.bajo - 0.5, z * 2034),
						Vector3.new(2048, 1, 2048),
						false
					)
					losa.Transparency = 0.25 -- igual que la malla del agua
					losa.Material = Enum.Material.Glass
					losa.Color = Color3.fromRGB(35, 207, 148)
					losa.Parent = carpetas.Vista
				end
			end
		end
	end

	-- 3) Las marcas.
	local destinos = {} -- "Tirolesa3" -> lugar de llegada
	for _, m in datos.marcas do
		local tipo = string.match(m[1], "^(%a+)B$")
		if tipo then
			destinos[tipo .. m[2]] = lugar(m[3], m[4], m[5]).Position
		end
	end
	local cuenta = {}
	for _, m in datos.marcas do
		local tipo, dato, donde = m[1], m[2], lugar(m[3], m[4], m[5], m[6])
		local parte, etiqueta = nil, nil
		local padre = carpetas.Marcas
		if tipo == "Spawn" then
			parte = invisible(
				"Spawn",
				"box",
				donde * CFrame.new(0, 0.5, 0),
				Vector3.new(4, 1, 4),
				false
			)
			padre = carpetas.Spawns
		elseif tipo == "Buff" then
			parte =
				invisible("BuffSpawn", "box", donde * CFrame.new(0, 2, 0), Vector3.one * 2, false)
			etiqueta, padre = "BuffSpawn", carpetas.BuffSpawns
		elseif tipo == "Trampolin" then
			parte = invisible("Trampolin", "cyl", donde, Vector3.new(7.4, 0.3, 7.4), true)
			parte.CanTouch = true
			parte:SetAttribute("BouncePower", 95)
			etiqueta = "Trampoline"
		elseif tipo == "LanzadorA" then
			local destino = destinos["Lanzador" .. dato]
			parte = invisible("Lanzador", "box", donde, Vector3.new(4.2, 0.2, 4.2), false)
			parte:SetAttribute("Target", destino + Vector3.new(0, 4, 0))
			parte:SetAttribute("Flight", datos.vuelos[dato])
			etiqueta = "Launcher"
		elseif tipo == "TirolesaA" then
			-- A ras de piso. La cuerda ya viene dibujada en el modelo.
			parte = invisible("Tirolesa", "box", donde, Vector3.new(6, 1, 6), false)
			parte:SetAttribute("Target", destinos["Tirolesa" .. dato])
			parte:SetAttribute("Rope", true)
			etiqueta = "Zipline"
		elseif tipo == "Metro" then
			parte = invisible(
				"Metro" .. dato,
				"box",
				donde * CFrame.new(0, 4, 0),
				Vector3.new(12, 8, 12),
				false
			)
			parte:SetAttribute("StopId", tonumber(dato))
			etiqueta = "MetroStop"
		elseif tipo == "Palanca" then
			parte = invisible("Palanca", "box", donde, Vector3.one * 2, false)
			parte:SetAttribute("Group", dato)
			etiqueta = "Lever"
		elseif tipo == "Luz" then
			parte = invisible("Luz", "box", donde, Vector3.one, false)
			local luz = Instance.new("PointLight")
			luz.Range = if datos.luz then datos.luz.alcance else 26
			luz.Brightness = if datos.luz then datos.luz.brillo else 0.7
			luz.Color = if datos.luz and datos.luz.color
				then Color3.fromRGB(unpack(datos.luz.color))
				else Color3.fromRGB(255, 226, 170)
			luz.Parent = parte
			if dato == "Verde" then -- la de las cápsulas del hospital: no se va con el apagón
				luz.Range, luz.Brightness = 15, 1
				luz.Color = Color3.fromRGB(60, 255, 140)
			else
				etiqueta = "EventLight"
			end
		end
		if parte then
			if etiqueta then
				CollectionService:AddTag(parte, etiqueta)
			end
			parte.Parent = padre
			cuenta[tipo] = (cuenta[tipo] or 0) + 1
		end
	end

	-- Zonas donde el ventilador te hace volar.
	for _, v in datos.vientos or {} do
		local centro, medida = Vector3.new(unpack(v.centro)), Vector3.new(unpack(v.medida))
		local sitio = lugar(centro.X, centro.Y, centro.Z)
		local zona = invisible("Viento", "box", sitio, medida, false)
		zona:SetAttribute("Push", Vector3.new(unpack(v.empuje)))
		zona:SetAttribute("Height", CENTRO.Y + v.altura)
		CollectionService:AddTag(zona, "WindZone")
		zona.Parent = carpetas.Marcas
	end

	-- 4) Datos del mapa. Con agua, caer por debajo de su nivel te regresa a piso firme.
	mapa:SetAttribute("MapId", datos.id)
	local primero = carpetas.Spawns:GetChildren()[1]
	assert(primero, "El mapa no tiene marcas Spawn")
	mapa:SetAttribute("FallReturn", primero.Position + Vector3.new(0, 4, 0))
	mapa:SetAttribute("FallY", CENTRO.Y + (if datos.agua then datos.agua.bajo else -12))

	local reserva = ServerStorage:FindFirstChild("Mapas") or Instance.new("Folder")
	reserva.Name = "Mapas"
	reserva.Parent = ServerStorage
	local puesto = Workspace:FindFirstChild("Mapa")
	local padre, anterior = reserva, reserva:FindFirstChild(datos.id)
	if puesto and puesto:GetAttribute("MapId") == datos.id then
		padre, anterior = Workspace, puesto
		mapa.Name = "Mapa"
	end
	if anterior then
		anterior:Destroy()
	end
	mapa.Parent = padre
	-- La versión vieja de un mapa podía traer terreno guardado aparte: esta no lo usa.
	local terrenos = ServerStorage:FindFirstChild("MapasTerreno")
	local terreno = terrenos and terrenos:FindFirstChild(datos.id)
	if terreno then
		terreno:Destroy()
	end
	local lista = {}
	for tipo, cuantas in cuenta do
		table.insert(lista, tipo .. " " .. cuantas)
	end
	table.sort(lista)
	return ("%s: %d mallas, %d piezas, %d choques, marcas: %s"):format(
		datos.id,
		#datos.mallas,
		piezas,
		#datos.choques,
		table.concat(lista, ", ")
	)
end
