-- Arma la plaza (el lobby, versión plaza-1) en Workspace.Lobby y pone la luz de día.
-- Los modelos se dibujan en Blender (escena.py) y llegan en Datos. Cómo usarlo: README.md.
-- Repetirlo rehace el lobby sin duplicar. Si algo falla, el lobby anterior queda intacto.

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local VERSION = "plaza-1"
-- Lejos de los mapas (están en X = 300, Z = 0 y el paisaje de Esmeralda llega a 2000 studs):
-- así no se ven entre ellos y el teléfono no carga los dos a la vez.
local CENTRO = Vector3.new(300, 60, 6000)
local AZUL, VERDE = Color3.fromRGB(120, 205, 255), Color3.fromRGB(150, 240, 90)
local AMARILLO = Color3.fromRGB(255, 214, 70)

local NEON = {
	Focos = Color3.fromRGB(255, 225, 130),
	Foco = Color3.fromRGB(255, 240, 200),
	Grietas = Color3.fromRGB(170, 255, 70),
	Remolino1 = Color3.fromRGB(165, 165, 165),
	Remolino2 = Color3.fromRGB(165, 165, 165),
	Remolino3 = Color3.fromRGB(165, 165, 165),
}
local SIN_SOMBRA = { "Lejos", "Nube", "Flores", "Grietas", "Foco", "Remolino" }
local LUZ_PORTAL = {
	Remolino1 = Color3.fromRGB(255, 170, 80),
	Remolino2 = Color3.fromRGB(80, 235, 160),
	Remolino3 = Color3.fromRGB(240, 110, 255),
}
local HABILIDADES = {
	Water = { "WATER BLASTER", "Pistola de agua", "Human / Humano", AZUL },
	Pusher = { "BOUNCY BAT", "Bate inflable", "Human / Humano", AZUL },
	Leap = { "LEAP", "Salto", "Zombie", VERDE },
	Roar = { "ROAR", "Rugido", "Zombie", VERDE },
}
-- El nombre lo trae la esfera (BuffController); aquí va solo qué hace, debajo de ella.
local PODERES = {
	Energy = { "Full energy", "Llena tu energía" },
	Shield = { "No grabs for 3 s", "No te agarran 3 s" },
	Recharge = { "Ability ready", "Habilidad lista" },
	Scent = { "Marks the nearest", "Marca al más cercano" },
}

local function lugar(x, y, z, giro)
	return CFrame.new(CENTRO + Vector3.new(x, y, z)) * CFrame.Angles(0, giro or 0, 0)
end

-- Movimiento: lo hace ObstacleController en cada pantalla (etiqueta "Obstacle").
local function mover(pieza, tipo, valores)
	pieza:SetAttribute("Kind", tipo)
	for nombre, valor in valores do
		pieza:SetAttribute(nombre, valor)
	end
	CollectionService:AddTag(pieza, "Obstacle")
end

local function animar(pieza, nombre, numero)
	if nombre == "Taxi" or nombre == "Auto" or nombre == "Patrulla" then
		-- Los coches le dan la vuelta a la plaza: los de afuera hacia un lado y los de adentro al otro.
		local radio = ((pieza.Position - CENTRO) * Vector3.new(1, 0, 1)).Magnitude
		mover(
			pieza,
			"Spin",
			{ Pivot = CENTRO, Speed = if radio > 86 then 0.17 else -0.2, Knock = 42 }
		)
	elseif nombre == "Moneda" then
		mover(pieza, "Spin", { Speed = 1.4 })
	elseif string.find(nombre, "Icono") then
		mover(pieza, "Spin", { Speed = 0.9 })
	elseif string.find(nombre, "Remolino") then
		mover(pieza, "Spin", { Speed = -0.8, Axis = pieza.CFrame.LookVector })
	elseif string.find(nombre, "Globo") then
		mover(
			pieza,
			"Slide",
			{ Offset = Vector3.new(0, 9, 0), Period = 9 + numero, Phase = numero }
		)
	elseif nombre == "Giro" then
		-- Más corta que el disco: se puede brincar o rodear por la orilla.
		pieza.Size = Vector3.new(6.4, 1.5, 1.5)
		pieza.Position -= Vector3.new(0, 0.55, 0)
		mover(pieza, "Spin", { Speed = 0.9, Knock = 26 })
	elseif nombre == "Empuja" then
		mover(
			pieza,
			"Slide",
			{ Offset = Vector3.new(0, 0, 6.5), Period = 3.4, Phase = numero * 1.7, Knock = 28 }
		)
	elseif nombre == "Parpa" then
		pieza.CanCollide = true
		pieza.Color = Color3.fromRGB(110, 225, 255)
		mover(pieza, "Blink", { Period = 5, OnFraction = 0.68, Phase = numero * 0.9 })
	end
end

-- Pieza invisible: choca (piso, paredes) o sirve de marca (portales, tienda, pedestales).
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

