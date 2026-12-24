--!strict
--[[
	Modelos 3D de Dentro del arcade: maquinita, monstruo de pixeles, loseta, botón, palanca,
	barra a rayas e íconos. Se dibujan con cuentas (EditableMesh), sin usar modelos de nadie.
	El frente de cada modelo mira a -Z.

	Devuelve una función por modelo que crea su malla. Subirlas da un MeshId por modelo; esos
	números están en construir-mapas-extra.luau. Solo hay que repetirlo si cambia la forma.
	Lo que va en blanco o gris toma el color que le ponga el mapa.
]]

local AssetService = game:GetService("AssetService")

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local WHITE, BLACK = rgb(255, 255, 255), rgb(18, 14, 34)

type Point = { y: number, z: number }

local function newMesh()
	local mesh = AssetService:CreateEditableMesh()
	local colors: { [string]: number } = {}
	local function colorId(color: Color3): number
		local key = color:ToHex()
		if not colors[key] then
			colors[key] = mesh:AddColor(color, 1)
		end
		return colors[key]
	end
	local function tri(ids: { number }, p: { Vector3 }, out: Vector3, color: Color3)
		local normal = (p[2] - p[1]):Cross(p[3] - p[1])
		if normal.Magnitude < 1e-9 then
			return
		end
		local a, b, c = ids[1], ids[2], ids[3]
		if normal:Dot(out) < 0 then
			b, c = c, b
		end
		local face = mesh:AddTriangle(a, b, c)
		local tint = colorId(color)
		mesh:SetFaceColors(face, { tint, tint, tint })
	end
	-- Cuadro plano con sus propios vértices (así las orillas se ven marcadas).
	local function quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, color: Color3)
		local ids = { mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c), mesh:AddVertex(d) }
		tri({ ids[1], ids[2], ids[3] }, { a, b, c }, out, color)
		tri({ ids[1], ids[3], ids[4] }, { a, c, d }, out, color)
	end
	-- Caja orientada: centro y sus tres medios lados.
	local function brick(center: Vector3, x: Vector3, y: Vector3, z: Vector3, color: Color3)
		for _, axes in { { x, y, z }, { y, z, x }, { z, x, y } } do
			for _, side in { -1, 1 } do
				local n, u, v = axes[1] * side, axes[2], axes[3]
				local c = center + n
				quad(c - u - v, c + u - v, c + u + v, c - u + v, n, color)
			end
		end
	end
	local function box(
		x1: number,
		x2: number,
		y1: number,
		y2: number,
		z1: number,
		z2: number,
		color: Color3
	)
		brick(
			Vector3.new(x1 + x2, y1 + y2, z1 + z2) / 2,
			Vector3.new((x2 - x1) / 2, 0, 0),
			Vector3.new(0, (y2 - y1) / 2, 0),
			Vector3.new(0, 0, (z2 - z1) / 2),
			color
		)
	end
	-- Pieza torneada alrededor de un eje. `profile` va de abajo hacia arriba: radio, altura y
	-- color del tramo que empieza ahí.
	local function lathe(
		sides: number,
		profile: { { any } },
		place: ((x: number, y: number, z: number) -> Vector3)?
	)
		local at = place
			or function(x: number, y: number, z: number): Vector3
				return Vector3.new(x, y, z)
			end
		for index = 1, #profile - 1 do
			local r1, y1 = profile[index][1], profile[index][2]
			local r2, y2 = profile[index + 1][1], profile[index + 1][2]
			local low: { number }, high: { number } = {}, {}
			local lowP: { Vector3 }, highP: { Vector3 } = {}, {}
			for k = 0, sides - 1 do
				local a = k / sides * 2 * math.pi
				lowP[k] = at(math.cos(a) * r1, y1, math.sin(a) * r1)
				highP[k] = at(math.cos(a) * r2, y2, math.sin(a) * r2)
				low[k], high[k] = mesh:AddVertex(lowP[k]), mesh:AddVertex(highP[k])
			end
			local origin = at(0, 0, 0)
			for k = 0, sides - 1 do
				local n = (k + 1) % sides
				local a = (k + 0.5) / sides * 2 * math.pi
				local out = at(math.cos(a) * (y2 - y1), r1 - r2, math.sin(a) * (y2 - y1)) - origin
				local color = profile[index][3]
				tri({ low[k], low[n], high[n] }, { lowP[k], lowP[n], highP[n] }, out, color)
				tri({ low[k], high[n], high[k] }, { lowP[k], highP[n], highP[k] }, out, color)
			end
		end
	end
	return mesh, quad, brick, box, lathe
