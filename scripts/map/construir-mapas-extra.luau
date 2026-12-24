--!strict
--[[
	Construye los mapas "Dentro del arcade" (Estampida) y "Planeta Esmeralda" (Infección).
	Diseño y medidas: docs/mapas/arcade.md y docs/mapas/esmeralda.md.

	Cómo usarlo: en Studio, en modo EDICIÓN, guarda antes una versión del lugar y ejecuta este
	archivo una vez. Los deja en ServerStorage.Mapas; MapService los saca cuando toca jugarlos.
	Repetirlo los rehace sin duplicar (y borra los retoques hechos a mano dentro de ellos).

	Cómo está organizado:
	  1. Colores.   2. Funciones para fabricar piezas.
	  3. Arcade.    4. Esmeralda.    5. Revisiones y construcción.

	Las X se cuentan desde el centro del mapa (X = 300 en el mundo, como el patio).
	La cara de arriba del suelo está en Y = 1.
]]

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

assert(not RunService:IsRunning(), "Ejecuta este script en modo edición, no durante una prueba.")

local CENTER_X = 300
local MAX_PIECES = 2500

----------------------------------------------------------------------------------------------
-- 1. Colores
----------------------------------------------------------------------------------------------

type Look = { color: Color3, material: Enum.Material, transparency: number }

local function look(r: number, g: number, b: number, material: Enum.Material?, alpha: number?): Look
	return {
		color = Color3.fromRGB(r, g, b),
		material = material or Enum.Material.SmoothPlastic,
		transparency = alpha or 0,
	}
end

local NEON = Enum.Material.Neon
local INVISIBLE = look(255, 255, 255, nil, 1)
local NEGRO = look(22, 20, 34)
local ROSA = look(240, 70, 190, NEON)
local CIAN = look(50, 210, 240, NEON)
local AMARILLO = look(250, 205, 60, NEON)
local MORADO = look(140, 80, 240, NEON)
local VERDE = look(90, 230, 110, NEON)
-- El mismo color más apagado: las piezas grandes de neón deslumbran.
local function dim(source: Look, factor: number, material: Enum.Material?): Look
	local c = source.color
	return {
		color = Color3.new(c.R * factor, c.G * factor, c.B * factor),
		material = material or source.material,
		transparency = source.transparency,
	}
end
local NEONES = { ROSA, CIAN, AMARILLO, MORADO, VERDE }

----------------------------------------------------------------------------------------------
-- 2. Funciones para fabricar piezas
----------------------------------------------------------------------------------------------

type Picture = { id: string, studs: number, color: Color3 }
type Image = { id: string, offset: Vector2, size: Vector2 } -- recorte en pixeles
type Model3D = { id: string, size: Vector3, center: Vector3 } -- modelo subido y sus medidas

type Piece = {
	name: string,
	size: Vector3,
	position: Vector3,
	look: Look,
	kind: string, -- Solid (choca), Deco (adorno), Ghost (no choca, se mueve), Spawn, Zone, Buff
	shape: string, -- Block, Pole, Tube, Ball, Wedge, Mesh
	yaw: number, -- giro en grados
	pitch: number, -- inclinación en grados
	text: string?,
	face: Enum.NormalId?,
	light: number?,
	tag: string?,
	attributes: { [string]: any }?,
	mesh: string?, -- modelo 3D (MeshId) si shape es Mesh
	spray: boolean?, -- chorro de vapor (géiser)
	picture: Picture?, -- dibujo que se repite en la cara de arriba
	image: Image?, -- pantalla encendida en la cara del frente
}

local pieces: { Piece } = {}

local function add(
	name: string,
	size: Vector3,
	position: Vector3,
	appearance: Look,
	kind: string?
): Piece
	local piece: Piece = {
		name = name,
		size = size,
		position = position + Vector3.new(CENTER_X, 0, 0),
		look = appearance,
		kind = kind or "Solid",
		shape = "Block",
		yaw = 0,
		pitch = 0,
	}
	table.insert(pieces, piece)
	return piece
end

-- Caja descrita por sus bordes: de x1 a x2, de y1 a y2 y de z1 a z2.
local function box(
	name: string,
	x1: number,
	x2: number,
	y1: number,
	y2: number,
	z1: number,
	z2: number,
	appearance: Look,
	kind: string?
): Piece
	return add(
		name,
		Vector3.new(math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1)),
		Vector3.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2),
		appearance,
		kind
	)
end

-- Cilindro de pie.
local function pole(
	name: string,
	diameter: number,
	x: number,
	y1: number,
	y2: number,
	z: number,
	appearance: Look,
	kind: string?
): Piece
	local piece = add(
		name,
		Vector3.new(diameter, y2 - y1, diameter),
		Vector3.new(x, (y1 + y2) / 2, z),
		appearance,
		kind
	)
	piece.shape = "Pole"
	return piece
end

-- Cilindro acostado a lo largo de X (solo adorno).
local function tube(
	name: string,
	diameter: number,
	x1: number,
	x2: number,
	y: number,
	z: number,
	appearance: Look
): Piece
	local piece = add(
		name,
		Vector3.new(x2 - x1, diameter, diameter),
		Vector3.new((x1 + x2) / 2, y, z),
		appearance,
		"Deco"
	)
	piece.shape = "Tube"
	return piece
end

-- Modelo 3D: `base` es el punto (0, 0, 0) del modelo y `scale` cuánto se agranda.
local function model3D(
	name: string,
	source: Model3D,
	scale: Vector3,
	base: Vector3,
	appearance: Look,
	kind: string,
	yaw: number?
): Piece
	local turn = CFrame.Angles(0, math.rad(yaw or 0), 0)
	local piece =
		add(name, source.size * scale, base + turn * (source.center * scale), appearance, kind)
	piece.shape = "Mesh"
	piece.mesh = source.id
	piece.yaw = yaw or 0
	return piece
end

local function ball(
	name: string,
	diameter: number,
	x: number,
	y: number,
	z: number,
	appearance: Look,
	kind: string?
): Piece
	local piece = add(
		name,
		Vector3.new(diameter, diameter, diameter),
		Vector3.new(x, y, z),
		appearance,
		kind or "Deco"
	)
	piece.shape = "Ball"
	return piece
end

-- Pieza que se mueve (la mueve ObstacleController en cada cliente).
local function moving(piece: Piece, attributes: { [string]: any }): Piece
	piece.tag = "Obstacle"
	piece.attributes = attributes
	return piece
end

local function spawnAt(x: number, y: number, z: number)
	box("Spawn", x - 2, x + 2, y, y + 1, z - 2, z + 2, INVISIBLE, "Spawn")
end

local function buffAt(x: number, y: number, z: number)
	box("BuffSpawn", x - 1, x + 1, y + 1, y + 3, z - 1, z + 1, INVISIBLE, "Buff")
end

-- Terreno de un mapa: `height` da la altura del suelo y `slotAt` el material de cada celda.
type Ground = {
	half: number, -- medio lado de la zona (studs)
	bottom: number,
	top: number,
	water: number, -- altura del agua
	height: (x: number, z: number) -> number,
	slotAt: (x: number, y: number, z: number, height: number, steep: number) -> number,
}