-- Cartel flotante: cada fila es { texto, alto (0 a 1), color }.
local function letrero(parte, filas, tamano, altura)
	local cartel = Instance.new("BillboardGui")
	cartel.Size = tamano
	cartel.StudsOffset = Vector3.new(0, altura, 0)
	cartel.DistanceLowerLimit = 24 -- de cerca no crece más
	cartel.MaxDistance = 75
	cartel.LightInfluence = 0
	local desde = 0
	for _, fila in filas do
		local texto = Instance.new("TextLabel")
		texto.Size = UDim2.fromScale(1, fila[2])
		texto.Position = UDim2.fromScale(0, desde)
		texto.BackgroundTransparency = 1
		texto.TextScaled = true
		texto.Font = Enum.Font.FredokaOne
		texto.TextColor3 = fila[3] or Color3.new(1, 1, 1)
		texto.Text = fila[1]
		local borde = Instance.new("UIStroke")
		borde.Thickness = 2
		borde.Color = Color3.fromRGB(35, 38, 74)
		borde.Parent = texto
		texto.Parent = cartel
		desde += fila[2]
	end
	cartel.Parent = parte
end

local function ponerLuz()
	pcall(function()
		Lighting.LightingStyle = Enum.LightingStyle.Realistic
	end)
	Lighting.ClockTime = 13.3
	Lighting.GeographicLatitude = 66
	Lighting.Brightness = 2.5
	Lighting.ExposureCompensation = 0.1
	Lighting.Ambient = Color3.fromRGB(120, 125, 145)
	Lighting.OutdoorAmbient = Color3.fromRGB(182, 186, 205)
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.ColorShift_Top = Color3.fromRGB(255, 236, 200)
	local efectos = {
		{
			"Atmosphere",
			{
				Density = 0.24,
				Offset = 0.1,
				Glare = 0,
				Haze = 1.1,
				Color = Color3.fromRGB(190, 224, 255),
				Decay = Color3.fromRGB(120, 180, 240),
			},
		},
		{
			"ColorCorrectionEffect",
			{
				Saturation = 0.12,
				Contrast = 0.04,
				Brightness = 0,
				TintColor = Color3.fromRGB(255, 252, 246),
			},
		},
		{ "BloomEffect", { Intensity = 0.35, Size = 22, Threshold = 1.6 } },
		{ "SunRaysEffect", { Intensity = 0.06, Spread = 0.7 } },
	}
	for _, clase in { "Sky", "DepthOfFieldEffect" } do -- cielo de noche y desenfoque de antes
		local viejo = Lighting:FindFirstChildOfClass(clase)
		if viejo then
			viejo:Destroy()
		end
	end
	Instance.new("Sky").Parent = Lighting
	for _, efecto in efectos do
		local objeto = Lighting:FindFirstChildOfClass(efecto[1]) or Instance.new(efecto[1])
		for propiedad, valor in efecto[2] do
			objeto[propiedad] = valor
		end
		objeto.Name = if efecto[1] == "ColorCorrectionEffect" then "ColorDia" else efecto[1]
		objeto.Parent = Lighting
	end
end