end

-- Perfil de la maquinita visto de lado, de abajo hacia arriba. Mide 1 de alto; atrás es z = 0.3.
local BACK = 0.3
local SIDE: { Point } = {
	{ y = 0, z = -0.24 },
	{ y = 0.36, z = -0.26 },
	{ y = 0.42, z = -0.41 },
	{ y = 0.475, z = -0.41 },
	{ y = 0.54, z = -0.23 },
	{ y = 0.8, z = -0.11 },
	{ y = 0.835, z = -0.28 },
	{ y = 0.985, z = -0.255 },
	{ y = 1, z = -0.2 },
}
local BODY: { Point } = {
	{ y = 0.01, z = -0.2 },
	{ y = 0.04, z = -0.2 },
	{ y = 0.0401, z = -0.225 },
	{ y = 0.38, z = -0.235 },
	{ y = 0.435, z = -0.375 },
	{ y = 0.455, z = -0.375 },
	{ y = 0.5, z = -0.165 },
	{ y = 0.8, z = -0.036 },
	{ y = 0.8001, z = -0.235 },
	{ y = 0.975, z = -0.215 },
	{ y = 0.985, z = -0.15 },
}

local function maquina()
	local mesh, quad, _, box, lathe = newMesh()
	local PANEL, INNER, DOOR = rgb(74, 58, 140), rgb(34, 26, 66), rgb(52, 42, 96)
	local METAL = rgb(150, 150, 178)
	local function slab(x1: number, x2: number, outline: { Point }, cap: Color3, face: Color3)
		for index = 1, #outline - 1 do
			local a, b = outline[index], outline[index + 1]
			for _, side in { { x1, -1 }, { x2, 1 } } do
				local x = side[1]
				quad(
					Vector3.new(x, a.y, a.z),
					Vector3.new(x, b.y, b.z),
					Vector3.new(x, b.y, BACK),
					Vector3.new(x, a.y, BACK),
					Vector3.new(side[2], 0, 0),
					cap
				)
			end
			quad(
				Vector3.new(x1, a.y, a.z),
				Vector3.new(x2, a.y, a.z),
				Vector3.new(x2, b.y, b.z),
				Vector3.new(x1, b.y, b.z),
				Vector3.new(0, b.z - a.z, a.y - b.y),
				face
			)
		end
		local top = outline[#outline]
		quad(
			Vector3.new(x1, top.y, top.z),
			Vector3.new(x2, top.y, top.z),
			Vector3.new(x2, top.y, BACK),
			Vector3.new(x1, top.y, BACK),
			Vector3.yAxis,
			cap
		)
		quad(
			Vector3.new(x1, 0, BACK),
			Vector3.new(x2, 0, BACK),
			Vector3.new(x2, top.y, BACK),
			Vector3.new(x1, top.y, BACK),
			Vector3.zAxis,
			INNER
		)
	end
	slab(-0.25, -0.215, SIDE, PANEL, BLACK)
	slab(0.215, 0.25, SIDE, PANEL, BLACK)
	slab(-0.215, 0.215, BODY, INNER, INNER)

	-- Puerta de las monedas con sus dos ranuras.
	box(-0.12, 0.12, 0.09, 0.32, -0.245, -0.22, DOOR)
	for _, x in { -0.055, 0.055 } do
		box(x - 0.034, x + 0.034, 0.2, 0.28, -0.253, -0.24, BLACK)
		box(x - 0.018, x + 0.018, 0.21, 0.27, -0.26, -0.25, rgb(255, 80, 70))
		box(x - 0.03, x + 0.03, 0.12, 0.165, -0.253, -0.24, METAL)
	end
	-- Controles, acostados sobre el tablero inclinado.
	local tilt = math.atan2(0.045, 0.21)
	local function on(px: number, pz: number)
		local base = CFrame.new(px, 0.455 + (pz + 0.375) * 0.2143, pz) * CFrame.Angles(-tilt, 0, 0)
		return function(x: number, y: number, z: number): Vector3
			return base * Vector3.new(x, y, z)
		end
	end
	lathe(
		14,
		{ { 0.036, 0, METAL }, { 0.03, 0.006, BLACK }, { 0.007, 0.012, METAL }, { 0.007, 0.055 } },
		on(-0.12, -0.28)
	)
	local red, shine = rgb(255, 60, 90), rgb(255, 150, 170)
	lathe(14, {
		{ 0.001, 0.05, red },
		{ 0.02, 0.056, red },
		{ 0.028, 0.074, red },
		{ 0.021, 0.092, shine },
		{ 0.001, 0.101 },
	}, on(-0.12, -0.28))
	local paints = { rgb(60, 225, 255), rgb(255, 214, 70), rgb(100, 235, 110) }
	for index, x in { 0.02, 0.085, 0.15 } do
		for row, z in { -0.32, -0.255 } do
			local paint = paints[(index + row) % 3 + 1]
			lathe(12, {
				{ 0.025, 0, BLACK },
				{ 0.025, 0.007, BLACK },
				{ 0.019, 0.007, paint },
				{ 0.017, 0.017, paint },
				{ 0.001, 0.02 },
			}, on(x, z))
		end
	end
	return mesh
end

-- Tubos de luz de la maquinita: el contorno de los dos lados y unas rayas de adorno.
local function maquinaNeon()
	local mesh, _, brick = newMesh()
	local function tube(x: number, a: Point, b: Point, width: number, thick: number)
		local from, to = Vector3.new(x, a.y, a.z), Vector3.new(x, b.y, b.z)
		local along = to - from
		local side = Vector3.new(1, 0, 0):Cross(along.Unit)
		brick(
			(from + to) / 2,
			Vector3.new(thick, 0, 0),
			along / 2 + along.Unit * width * 0.6,
			side * width,
			WHITE
		)
	end
	for _, side in { -1, 1 } do
		local x = side * 0.2325
		for index = 1, #SIDE - 1 do
			tube(x, SIDE[index], SIDE[index + 1], 0.007, 0.0195)
		end
		tube(x, SIDE[#SIDE], { y = 1, z = BACK }, 0.007, 0.0195)
		for index = 0, 2 do -- rayas en el costado
			tube(
				side * 0.25,
				{ y = 0.08 + index * 0.075, z = -0.2 },
				{ y = 0.62 + index * 0.075, z = 0.27 },
				0.011,
				0.004
			)
		end
	end
	-- Marco de la pantalla y del letrero.
	for _, line in { { 0.507, -0.175 }, { 0.795, -0.052 }, { 0.829, -0.24 }, { 0.979, -0.222 } } do
		brick(
			Vector3.new(0, line[1], line[2]),
			Vector3.new(0.213, 0, 0),
			Vector3.new(0, 0.004, 0),
			Vector3.new(0, 0, 0.006),
			WHITE
		)
	end
	return mesh
end

-- Dibujo de cuadritos con volumen. Cada letra es un color; el punto es vacío.
local function voxels(
	rows: { string },
	paints: { [string]: Color3 },
	depth: number,
	raised: string?
)
	local mesh, quad, _, box = newMesh()
	local wide, tall = #rows[1], #rows
	local function cell(c: number, r: number): string
		if r < 1 or r > tall or c < 1 or c > wide then
			return "."
		end
		return string.sub(rows[r], c, c)
	end
	local half = depth / 2
	for r = 1, tall do
		for c = 1, wide do
			local letter = cell(c, r)
			if letter == "." then
				continue
			end
			local paint = paints[letter]
			local x1, x2 = c - 1 - wide / 2, c - wide / 2
			local y1, y2 = tall - r, tall - r + 1
			if raised and string.find(raised, letter, 1, true) then
				box(x1, x2, y1, y2, -half - 0.3, half + 0.3, paint)
				continue
			end
			local function p(x: number, y: number, z: number): Vector3
				return Vector3.new(x, y, z)
			end
			for _, s in { -1, 1 } do
				local z = s * half
				quad(p(x1, y1, z), p(x2, y1, z), p(x2, y2, z), p(x1, y2, z), p(0, 0, s), paint)
			end
			local dark = paint:Lerp(BLACK, 0.35)
			if cell(c - 1, r) == "." then
				quad(
					p(x1, y1, -half),
					p(x1, y2, -half),
					p(x1, y2, half),
					p(x1, y1, half),
					p(-1, 0, 0),
					dark
				)
			end
			if cell(c + 1, r) == "." then
				quad(
					p(x2, y1, -half),
					p(x2, y2, -half),
					p(x2, y2, half),
					p(x2, y1, half),
					p(1, 0, 0),
					dark
				)
			end
			if cell(c, r - 1) == "." then
				quad(
					p(x1, y2, -half),
					p(x2, y2, -half),
					p(x2, y2, half),
					p(x1, y2, half),
					p(0, 1, 0),
					paint:Lerp(WHITE, 0.3)
				)
			end
			if cell(c, r + 1) == "." then
				quad(
					p(x1, y1, -half),
					p(x2, y1, -half),
					p(x2, y1, half),
					p(x1, y1, half),
					p(0, -1, 0),
					dark
				)
			end
		end
	end
	return mesh
end

local MONSTRUO = {
	"..o..........o..",
	"..aa........aa..",
	"..aaaaaaaaaaaa..",
	".aaaaaaaaaaaaaa.",
	".awwwaaaaaawwwa.",
	".awkwaaaaaawkwa.",
	".awwwaaaaaawwwa.",
	".abbaaaaaaaabba.",
	".aakkkkkkkkkkaa.",
	".aakwkkwwkkwkaa.",
	".aaaaaaaaaaaaaa.",
	"..bbbb....bbbb..",
}

local function monstruo()
	return voxels(MONSTRUO, {
		a = rgb(215, 215, 215),
		b = rgb(150, 150, 150),
		w = rgb(215, 215, 215),
		k = BLACK,
		o = WHITE,
	}, 6)
end

-- Ojos y dientes: van aparte para que sigan blancos aunque el cuerpo cambie de color.
local function monstruoCara()
	local rows: { string } = {}
	for index, row in MONSTRUO do
		rows[index] = (string.gsub(row, "[abko]", "."))
	end
	return voxels(rows, { w = WHITE }, 6, "w")
end

local ORO, ORO2 = rgb(255, 214, 70), rgb(255, 150, 50)

local function corazon()
	return voxels({
		".aa...aa.",
		"awwa.aaaa",
		"awaaaaaaa",
		"aaaaaaaaa",
		".aaaaaab.",
		"..aaaab..",
		"...aab...",
		"....b....",
	}, { a = rgb(255, 60, 120), b = rgb(190, 30, 100), w = WHITE }, 2)
end

local function estrella()
	return voxels({
		"....a....",
		"...aaa...",
		"...aaa...",
		"aaaaaaaaa",
		".aakakaa.",
		"..aaaaa..",
		"..aaaaa..",
		".aaa.aaa.",
		".b.....b.",
	}, { a = ORO, b = ORO2, k = BLACK }, 2)
end

local function moneda()
	return voxels({
		"..bbbbb..",
		".baaaaab.",
		"baaawaaab",
		"baaawaaab",
		"baaawaaab",
		"baaawaaab",
		"baaawaaab",
		".baaaaab.",
		"..bbbbb..",
	}, { a = ORO, b = ORO2, w = WHITE }, 2)
end

-- Loseta de baile: borde claro y centro hundido.
local function loseta()
	local mesh, quad = newMesh()
	local HX, HZ = 4.7, 5.6
	local function ring(
		x1: number,
		z1: number,
		y1: number,
		x2: number,
		z2: number,
		y2: number,
		color: Color3
	)
		for _, s in { -1, 1 } do
			quad(
				Vector3.new(-x1, y1, s * z1),
				Vector3.new(x1, y1, s * z1),
				Vector3.new(x2, y2, s * z2),
				Vector3.new(-x2, y2, s * z2),
				Vector3.new(0, x1 - x2 + 0.01, s * (y2 - y1)),
				color
			)
			quad(
				Vector3.new(s * x1, y1, -z1),
				Vector3.new(s * x1, y1, z1),
				Vector3.new(s * x2, y2, z2),
				Vector3.new(s * x2, y2, -z2),
				Vector3.new(s * (y2 - y1), x1 - x2 + 0.01, 0),
				color
			)
		end
	end
	local MID, LOW = rgb(150, 150, 150), rgb(90, 90, 90)
	ring(HX, HZ, 0, HX, HZ, 0.75, LOW)
	ring(HX, HZ, 0.75, HX - 0.25, HZ - 0.25, 1, WHITE)
	ring(HX - 0.25, HZ - 0.25, 1, HX - 0.8, HZ - 0.8, 1, WHITE)
	ring(HX - 0.8, HZ - 0.8, 1, HX - 1, HZ - 1, 0.9, LOW)
	local x, z = HX - 1, HZ - 1
	quad(
		Vector3.new(-x, 0.9, -z),
		Vector3.new(x, 0.9, -z),
		Vector3.new(x, 0.9, z),
		Vector3.new(-x, 0.9, z),
		Vector3.yAxis,
		MID
	)
	quad(
		Vector3.new(-HX, 0, -HZ),
		Vector3.new(HX, 0, -HZ),
		Vector3.new(HX, 0, HZ),
		Vector3.new(-HX, 0, HZ),
		-Vector3.yAxis,
		LOW
	)
	return mesh
end

-- Botón gigante para saltar encima.
local function boton()
	local mesh, _, _, _, lathe = newMesh()
	local RIM = rgb(60, 60, 60)
	lathe(32, {
		{ 4.6, 0, RIM },
		{ 4.9, 0.5, RIM },
		{ 4.9, 1.9, WHITE },
		{ 4.6, 2.2, RIM },
		{ 4, 2.2, rgb(170, 170, 170) },
		{ 3.9, 2.75, WHITE },
		{ 3.3, 3, rgb(225, 225, 225) },
		{ 0.01, 3.1 },
	})
	return mesh
end

-- Palanca gigante del centro.
local function palanca()
	local mesh, _, _, _, lathe = newMesh()
	local DARK, BASE, STEEL = rgb(30, 24, 54), rgb(86, 66, 160), rgb(200, 204, 226)
	lathe(8, {
		{ 6.6, 0, BASE },
		{ 6.2, 1.2, rgb(110, 88, 196) },
		{ 5.2, 1.6, DARK },
		{ 0.01, 1.62 },
	})
	lathe(24, { -- fuelle de goma
		{ 3.6, 1.6, DARK },
		{ 3.7, 2.1, rgb(54, 44, 90) },
		{ 2.8, 2.5, DARK },
		{ 2.9, 3, rgb(54, 44, 90) },
		{ 2.1, 3.4, DARK },
		{ 2.2, 3.9, rgb(54, 44, 90) },
		{ 1.1, 4.4 },
	})
	lathe(16, { { 1.1, 1.6, STEEL }, { 1.1, 17 } })
	local ball: { { any } } = {}
	for index = 0, 14 do
		local e = (index / 14 - 0.5) * math.pi
		local color = if index > 10
			then rgb(255, 130, 150)
			elseif index > 4 then rgb(250, 50, 80)
			else rgb(180, 24, 66)
		table.insert(ball, { math.max(math.cos(e) * 4.6, 0.01), 20 + math.sin(e) * 4.6, color })
	end
	lathe(28, ball)
	return mesh
end

-- Barra a rayas que gira, acostada a lo largo de X.
local function barra()
	local mesh, _, _, _, lathe = newMesh()
	local PINK = rgb(255, 60, 170)
	local HALF = 11
	local function lying(x: number, y: number, z: number): Vector3
		return Vector3.new(y, -x, z)
	end
	local profile: { { any } } =
		{ { 0.01, -HALF, WHITE }, { 0.55, -HALF + 0.12, WHITE }, { 0.8, -HALF + 0.45, WHITE } }
	for index = 1, 9 do
		table.insert(
			profile,
			{ 0.8, -HALF + 0.45 + index * 2.11, if index % 2 == 1 then PINK else WHITE }
		)
	end
	table.insert(profile, { 0.8, HALF - 0.45, WHITE })
	table.insert(profile, { 0.55, HALF - 0.12, WHITE })
	table.insert(profile, { 0.01, HALF })
	lathe(16, profile, lying)
	return mesh
end

-- Deja el modelo centrado en (0, 0, 0). Sin esto, Roblox lo puede dibujar corrido de su pieza.
local function centered(build: () -> EditableMesh): () -> EditableMesh
	return function()
		local mesh = build()
		local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, vertex in mesh:GetVertices() do
			local position = mesh:GetPosition(vertex)
			low, high = low:Min(position), high:Max(position)
		end
		local middle = (low + high) / 2
		for _, vertex in mesh:GetVertices() do
			mesh:SetPosition(vertex, mesh:GetPosition(vertex) - middle)
		end
		return mesh
	end
end

return {
	Maquina = centered(maquina),
	MaquinaNeon = centered(maquinaNeon),
	Monstruo = centered(monstruo),
	MonstruoCara = centered(monstruoCara),
	Loseta = centered(loseta),
	Boton = centered(boton),
	Palanca = centered(palanca),
	Barra = centered(barra),
	Corazon = centered(corazon),
	Estrella = centered(estrella),
	Moneda = centered(moneda),
}