type Plan = {
	id: string,
	version: string,
	fallY: number,
	fallReturn: Vector3,
	pieces: { Piece },
	ground: Ground?,
}
local plans: { Plan } = {}

local function finish(
	id: string,
	version: string,
	fallY: number,
	fallReturn: Vector3,
	ground: Ground?
)
	table.insert(plans, {
		id = id,
		version = version,
		fallY = fallY,
		fallReturn = fallReturn + Vector3.new(CENTER_X, 0, 0),
		pieces = pieces,
		ground = ground,
	})
	pieces = {}
end

----------------------------------------------------------------------------------------------
-- 3. Dentro del arcade: eres del tamaño de un juguete y corres entre maquinitas gigantes.
--    Pista de 360 de largo por 70 de ancho entre las dos zonas.
----------------------------------------------------------------------------------------------

do
	-- Modelos de modelos-arcade.luau ya subidos: id, medidas y centro.
	local MAQUINA: Model3D = {
		id = "rbxassetid://76824914322596",
		size = Vector3.new(0.5, 1, 0.71),
		center = Vector3.new(0, 0.5, -0.055),
	}
	local MAQUINA_NEON: Model3D = {
		id = "rbxassetid://105253471180775",
		size = Vector3.new(0.508, 1.0124, 0.7212),
		center = Vector3.new(0, 0.5016, -0.0564),
	}
	local MONSTRUO: Model3D = {
		id = "rbxassetid://109797075347872",
		size = Vector3.new(14, 12, 6),
		center = Vector3.new(0, 6, 0),
	}
	local MONSTRUO_CARA: Model3D = {
		id = "rbxassetid://92042763656754",
		size = Vector3.new(12, 6, 6.6),
		center = Vector3.new(0, 5, 0),
	}
	local LOSETA: Model3D = {
		id = "rbxassetid://85985912740511",
		size = Vector3.new(9.4, 1, 11.2),
		center = Vector3.new(0, 0.5, 0),
	}
	local BOTON: Model3D = {
		id = "rbxassetid://127329703916031",
		size = Vector3.new(9.8, 3.1, 9.8),
		center = Vector3.new(0, 1.55, 0),
	}
	local PALANCA: Model3D = {
		id = "rbxassetid://95111497067111",
		size = Vector3.new(13.2, 24.6, 13.2),
		center = Vector3.new(0, 12.3, 0),
	}
	local BARRA: Model3D = {
		id = "rbxassetid://82073159744608",
		size = Vector3.new(22, 1.6, 1.6),
		center = Vector3.zero,
	}
	local ICONOS: { Model3D } = {
		{
			id = "rbxassetid://114291047675685", -- moneda
			size = Vector3.new(9, 9, 2),
			center = Vector3.zero,
		},
		{
			id = "rbxassetid://132551199294506", -- corazón
			size = Vector3.new(9, 8, 2),
			center = Vector3.zero,
		},
		{
			id = "rbxassetid://101854794724365", -- estrella
			size = Vector3.new(9, 9, 2),
			center = Vector3.zero,
		},
	}
	-- Imágenes de scripts/arte/arcade/pintar.py. Las pantallas van de 4 en 4.
	local PANTALLAS = { "rbxassetid://136368028962992", "rbxassetid://78223743744945" }
	local LETREROS = "rbxassetid://114641500479519"
	local ALFOMBRA = "rbxassetid://127001156570281"
	local CUADRICULA = "rbxassetid://122688941938746"

	local PISO = look(24, 16, 58)
	local PARED = look(40, 30, 84)
	local CASCO = look(30, 22, 62)
	local MODELO = look(255, 255, 255)
	local AZUL = look(24, 66, 150)
	local NARANJA = look(176, 78, 30)
	local HALF = 35 -- medio ancho de la pista
	local LARGO = 180 -- del centro al borde de cada zona
	local FONDO = 24 -- fondo de cada zona
	local END = LARGO + FONDO
	local SALA = -30 -- piso de la sala gigante, debajo de la pista

	-- El color dice dónde estás: cian en la zona azul, rosa en medio y naranja al final.
	local function hue(x: number): Look
		local t = math.clamp(x / END, -1, 1)
		local middle = Color3.fromRGB(240, 60, 200)
		local edge = if t < 0 then Color3.fromRGB(40, 200, 250) else Color3.fromRGB(255, 140, 40)
		local c = middle:Lerp(edge, math.abs(t))
		return { color = c, material = NEON, transparency = 0 }
	end

	-- Piso firme con dibujo arriba y borde de neón.
	local function floor(x1: number, x2: number, base: Look, picture: Picture)
		local slab = box("Piso", x1, x2, -3, 1, -HALF, HALF, base)
		slab.picture = picture
		for _, x in { x1 + 0.3, x2 - 0.3 } do
			box("Borde", x - 0.3, x + 0.3, 0.96, 1.1, -HALF, HALF, hue(x), "Deco")
		end
	end
	local rug: Picture = { id = ALFOMBRA, studs = 40, color = Color3.new(1, 1, 1) }
	local function lines(color: Color3): Picture
		return { id = CUADRICULA, studs = 8, color = color }
	end
	floor(-END, -LARGO, AZUL, lines(Color3.fromRGB(90, 230, 255)))
	floor(LARGO, END, NARANJA, lines(Color3.fromRGB(255, 210, 90)))
	floor(-LARGO, -70, PISO, rug)
	floor(-10, 10, PISO, rug)
	floor(70, LARGO, PISO, rug)
	box("ZonaA", -END, -LARGO, 1, 13, -HALF, HALF, INVISIBLE, "Zone")
	box("ZonaB", LARGO, END, 1, 13, -HALF, HALF, INVISIBLE, "Zone")

	-- Orillas: pared baja y tubo inflable, con una barrera invisible encima.
	for _, side in { -1, 1 } do
		local z1, z2 = side * HALF, side * (HALF + 2)
		box("Pared", -END - 2, END + 2, -3, 5, z1, z2, PARED)
		box("Barrera", -END - 2, END + 2, 5, 40, z1, z2, INVISIBLE, "Barrier")
		for index = 0, 16 do
			local x = -192 + index * 24
			local tone = if index % 2 == 0 then 0.75 else 0.32
			tube(
				"Tubo",
				3,
				x - 12,
				x + 12,
				5.2,
				side * (HALF + 1),
				dim(hue(x), tone, Enum.Material.SmoothPlastic)
			)
			box(
				"Neon",
				x - 12,
				x + 12,
				2.6,
				3,
				side * (HALF - 0.1),
				side * (HALF + 0.1),
				hue(x),
				"Deco"
			)
		end
		local x1, x2 = side * END, side * (END + 2)
		box("Pared", x1, x2, -3, 9, -HALF, HALF, PARED)
		box("Barrera", x1, x2, 9, 40, -HALF, HALF, INVISIBLE, "Barrier")
	end

	-- Sala gigante: cuadrícula de luz hasta el horizonte y columnas que sostienen la pista.
	local hall = box("Sala", -900, 900, SALA - 2, SALA, -420, 420, look(20, 10, 48), "Deco")
	hall.picture = { id = CUADRICULA, studs = 30, color = Color3.fromRGB(255, 70, 220) }
	for _, x in { -192, -125, -76, 76, 125, 192 } do
		for _, z in { -24, 24 } do
			pole("Columna", 5, x, SALA, -3, z, CASCO, "Deco")
			pole("ColumnaLuz", 5.4, x, -6, -5.2, z, hue(x), "Deco")
		end
	end

	-- Maquinita de `h` studs de alto con su pantalla y su letrero. El frente mira a -Z sin girar.
	local function machine(x: number, y: number, z: number, h: number, yaw: number, game: number)
		local base = Vector3.new(x, y, z)
		local turn = CFrame.Angles(0, math.rad(yaw), 0)
		model3D("Maquinita", MAQUINA, Vector3.one * h, base, MODELO, "Deco", yaw)
		model3D("MaquinitaLuz", MAQUINA_NEON, Vector3.one * h, base, hue(x), "Deco", yaw)
		local function panel(
			name: string,
			width: number,
			height: number,
			at: Vector3,
			pitch: number
		): Piece
			local piece = add(
				name,
				Vector3.new(width * h, height * h, 0.1),
				base + turn * (at * h),
				NEGRO,
				"Deco"
			)
			piece.yaw, piece.pitch = yaw, pitch
			return piece
		end
		local spot = (game - 1) % 4
		panel("Pantalla", 0.41, 0.3, Vector3.new(0, 0.654, -0.105), 23.3).image = {
			id = PANTALLAS[(game - 1) // 4 + 1],
			offset = Vector2.new(spot % 2 * 512, spot // 2 * 448),
			size = Vector2.new(512, 448),
		}
		panel("Letrero", 0.42, 0.14, Vector3.new(0, 0.9, -0.2285), 6.5).image = {
			id = LETREROS,
			offset = Vector2.new((game - 1) % 2 * 512, (game - 1) // 2 * 160),
			size = Vector2.new(512, 160),
		}
	end
	-- Dos filas de maquinitas gigantes, una a cada lado.
	for index = 0, 9 do
		local x = -189 + index * 42
		machine(x, SALA, -76, 72, 180, index % 8 + 1)
		machine(x, SALA, 76, 72, 0, (index + 4) % 8 + 1)
	end
	-- Maquinitas chicas para taparse. `turn` = hacia dónde miran (1 = este, -1 = oeste).
	local function cover(x: number, z: number, turn: number, game: number)
		box("MaquinitaChoque", x - 3, x + 3, 1, 12, z - 2.8, z + 2.8, INVISIBLE)
		machine(x - turn * 0.6, 1, z, 11, turn * -90, game)
	end
	for side = -1, 1, 2 do
		local first = if side < 0 then 0 else 4
		cover(side * 164, -20, side, first + 1)
		cover(side * 164, 20, side, first + 2)
		cover(side * 156, 0, side, first + 4)
		cover(side * 79, -14, side, first + 3)
		cover(side * 79, 14, side, first + 2)
	end

	-- Tramo 1 (oeste): barras que giran. Se saltan o se rodean.
	local function spinner(
		x: number,
		z: number,
		length: number,
		speed: number,
		phase: number,
		neon: Look
	)
		pole("Eje", 3.4, x, 1, 4.4, z, CASCO)
		pole("EjeLuz", 3.8, x, 1, 1.5, z, neon, "Deco")
		model3D(
			"EjeBoton",
			BOTON,
			Vector3.new(0.42, 0.6, 0.42),
			Vector3.new(x, 3.9, z),
			dim(neon, 0.9, Enum.Material.SmoothPlastic),
			"Deco"
		)
		moving(
			model3D(
				"Barra",
				BARRA,
				Vector3.new(length / BARRA.size.X, 1, 1),
				Vector3.new(x, 2.6, z),
				MODELO,
				"Ghost"
			),
			{
				Kind = "Spin",
				Pivot = Vector3.new(x + CENTER_X, 2.6, z),
				Speed = speed,
				Phase = phase,
				Knock = 46,
			}
		)
	end
	spinner(-134, -22, 22, 1.5, 0, ROSA)
	spinner(-134, 0, 22, -1.5, 0.8, CIAN)
	spinner(-134, 22, 22, 1.5, 1.6, ROSA)
	spinner(-105, -11, 23, -1.9, 0.4, AMARILLO)
	spinner(-105, 11, 23, 1.9, 1.2, AMARILLO)

	-- Tramos 2 y 3: hoyo con tres caminos. Puente seguro (lejos del centro), pisos que se
	-- apagan (centro) y botones para saltar (el otro lado).
	local function pit(side: number, safe: number)
		local x1, x2 = side * 10, side * 70
		local bridge = box("Puente", x1, x2, -1, 1, safe * 25, safe * 34, look(22, 74, 62))
		bridge.picture = lines(Color3.fromRGB(110, 255, 150))
		box("PuenteBorde", x1, x2, 0.96, 1.14, safe * 25, safe * 25.5, VERDE, "Deco")
		box("PuenteBorde", x1, x2, 0.96, 1.14, safe * 33.5, safe * 34, VERDE, "Deco")
		for _, x in { 28, 52 } do
			local left, right = side * x - 2, side * x + 2
			box("Escalon", left, right, 1, 3.4, safe * 25, safe * 34, CASCO)
			box("EscalonLuz", left, right, 3.4, 3.6, safe * 25, safe * 34, dim(VERDE, 0.7))
		end
		for column = 0, 5 do
			for row = -1, 1 do
				local neon = NEONES[(column + row + 5) % #NEONES + 1]
				local tile = model3D(
					"PisoLuz",
					LOSETA,
					Vector3.one,
					Vector3.new(side * (15 + column * 10), 0, row * 12),
					dim(neon, 0.6),
					"Solid"
				)
				moving(tile, {
					Kind = "Blink",
					Period = 6,
					OnFraction = 0.66,
					Phase = ((column * 0.19) + (row + 1) * 0.31) % 1,
					Unsafe = true,
				})
			end
		end
		for index = 0, 3 do
			local x, z = side * (18 + index * 14.7), -safe * 28
			pole("BotonBase", 9, x, -2, 0.4, z, INVISIBLE)
			pole("BotonSalto", 7.6, x, 0.4, 1, z, INVISIBLE)
			local neon = NEONES[index + 1]
			model3D(
				"Boton",
				BOTON,
				Vector3.new(0.94, 1, 0.94),
				Vector3.new(x, -2.05, z),
				dim(neon, 0.75),
				"Deco"
			)
			pole("BotonTallo", 3, x, SALA, -2, z, CASCO, "Deco")
			pole("BotonAro", 3.6, x, -9, -8.4, z, neon, "Deco")
		end
	end
	pit(-1, -1)
	pit(1, 1)

	-- Centro: palanca gigante.
	pole("PalancaChoque", 12, 0, 1, 2.6, 0, INVISIBLE)
	pole("PaloChoque", 2.4, 0, 2.6, 17, 0, INVISIBLE)
	model3D("Palanca", PALANCA, Vector3.one, Vector3.new(0, 1, 0), MODELO, "Deco")
	pole("PalancaLuz", 14.4, 0, 1, 1.2, 0, CIAN, "Deco")

	-- Tramo 4 (este): monstruos de pixeles que van y vienen.
	local function pusher(x: number, period: number, phase: number, neon: Look)
		local function attributes(knock: number): { [string]: any }
			return {
				Kind = "Slide",
				Offset = Vector3.new(0, 0, 21),
				Period = period,
				Phase = phase,
				Knock = knock,
			}
		end
		local scale = Vector3.new(0.86, 0.66, 0.84)
		local base = Vector3.new(x, 1.1, 0)
		moving(
			model3D("Monstruo", MONSTRUO, scale, base, dim(neon, 0.8), "Ghost", 90),
			attributes(40)
		)
		moving(
			model3D("MonstruoCara", MONSTRUO_CARA, scale, base, MODELO, "Ghost", 90),
			attributes(0)
		)
		box("Riel", x - 0.9, x + 0.9, 0.96, 1.06, -28.4, 28.4, CASCO, "Deco")
		box("Riel", x - 0.3, x + 0.3, 0.96, 1.12, -28, 28, neon, "Deco")
	end
	pusher(96, 4.4, 0, VERDE)
	pusher(110, 3.8, 0.3, ROSA)
	pusher(124, 4.2, 0.6, CIAN)
	pusher(138, 3.6, 0.15, AMARILLO)

	-- Túnel de luces: arcos con esquinas cortadas a lo largo de toda la pista.
	local function strip(
		x: number,
		wide: number,
		thick: number,
		from: Vector2,
		to: Vector2,
		paint: Look
	): Piece
		local along = to - from -- X es el ancho de la pista (Z) y Y la altura
		local piece = add(
			"Arco",
			Vector3.new(wide, along.Magnitude + thick * 0.4, thick),
			Vector3.new(x, (from.Y + to.Y) / 2, (from.X + to.X) / 2),
			paint,
			"Deco"
		)
		piece.pitch = math.deg(math.atan2(along.X, along.Y))
		return piece
	end
	local CORNERS = {
		Vector2.new(-38.4, -3),
		Vector2.new(-38.4, 25),
		Vector2.new(-29, 34),
		Vector2.new(29, 34),
		Vector2.new(38.4, 25),
		Vector2.new(38.4, -3),
	}
	for index = 0, 8 do
		local x = -180 + index * 45
		for corner = 1, #CORNERS - 1 do
			strip(x, 2.4, 1.8, CORNERS[corner], CORNERS[corner + 1], CASCO)
			local light = strip(x, 2.8, 0.7, CORNERS[corner], CORNERS[corner + 1], hue(x))
			if corner == 3 then
				light.light = 55
			end
		end
	end
	for _, side in { -1, 1 } do
		local x = side * (END + 1)
		local board = box("Letrero", x - 0.4, x + 0.4, 11, 25, -25, 25, NEGRO, "Deco")
		board.text = if side < 0 then "ZONA AZUL" else "ZONA NARANJA"
		board.face = if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left
		for _, line in
			{
				{ 10.6, 11.4, -25.4, 25.4 },
				{ 24.6, 25.4, -25.4, 25.4 },
				{ 11, 25, -25.4, -24.6 },
				{ 11, 25, 24.6, 25.4 },
			}
		do
			box("Marco", x - 0.8, x + 0.8, line[1], line[2], line[3], line[4], hue(x), "Deco")
		end
	end

	-- Monedas, corazones y estrellas que giran sobre la pista.
	for index, spot in
		{
			{ -157, -26 },
			{ -120, 0 },
			{ -90, 18 },
			{ -22, 0 },
			{ 22, 0 },
			{ 90, -18 },
			{ 117, 0 },
			{ 157, 26 },
		}
	do
		local x, z = spot[1], spot[2]
		moving(
			model3D(
				"Icono",
				ICONOS[index % #ICONOS + 1],
				Vector3.one * 0.55,
				Vector3.new(x, 18, z),
				MODELO,
				"Ghost"
			),
			{
				Kind = "Spin",
				Pivot = Vector3.new(x + CENTER_X, 18, z),
				Speed = 1.4,
				Phase = index,
				Knock = 0,
			}
		)
	end

	-- Apariciones: 6 en las zonas y 10 en los pisos firmes de la franja.
	for _, z in { -20, 0, 20 } do
		spawnAt(-192, 1, z)
		spawnAt(192, 1, z)
	end
	for _, spot in
		{
			{ -90, -27 },
			{ -90, 0 },
			{ -90, 27 },
			{ 0, -22 },
			{ 0, 22 },
			{ 86, -27 },
			{ 86, 0 },
			{ 86, 27 },
			{ 148, -28 },
			{ -150, 28 },
		}
	do
		spawnAt(spot[1], 1, spot[2])
	end
	for _, spot in
		{
			{ -146, -12 },
			{ -88, 7 },
			{ 0, -12 },
			{ 0, 12 },
			{ 88, -7 },
			{ 146, 12 },
			{ -40, -29.5 },
			{ 40, 29.5 },
		}
	do
		buffAt(spot[1], 1, spot[2])
	end
	finish("Arcade", "arcade-2", -8, Vector3.new(0, 6, 20))
end

----------------------------------------------------------------------------------------------
-- 4. Planeta Esmeralda: islas de terreno con costa irregular, acantilados y casas con cuernos
----------------------------------------------------------------------------------------------

do
	-- Modelos de modelos-esmeralda.luau ya subidos, y lo que miden por cada stud de ancho.
	local CASA, CASA_SIZE = "rbxassetid://85471944476958", Vector3.new(1.0066, 0.9101, 1.075)
	local COPA, COPA_SIZE = "rbxassetid://118444067838319", Vector3.new(0.9701, 1.0009, 0.9649)

	-- Materiales propios del terreno (espacios 23 en adelante; ver custom-terrain-materials).
	local PASTO, PASTO_HONDO, ARENA, ROSA_ROCA, CAFE_ROCA, CLARA_ROCA = 23, 24, 25, 26, 27, 28
	local terrain = Workspace.Terrain
	local function slot(index: number, material: Enum.Material, r: number, g: number, b: number)
		terrain:SetMaterialSlot(index, material, "", Color3.fromRGB(r, g, b))
	end
	slot(PASTO, Enum.Material.Grass, 38, 118, 226)
	slot(PASTO_HONDO, Enum.Material.Grass, 24, 88, 186)
	slot(ARENA, Enum.Material.Sand, 226, 200, 142)
	slot(ROSA_ROCA, Enum.Material.Rock, 214, 118, 150)
	slot(CAFE_ROCA, Enum.Material.Rock, 204, 138, 118)
	slot(CLARA_ROCA, Enum.Material.Rock, 232, 176, 172)
	terrain.WaterColor = Color3.fromRGB(22, 104, 64)
	terrain.WaterTransparency = 0.1
	terrain.WaterReflectance = 0.2
	terrain.WaterWaveSize = 0.05
	terrain.WaterWaveSpeed = 6

	local TRONCO = look(134, 98, 92, Enum.Material.Wood)
	local PIEDRA = look(206, 166, 140, Enum.Material.Slate)
	local ESPUMA = look(150, 240, 214)
	local WATER = -6
	local SEABED = -16

	type Island = { x: number, z: number, r: number }
	local islands: { [string]: Island } = {
		C = { x = 0, z = 0, r = 38 },
		NO = { x = -84, z = -66, r = 33 },
		NE = { x = 84, z = -66, r = 33 },
		SO = { x = -84, z = 66, r = 33 },
		SE = { x = 84, z = 66, r = 33 },
		N = { x = 0, z = -88, r = 21 },
		S = { x = 0, z = 88, r = 21 },
		O = { x = -106, z = 0, r = 19 },
		E = { x = 106, z = 0, r = 19 },
	}
	local BRIDGES = {
		{ "NO", "N" },
		{ "N", "NE" },
		{ "SO", "S" },
		{ "S", "SE" },
		{ "NO", "O" },
		{ "O", "SO" },
		{ "NE", "E" },
		{ "E", "SE" },
		{ "C", "NO" },
		{ "C", "SE" },
		{ "C", "N" },
		{ "C", "S" },
	}

	-- Torres y mesetas de roca: centro, radio y altura. Las de la orilla del área de juego
	-- salen del agua, así no quitan espacio para correr.
	type Mesa = { x: number, z: number, r: number, h: number }
	local mesas: { Mesa } = {
		{ x = -136, z = -104, r = 17, h = 74 },
		{ x = -122, z = -126, r = 14, h = 40 },
		{ x = 142, z = 100, r = 18, h = 62 },
		{ x = 44, z = -136, r = 13, h = 50 },
		{ x = -46, z = 128, r = 12, h = 26 },
		{ x = 146, z = -34, r = 13, h = 46 },
		{ x = -148, z = 34, r = 14, h = 34 },
		{ x = 136, z = -118, r = 20, h = 30 },
		{ x = -138, z = 108, r = 18, h = 44 },
	}
	-- Islas bajas: las de juego y las del paisaje lejano (a esas no se llega).
	local lands: { Island } = {}
	for _, island in islands do
		table.insert(lands, { x = island.x, z = island.z, r = island.r + 3 })
	end
	local farTrees: { Vector3 } = {}
	for index = 0, 21 do
		local angle = index / 22 * 2 * math.pi + (index % 3) * 0.09
		local radius = 205 + (index * 71) % 190
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		if z > 80 and math.abs(x) < 170 then
			continue -- ahí flota el lobby
		end
		local r = 24 + (index * 13) % 26
		table.insert(lands, { x = x, z = z, r = r * 1.5 })
		table.insert(mesas, { x = x, z = z, r = r, h = 16 + (index * 29) % 62 })
		if index % 3 == 0 then
			table.insert(
				mesas,
				{ x = x + r * 1.1, z = z - r * 0.7, r = r * 0.42, h = 60 + (index * 17) % 40 }
			)
		end
		table.insert(farTrees, Vector3.new(x - r * 1.15, 0, z + r * 0.4))
		table.insert(farTrees, Vector3.new(x + r * 0.2, 0, z + r * 1.2))
	end

	local function smooth(t: number): number
		local k = math.clamp(t, 0, 1)
		return k * k * (3 - 2 * k)
	end
	local function toSegment(x: number, z: number, a: Island, b: Island): number
		local dx, dz = b.x - a.x, b.z - a.z
		local t = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / (dx * dx + dz * dz), 0, 1)
		return math.sqrt((x - a.x - dx * t) ^ 2 + (z - a.z - dz * t) ^ 2)
	end
	local function pathDistance(x: number, z: number): number
		local best = math.huge
		for _, pair in BRIDGES do
			best = math.min(best, toSegment(x, z, islands[pair[1]], islands[pair[2]]))
		end
		return best
	end

	-- Miradores: meseta plana con rampa. `side` dice hacia qué lado baja la rampa.
	local LOOKOUTS = { { x = 95, z = -75, side = 1 }, { x = -95, z = 75, side = -1 } }
	local LOOKOUT_Y = 10

	local function groundAt(x: number, z: number): number
		local wobble = math.noise(x / 19, z / 19, 1.7) * 6 + math.noise(x / 7.3, z / 7.3, 4.2) * 1.8
		local land = -math.huge
		for _, island in lands do
			local dx, dz = x - island.x, z - island.z
			local reach = island.r + 12
			if math.abs(dx) < reach and math.abs(dz) < reach then
				land = math.max(land, island.r + wobble - math.sqrt(dx * dx + dz * dz))
			end
		end
		if math.abs(x) < 130 and math.abs(z) < 110 then
			land = math.max(land, 8.5 + wobble * 0.35 - pathDistance(x, z))
		end
		local height = SEABED
		if land >= 0 then
			height = 1
		elseif land > -30 then
			-- Unas orillas caen como acantilado y otras bajan como playa.
			local beach = smooth(math.noise(x / 37, z / 37, 8.1) * 3 + 0.2)
			height = math.max(SEABED, 1 + land * (4 - 3.3 * beach))
		end
		for _, mesa in mesas do
			local dx, dz = x - mesa.x, z - mesa.z
			local reach = mesa.r * 1.4
			if math.abs(dx) < reach and math.abs(dz) < reach then
				local rough = math.noise(x / 9, z / 9, mesa.h) * mesa.r * 0.42
				local inside = mesa.r + rough - math.sqrt(dx * dx + dz * dz)
				if inside > 0 then
					-- Sube en dos escalones, como las rocas del desierto.
					local rise = smooth(inside / (mesa.r * 0.22)) * 0.62
						+ smooth((inside - mesa.r * 0.34) / (mesa.r * 0.2)) * 0.38
					height = math.max(height, SEABED + (mesa.h - SEABED) * rise)
				end
			end
		end
		for _, spot in LOOKOUTS do
			local dx, dz = x - spot.x, (z - spot.z) * spot.side
			local inside = 12 - math.sqrt(dx * dx + dz * dz)
			if inside > 0 then
				height = math.max(height, 1 + (LOOKOUT_Y - 1) * math.min(inside / 1.5, 1))
			end
			if math.abs(dx) < 6 and dz > 0 and dz < 34 then
				height = math.max(height, 1 + (LOOKOUT_Y - 1) * math.clamp((32 - dz) / 22, 0, 1))
			end
		end
		return height
	end

	-- Claros sin pasto: el pasto taparía los géiseres y los power-ups.
	local clearings: { Island } = {}
	local function slotAt(x: number, y: number, z: number, height: number, steep: number): number
		if height - y > 3.2 or steep > 3.5 then
			-- Capas de roca que ondulan.
			local band = math.noise(y / 7 + math.noise(x / 40, z / 40) * 1.5, x / 60, z / 60)
			if band > 0.16 then
				return CLARA_ROCA
			end
			return if band > -0.12 then ROSA_ROCA else CAFE_ROCA
		end
		if height < 0.4 then
			return ARENA
		end
		for _, spot in clearings do
			if (x - spot.x) ^ 2 + (z - spot.z) ^ 2 < spot.r * spot.r then
				return ARENA
			end
		end
		local patch = math.noise(x / 16, z / 16, 21.3)
		if height < 2 and math.abs(x) < 140 and math.abs(z) < 120 then
			if pathDistance(x, z) < 3.4 + patch * 3 then
				return ARENA
			end
		end
		if patch > 0.42 then
			return ARENA
		end
		return if math.noise(x / 11, z / 11, 5.5) > 0.12 then PASTO_HONDO else PASTO
	end

	-- El mar sigue más allá del terreno. También pasa por debajo del agua: de lejos, Roblox deja
	-- de dibujar el agua del terreno y se verían huecos.
	for _, sideX in { -1, 1 } do
		for _, sideZ in { -1, 1 } do
			box("Mar", 0, sideX * 2000, -8, -6.8, 0, sideZ * 2000, look(38, 134, 84), "Deco")
		end
	end

	local function mesh(
		name: string,
		id: string,
		size: Vector3,
		x: number,
		y: number,
		z: number
	): Piece
		local piece = add(name, size, Vector3.new(x, y, z), look(255, 255, 255), "Deco")
		piece.shape = "Mesh"
		piece.mesh = id
		return piece
	end

	-- Árbol: tronco altísimo y delgado con una sola bola.
	local function tree(x: number, z: number, height: number, crown: number)
		local y = groundAt(x, z)
		pole("Tronco", 0.8 + height / 34, x, y - 3, y + height, z, TRONCO)
		local top = mesh("Copa", COPA, COPA_SIZE * crown, x, y + height + crown * 0.3, z)
		top.yaw = (x * 37 + z * 11) % 360
	end
	local function bush(x: number, z: number, size: number)
		local piece = mesh("Arbusto", COPA, COPA_SIZE * size, x, groundAt(x, z) + size * 0.15, z)
		piece.yaw = (x * 53 + z * 17) % 360
	end
	-- Casa redonda. El choque lo hace una bola invisible; el modelo es solo para verse.
	local function house(x: number, z: number, diameter: number, lookX: number, lookZ: number)
		local length = math.sqrt(lookX * lookX + lookZ * lookZ)
		local ux, uz = lookX / length, lookZ / length
		ball("CasaChoque", diameter, x, 1 + diameter * 0.18, z, INVISIBLE, "Solid")
		local shell = mesh(
			"Casa",
			CASA,
			CASA_SIZE * diameter,
			x + ux * diameter * 0.0375,
			0.7 + CASA_SIZE.Y * diameter / 2,
			z + uz * diameter * 0.0375
		)
		shell.yaw = math.deg(math.atan2(-ux, -uz)) -- la puerta del modelo mira a -Z
	end
	local function rock(x: number, z: number, diameter: number)
		ball("Piedra", diameter, x, groundAt(x, z) + diameter * 0.12, z, PIEDRA, "Solid")
	end

	-- Géiser: te lanza de una isla al centro de la otra.
	local FLIGHT = 1.15
	local function geyser(from: string, to: string)
		local a, b = islands[from], islands[to]
		local dx, dz = b.x - a.x, b.z - a.z
		local distance = math.sqrt(dx * dx + dz * dz)
		local ux, uz = dx / distance, dz / distance
		local x, z = a.x + ux * (a.r - 7), a.z + uz * (a.r - 7)
		local landing = distance - b.r + 13 -- 13 studs adentro de la orilla, lejos de su géiser
		-- El de regreso está en la misma línea: se cae a un lado para no salir disparado otra vez.
		local side = 8
		table.insert(clearings, { x = x, z = z, r = 9 })
		pole("GeiserAro", 11, x, 0, 1.7, z, PIEDRA, "Deco")
		local pad = pole("Geiser", 8, x, 0, 1.9, z, ESPUMA, "Deco")
		pad.spray = true
		pad.tag = "Launcher"
		pad.attributes = {
			Target = Vector3.new(
				CENTER_X + a.x + ux * landing + uz * side,
				4.3,
				a.z + uz * landing - ux * side
			),
			Flight = FLIGHT,
		}
	end
	for _, pair in
		{
			{ "C", "NE" },
			{ "NE", "C" },
			{ "C", "SO" },
			{ "SO", "C" },
			{ "C", "O" },
			{ "O", "C" },
			{ "C", "E" },
			{ "E", "C" },
		}
	do
		geyser(pair[1], pair[2])
	end

	-- Aldea del centro: casas alrededor de un árbol gigante.
	tree(0, 0, 44, 17)
	house(9.5, -22, 15, -0.4, 1)
	house(-9.5, 22, 15, 0.4, -1)
	house(-12, -27, 10, 0.3, 1)
	house(12, 27, 10, -0.3, -1)
	-- Noroeste y sureste: casa grande con una chica al lado.
	house(-98, -80, 17, 1, 1)
	house(98, 80, 17, -1, -1)
	house(-104, -58, 9, 1, 0.2)
	house(104, 58, 9, -1, -0.2)

	for _, spot in
		{
			{ -78, -90, 36, 10 },
			{ -66, -80, 27, 8 },
			{ 78, 90, 36, 10 },
			{ 66, 80, 27, 8 },
			{ -9, -99, 38, 11 },
			{ 9, 99, 38, 11 },
			{ -117, 7, 31, 9 },
			{ 117, -7, 31, 9 },
			{ 100, -80, 26, 9 },
			{ -100, 80, 26, 9 },
			{ 64, -84, 33, 9 },
			{ -64, 84, 33, 9 },
			{ 30, 14, 29, 8 },
			{ -30, -14, 29, 8 },
			{ 108, -46, 24, 7 },
			{ -108, 46, 24, 7 },
		}
	do
		tree(spot[1], spot[2], spot[3], spot[4])
	end
	for index, spot in farTrees do
		tree(spot.X, spot.Z, 24 + (index * 7) % 20, 9 + index % 4)
	end
	-- Un arbolito encima de cada torre.
	for index, mesa in mesas do
		if mesa.r > 12 then
			tree(mesa.x + 2, mesa.z - 2, 12 + index % 7, 6 + index % 3)
			bush(mesa.x - mesa.r * 0.3, mesa.z + 2, 5)
		end
	end
	for _, spot in
		{
			{ 10, -99, 7 },
			{ -10, 99, 7 },
			{ -114, -9, 6 },
			{ 114, 9, 6 },
			{ -60, -52, 5 },
			{ 60, 52, 5 },
			{ 62, -52, 5 },
			{ -62, 52, 5 },
		}
	do
		rock(spot[1], spot[2], spot[3])
	end
	for _, spot in
		{
			{ -28, -20, 4 },
			{ 28, 20, 4 },
			{ -33, 6, 3 },
			{ 33, -4, 3 },
			{ -72, -44, 4 },
			{ 72, 44, 4 },
			{ -108, -72, 3 },
			{ 108, 72, 3 },
			{ 70, -92, 4 },
			{ -70, 92, 4 },
			{ 14, -80, 3 },
			{ -14, 80, 3 },
			{ -98, 13, 3 },
			{ 98, -13, 3 },
			{ 58, -62, 3 },
			{ -58, 62, 3 },
		}
	do
		bush(spot[1], spot[2], spot[3])
	end

	for _, spot in
		{
			{ 0, -31 },
			{ 0, 31 },
			{ -16, -14 },
			{ 16, 14 }, -- centro
			{ -84, -56 },
			{ -64, -60 },
			{ 84, 56 },
			{ 64, 60 }, -- noroeste y sureste
			{ 78, -44 },
			{ 66, -72 },
			{ -78, 44 },
			{ -66, 72 }, -- noreste y suroeste
			{ 0, -88 },
			{ 0, 88 },
			{ -104, 0 },
			{ 104, 0 }, -- islas chicas
		}
	do
		spawnAt(spot[1], 1, spot[2])
	end
	for _, spot in { { 13, 3 }, { -13, -3 }, { -84, -72 }, { 84, 72 }, { 4, -80 }, { -4, 80 } } do
		table.insert(clearings, { x = spot[1], z = spot[2], r = 5 })
		buffAt(spot[1], 1, spot[2])
	end
	for _, spot in LOOKOUTS do
		table.insert(clearings, { x = spot.x, z = spot.z, r = 5 })
		buffAt(spot.x, LOOKOUT_Y, spot.z)
	end
	finish("Esmeralda", "esmeralda-3", -3.2, Vector3.new(16, 6, 14), {
		half = 480,
		bottom = -24,
		top = 104,
		water = WATER,
		height = groundAt,
		slotAt = slotAt,
	})
end

----------------------------------------------------------------------------------------------
-- 5. Revisiones y construcción
----------------------------------------------------------------------------------------------

local function rotationOf(piece: Piece): CFrame
	return CFrame.Angles(0, math.rad(piece.yaw), 0) * CFrame.Angles(math.rad(piece.pitch), 0, 0)
end

-- Una aparición no puede quedar dentro de una pieza sólida ni en el aire.
local function checkSpots(plan: Plan)
	assert(#plan.pieces <= MAX_PIECES, `{plan.id}: demasiadas piezas ({#plan.pieces})`)
	for _, spot in plan.pieces do
		if spot.kind ~= "Spawn" and spot.kind ~= "Buff" then
			continue
		end
		local floorY = spot.position.Y - spot.size.Y / 2 - (if spot.kind == "Buff" then 1 else 0)
		local ground = plan.ground
		local hasFloor = ground ~= nil
			and math.abs(ground.height(spot.position.X - CENTER_X, spot.position.Z) - floorY)
				< 0.3
		for _, piece in plan.pieces do
			if piece.kind ~= "Solid" then
				continue
			end
			local p = (CFrame.new(piece.position) * rotationOf(piece)):PointToObjectSpace(
				spot.position
			)
			local top = piece.position.Y + piece.size.Y / 2
			local bottom = piece.position.Y - piece.size.Y / 2
			local round = piece.shape == "Pole" or piece.shape == "Ball"
			local function over(margin: number): boolean
				if round then
					return Vector3.new(p.X, 0, p.Z).Magnitude <= piece.size.X / 2 + margin
				end
				return math.abs(p.X) <= piece.size.X / 2 + margin
					and math.abs(p.Z) <= piece.size.Z / 2 + margin
			end
			if math.abs(top - floorY) < 0.3 and over(0) then
				hasFloor = true
			elseif top > floorY + 0.3 and bottom < floorY + 6 and over(2) then
				error(`{plan.id}: {spot.kind} en {spot.position} choca con {piece.name}`)
			end
		end
		assert(hasFloor, `{plan.id}: {spot.kind} en {spot.position} no tiene piso`)
	end
end

local function build(piece: Piece): BasePart
	local part: BasePart
	if piece.shape == "Mesh" then
		part = AssetService:CreateMeshPartAsync(Content.fromUri(piece.mesh or ""), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
		})
	end
	local size = piece.size
	local rotation = rotationOf(piece)
	if piece.shape == "Wedge" then
		part = Instance.new("WedgePart")
	elseif piece.shape ~= "Mesh" then
		local basic = Instance.new("Part")
		if piece.shape == "Pole" then
			basic.Shape = Enum.PartType.Cylinder
			-- El eje largo del cilindro es X: se gira para ponerlo de pie.
			size = Vector3.new(size.Y, size.X, size.Z)
			rotation *= CFrame.Angles(0, 0, math.rad(90))
		elseif piece.shape == "Tube" then
			basic.Shape = Enum.PartType.Cylinder
		elseif piece.shape == "Ball" then
			basic.Shape = Enum.PartType.Ball
		end
		basic.TopSurface = Enum.SurfaceType.Smooth
		basic.BottomSurface = Enum.SurfaceType.Smooth
		part = basic
	end
	part.Name = piece.name
	part.Anchored = true
	part.Size = size
	part.CFrame = CFrame.new(piece.position) * rotation
	part.Color = piece.look.color
	part.Material = piece.look.material
	part.Transparency = piece.look.transparency
	part.CanTouch = false -- nada del mapa usa eventos de contacto
	if piece.kind ~= "Solid" then
		part.CanCollide = piece.kind == "Barrier"
		part.CanQuery = false
		part.CastShadow = false
	end
	if piece.look.material == NEON then
		part.CastShadow = false
	end
	if piece.kind == "Buff" then
		CollectionService:AddTag(part, "BuffSpawn")
	end
	if piece.tag then
		CollectionService:AddTag(part, piece.tag)
	end
	for name, value in piece.attributes or {} do
		part:SetAttribute(name, value)
	end
	if piece.spray then
		local spray = Instance.new("ParticleEmitter")
		spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
		spray.Color = ColorSequence.new(piece.look.color)
		spray.Transparency = NumberSequence.new(0.15, 1)
		spray.Size = NumberSequence.new(2, 6)
		spray.Lifetime = NumberRange.new(0.7, 1)
		spray.Speed = NumberRange.new(16, 20)
		spray.SpreadAngle = Vector2.new(7, 7)
		spray.Rate = 20
		spray.LightEmission = 0.3
		-- El cilindro está acostado y girado: su cara de arriba es Right.
		spray.EmissionDirection = Enum.NormalId.Right
		spray.Parent = part
	end
	if piece.picture then
		local texture = Instance.new("Texture")
		texture.Texture = piece.picture.id
		texture.Face = Enum.NormalId.Top
		texture.StudsPerTileU = piece.picture.studs
		texture.StudsPerTileV = piece.picture.studs
		texture.Color3 = piece.picture.color
		texture.Parent = part
	end
	if piece.image then
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = piece.image.size / 2
		gui.LightInfluence = 0
		gui.Brightness = 1.4
		local picture = Instance.new("ImageLabel")
		picture.Size = UDim2.fromScale(1, 1)
		picture.BorderSizePixel = 0
		picture.BackgroundTransparency = 1
		picture.Image = piece.image.id
		picture.ImageRectOffset = piece.image.offset
		picture.ImageRectSize = piece.image.size
		picture.Parent = gui
		gui.Parent = part
	end
	if piece.light then
		local light = Instance.new("PointLight")
		light.Range = piece.light
		light.Brightness = 1.2
		light.Color = piece.look.color
		light.Shadows = false
		light.Parent = part
	end
	if piece.text then
		local gui = Instance.new("SurfaceGui")
		gui.Face = piece.face or Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 20
		gui.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.TextColor3 = Color3.fromRGB(255, 240, 160)
		label.Text = piece.text
		label.Parent = gui
		gui.Parent = part
	end
	return part
end

for _, plan in plans do
	checkSpots(plan)
end

-- Terreno: se escribe en Workspace.Terrain y se guarda una copia en ServerStorage.MapasTerreno
-- (MapService la pega al poner el mapa). Solo los mapas usan terreno en este lugar.
local CELL = 4
-- Roblox dibuja el suelo 2 studs más arriba de lo que dice la ocupación (medido con rayos).
local LIFT = 2
local CHUNK = 32 -- celdas por lado de cada bloque que se escribe de una vez

local function writeGround(ground: Ground)
	local terrain = Workspace.Terrain
	-- Alturas cada 2 studs (4 muestras por celda: así las orillas salen suaves).
	local samples = ground.half -- muestras por lado = 2 * half / 2
	local grid: { { number } } = table.create(samples + 1)
	for i = 0, samples do
		local row: { number } = table.create(samples + 1)
		local x = -ground.half + i * 2
		for k = 0, samples do
			row[k + 1] = ground.height(x, -ground.half + k * 2) - LIFT
		end
		grid[i + 1] = row
		if i % 24 == 0 then
			task.wait()
		end
	end
	local cells = ground.half * 2 // CELL
	local layers = (ground.top - ground.bottom) // CELL
	for cx = 0, cells - 1, CHUNK do
		for cz = 0, cells - 1, CHUNK do
			local nx, nz = math.min(CHUNK, cells - cx), math.min(CHUNK, cells - cz)
			local slots, solids, liquids = {}, {}, {}
			for i = 1, nx do
				slots[i], solids[i], liquids[i] = {}, {}, {}
				for j = 1, layers do
					slots[i][j] = table.create(nz, 0)
					solids[i][j] = table.create(nz, 0)
					liquids[i][j] = table.create(nz, 0)
				end
				for k = 1, nz do
					local gx, gz = (cx + i - 1) * 2 + 1, (cz + k - 1) * 2 + 1
					local h1, h2 = grid[gx][gz], grid[gx + 1][gz]
					local h3, h4 = grid[gx][gz + 1], grid[gx + 1][gz + 1]
					local high, low = math.max(h1, h2, h3, h4), math.min(h1, h2, h3, h4)
					local x = -ground.half + (cx + i - 0.5) * CELL
					local z = -ground.half + (cz + k - 0.5) * CELL
					for j = 1, layers do
						local y = ground.bottom + (j - 1) * CELL
						local solid = 0
						for _, h in { h1, h2, h3, h4 } do
							solid += math.clamp((h - y) / CELL, 0, 1) / 4
						end
						if solid > 0.004 then
							solids[i][j][k] = solid
							slots[i][j][k] =
								ground.slotAt(x, y + CELL / 2, z, high + LIFT, high - low)
						end
						if solid < 1 then
							liquids[i][j][k] = math.clamp((ground.water - y) / CELL, 0, 1)
						end
					end
				end
			end
			local corner = Vector3.new(
				CENTER_X - ground.half + cx * CELL,
				ground.bottom,
				-ground.half + cz * CELL
			)
			terrain:WriteVoxelChannels(
				Region3.new(corner, corner + Vector3.new(nx, layers, nz) * CELL),
				CELL,
				{ SolidMaterialIndex = slots, SolidOccupancy = solids, LiquidOccupancy = liquids }
			)
			task.wait()
		end
	end
end

local function storeGround(id: string, ground: Ground)
	local folder = ServerStorage:FindFirstChild("MapasTerreno")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "MapasTerreno"
		folder.Parent = ServerStorage
	end
	local old = (folder :: Instance):FindFirstChild(id)
	if old then
		old:Destroy()
	end
	local x, z = (CENTER_X - ground.half) // CELL, -ground.half // CELL
	local y, side = ground.bottom // CELL, ground.half * 2 // CELL
	local region = Workspace.Terrain:CopyRegion(
		Region3int16.new(
			Vector3int16.new(x, y, z),
			Vector3int16.new(x + side, ground.top // CELL, z + side)
		)
	)
	region.Name = id
	region:SetAttribute("Corner", Vector3.new(x, y, z)) -- en celdas
	region.Parent = folder
end

local storage = ServerStorage:FindFirstChild("Mapas")
if not storage then
	storage = Instance.new("Folder")
	storage.Name = "Mapas"
	storage.Parent = ServerStorage
end

local summary: { string } = {}
for _, plan in plans do
	local model = Instance.new("Model")
	model.Name = plan.id
	local folders: { [string]: Folder } = {}
	for kind, name in { Spawn = "Spawns", Zone = "Zonas", Buff = "BuffSpawns" } do
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = model
		folders[kind] = folder
	end
	for _, piece in plan.pieces do
		build(piece).Parent = folders[piece.kind] or model
	end
	model:SetAttribute("MapId", plan.id)
	model:SetAttribute("Version", plan.version)
	model:SetAttribute("FallY", plan.fallY)
	model:SetAttribute("FallReturn", plan.fallReturn)

	local ground = plan.ground
	if ground then
		Workspace.Terrain:Clear()
		writeGround(ground)
		storeGround(plan.id, ground)
		local current = Workspace:FindFirstChild("Mapa")
		if not current or current:GetAttribute("MapId") ~= plan.id then
			Workspace.Terrain:Clear()
		end
	end

	-- Si ese mapa está puesto en Workspace se cambia ahí mismo; si no, va a la reserva.
	local placed = Workspace:FindFirstChild("Mapa")
	local parent: Instance = storage :: Folder
	local old = parent:FindFirstChild(plan.id)
	if placed and placed:GetAttribute("MapId") == plan.id then
		old = placed
		parent = Workspace
		model.Name = "Mapa"
	end
	if old then
		old:Destroy()
	end
	model.Parent = parent
	table.insert(summary, `{plan.id} ({plan.version}): {#plan.pieces} piezas`)
end

local text = "Mapas construidos: " .. table.concat(summary, ", ")
print(text)
return text