-- `prefijo` dice de dónde salen las mallas que aún no se suben a Roblox (solo para revisar).
return function(datos, prefijo)
	local lobby = Instance.new("Model")
	lobby.Name = "Lobby"
	local vista, choques, marcas =
		Instance.new("Folder"), Instance.new("Folder"), Instance.new("Folder")
	vista.Name, choques.Name, marcas.Name = "Vista", "Choques", "Marcas"
	vista.Parent, choques.Parent, marcas.Parent = lobby, lobby, lobby

	-- 1) Lo que se ve: mallas sin choque (chocan las piezas invisibles, que son más ligeras).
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
				base.Name = nombre
				base.Anchored = true
				base.CanCollide = false
				base.CanTouch = false
				base.CanQuery = false
				base.Material = if NEON[nombre]
					then Enum.Material.Neon
					else Enum.Material.SmoothPlastic
				base.Color = NEON[nombre] or Color3.new(1, 1, 1)
				for _, inicio in SIN_SOMBRA do
					if string.find(nombre, inicio) == 1 and nombre ~= "NubeMirador" then
						base.CastShadow = false
					end
				end
				local centro = Vector3.new(unpack(malla.centro))
				for numero, i in malla.lugares do
					local pieza = base:Clone()
					pieza.Size = base.Size * i[5]
					pieza.CFrame = lugar(i[1], i[2], i[3], i[4]) * CFrame.new(centro * i[5])
					animar(pieza, nombre, numero)
					if LUZ_PORTAL[nombre] or nombre == "Tienda" then
						local luz = Instance.new("PointLight")
						luz.Range = if nombre == "Tienda" then 34 else 22
						luz.Brightness = 1.5
						luz.Color = LUZ_PORTAL[nombre] or Color3.fromRGB(255, 226, 180)
						luz.Parent = pieza
					end
					pieza.Parent = vista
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
		invisible(
			"Choque",
			c[1],
			lugar(c[2], c[3], c[4], c[5]),
			Vector3.new(c[6], c[7], c[8]),
			true
		).Parent =
			choques
	end

	-- 3) Los puntos con función.
	local nube = CENTRO
	for _, m in datos.marcas do
		if m[1] == "NubeCentro" then
			nube = CENTRO + Vector3.new(m[3], m[4], m[5])
		end
	end
	for _, m in datos.marcas do
		local tipo, dato, donde = m[1], m[2], lugar(m[3], m[4], m[5], m[6])
		local parte
		if tipo == "Portal" then
			parte = invisible("Portal" .. dato, "box", donde, Vector3.new(12.5, 14, 8), false)
			parte:SetAttribute("MapId", dato)
			CollectionService:AddTag(parte, "MapPortal")
		elseif tipo == "Tienda" then
			parte = invisible("ZonaTienda", "box", donde, Vector3.new(28, 9, 16), false)
			CollectionService:AddTag(parte, "ShopZone")
		elseif tipo == "Habilidad" then
			parte = invisible("Habilidad" .. dato, "box", donde, Vector3.one, false)
			parte:SetAttribute("SkillId", dato)
			CollectionService:AddTag(parte, "TrainingPad")
			local h = HABILIDADES[dato]
			letrero(
				parte,
				{ { h[1], 0.46, h[4] }, { h[2], 0.3 }, { h[3], 0.24 } },
				UDim2.fromScale(5.8, 2.5),
				2.6
			)
		elseif tipo == "Poder" then
			parte = invisible("Poder" .. dato, "box", donde, Vector3.one, false)
			parte:SetAttribute("BuffId", dato)
			CollectionService:AddTag(parte, "BuffPractice")
			local p = PODERES[dato]
			letrero(parte, { { p[1], 0.52 }, { p[2], 0.48 } }, UDim2.fromScale(5.4, 1.2), -2)
		elseif tipo == "Tabla" then
			parte = invisible("TablaSemana", "box", donde, Vector3.new(14.6, 7.9, 0.1), false)
			CollectionService:AddTag(parte, "WeeklyBoard")
		elseif tipo == "Muneco" then
			parte = invisible("Muneco", "box", donde, Vector3.new(1, 0.2, 1), false)
			CollectionService:AddTag(parte, "TrainingDummy")
		elseif tipo == "Trampolin" then
			parte = invisible("Trampolin", "cyl", donde, Vector3.new(7.4, 0.3, 7.4), true)
			parte.CanTouch = true
			parte:SetAttribute("BouncePower", 95)
			CollectionService:AddTag(parte, "Trampoline")
		elseif tipo == "Lanzador" then
			parte = invisible("LanzadorNube", "box", donde, Vector3.new(4.2, 0.2, 4.2), false)
			parte:SetAttribute("Target", nube + Vector3.new(0, 4, 0))
			parte:SetAttribute("Flight", 1.5)
			CollectionService:AddTag(parte, "Launcher")
		end
		if parte then
			parte.Parent = marcas
		end
	end

	-- 4) Aparición en el centro, mirando a la mano. Si alguien se sale, una losa lo regresa.
	local aparicion = CFrame.new(CENTRO + Vector3.new(0, 0.2, 6))
	local losa = invisible(
		"Regreso",
		"box",
		CFrame.new(CENTRO - Vector3.new(0, 40, 0)),
		Vector3.new(900, 8, 900),
		false
	)
	losa.CanTouch = true
	losa:SetAttribute("ReturnCFrame", aparicion + Vector3.new(0, 4, 0))
	CollectionService:AddTag(losa, "LobbyReturn")
	losa.Parent = marcas

	-- 5) Cambiar el lobby anterior por este. Siempre cargado: es ligero y así nadie cae al volver.
	local anterior = Workspace:FindFirstChild("Lobby")
	if anterior then
		anterior:Destroy()
	end
	lobby.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	lobby:SetAttribute("Version", VERSION)
	lobby.Parent = Workspace

	local punto = Workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
	punto.Anchored = true
	punto.Neutral = true
	punto.AllowTeamChangeOnTouch = false
	punto.Duration = 0 -- sin escudo: en el lobby no hay daño
	punto.Size = Vector3.new(14, 0.4, 14)
	punto.Transparency = 1
	punto.CanCollide = false
	punto.CFrame = aparicion
	for _, hijo in punto:GetChildren() do
		if hijo:IsA("Decal") then
			hijo:Destroy()
		end
	end
	punto.Parent = Workspace

	ponerLuz()
	return ("Lobby %s: %d mallas, %d piezas, %d choques"):format(
		VERSION,
		#datos.mallas,
		piezas,
		#datos.choques
	)
end
