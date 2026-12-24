--!strict
--[[
	Modelos 3D del Planeta Esmeralda: la casa redonda con cuernos y la copa de los árboles.
	Se dibujan con cuentas (EditableMesh), sin usar modelos de nadie. Miden 1 stud de ancho: el
	constructor del mapa los agranda.

	Devuelve una función por modelo que crea su malla. Subirlas da un MeshId por modelo; esos
	números están en construir-mapas-extra.luau. Solo hay que repetirlo si cambia la forma.
]]

local AssetService = game:GetService("AssetService")

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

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
	-- Superficie de nu × nv cuadros. `at(u, v)` da el punto y `out(p)` hacia dónde mira.
	local function surface(
		nu: number,
		nv: number,
		at: (number, number) -> Vector3,
		out: (Vector3) -> Vector3,
		color: (Vector3, number, number) -> Color3
	)
		local ids: { { number } } = {}
		local points: { { Vector3 } } = {}
		local tints: { { number } } = {}
		for i = 0, nu do
			ids[i], points[i], tints[i] = {}, {}, {}
			for j = 0, nv do
				local p = at(i / nu, j / nv)
				points[i][j] = p
				ids[i][j] = mesh:AddVertex(p)
				tints[i][j] = colorId(color(p, i / nu, j / nv))
			end
		end
		local function tri(ai: number, aj: number, bi: number, bj: number, ci: number, cj: number)
			local a, b, c = points[ai][aj], points[bi][bj], points[ci][cj]
			local normal = (b - a):Cross(c - a)
			if normal.Magnitude < 1e-7 then
				return
			end
			if normal:Dot(out((a + b + c) / 3)) < 0 then
				bi, bj, ci, cj = ci, cj, bi, bj
			end
			local face = mesh:AddTriangle(ids[ai][aj], ids[bi][bj], ids[ci][cj])
			mesh:SetFaceColors(face, { tints[ai][aj], tints[bi][bj], tints[ci][cj] })
		end
		for i = 0, nu - 1 do
			for j = 0, nv - 1 do
				tri(i, j, i + 1, j, i + 1, j + 1)
				tri(i, j, i + 1, j + 1, i, j + 1)
			end
		end
	end
	return mesh, surface
end

local function flat(color: Color3)
	return function(_p: Vector3, _u: number, _v: number): Color3
		return color
	end
end

-- Casa: cuerpo redondo cortado en el piso (y = 0), 3 cuernos, ventanas y puerta hacia -Z.
local function casa()
	local mesh, surface = newMesh()
	local WHITE, SHADE = rgb(240, 242, 238), rgb(196, 204, 214)
	local RIM, GLASS, SHINE = rgb(168, 178, 196), rgb(34, 62, 176), rgb(96, 140, 236)
	local DARK = rgb(34, 38, 60)
	local center = Vector3.new(0, 0.18, 0)
	local R = 0.5
	local function direction(az: number, el: number): Vector3
		local a, e = math.rad(az), math.rad(el)
		return Vector3.new(math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e))
	end
	local function fromCenter(p: Vector3): Vector3
		return p - center
	end

	local low = math.deg(math.asin(-0.18 / R))
	surface(
		36,
		16,
		function(u, v)
			return center + direction(u * 360, low + (90 - low) * v) * R
		end,
		fromCenter,
		function(p, _u, _v)
			return if p.Y < 0.05 then SHADE else WHITE
		end
	)

	-- Cuernos: conos que se curvan hacia arriba.
	local function horn(az: number, el: number, length: number, radius: number)
		local d = direction(az, el)
		local side = d:Cross(Vector3.yAxis).Unit
		local up = side:Cross(d).Unit
		local function spine(t: number): Vector3
			return center + d * (R - 0.06 + length * t) + up * (length * 0.45 * t * t)
		end
		local axis = 0
		surface(14, 8, function(u, v)
			local a = u * 2 * math.pi
			local r = radius * (1 - v) ^ 0.8
			return spine(v) + (side * math.cos(a) + up * math.sin(a)) * r
		end, function(p)
			axis = math.clamp((p - center):Dot(d) - (R - 0.06), 0, length) / length
			return p - spine(axis)
		end, function(_p, _u, v)
			return if v > 0.7 then SHADE else WHITE
		end)
	end
	horn(98, 44, 0.3, 0.115)
	horn(-98, 44, 0.3, 0.115)
	horn(180, 52, 0.36, 0.13)

	-- Ventana redonda: aro que sobresale y vidrio azul abombado.
	local function window(az: number, el: number, size: number)
		local d = direction(az, el)
		local side = d:Cross(Vector3.yAxis).Unit
		local up = side:Cross(d).Unit
		local base = center + d * (R - 0.012)
		local function ring(
			rOuter: number,
			height: number,
			color: (Vector3, number, number) -> Color3
		)
			surface(16, 5, function(u, v)
				local a, e = u * 2 * math.pi, v * math.pi / 2
				local r = rOuter * math.cos(e)
				return base + (side * math.cos(a) + up * math.sin(a)) * r + d * height * math.sin(e)
			end, function(p)
				return p - (base - d * 0.05)
			end, color)
		end
		ring(size, 0.03, flat(RIM))
		ring(size * 0.74, 0.036, function(p, _u, _v)
			return if (p - base):Dot(up) > size * 0.3 then SHINE else GLASS
		end)
	end
	for _, az in { 42, 78, 132, -42, -78, -132 } do
		window(az, 16, 0.066)
	end
	window(0, 47, 0.055)

	-- Puerta: túnel corto con arco.
	local function arch(u: number, radius: number, wall: number): (number, number)
		-- Recorre: pared izquierda, medio círculo y pared derecha.
		if u < 0.25 then
			return -radius, wall * u / 0.25
		elseif u > 0.75 then
			return radius, wall * (1 - u) / 0.25
		end
		local a = math.pi - (u - 0.25) / 0.5 * math.pi
		return math.cos(a) * radius, wall + math.sin(a) * radius
	end
	local front, back = -0.575, -0.4
	surface(24, 1, function(u, v)
		local x, y = arch(u, 0.15, 0.12)
		return Vector3.new(x, y, back + (front - back) * v)
	end, function(p)
		return Vector3.new(p.X, p.Y - 0.08, 0)
	end, flat(WHITE))
	surface(24, 1, function(u, v)
		local x, y = arch(u, 0.15 - 0.035 * v, 0.12)
		return Vector3.new(x, y, front)
	end, function()
		return -Vector3.zAxis
	end, flat(RIM))
	surface(24, 1, function(u, v)
		local x, y = arch(u, 0.115, 0.12)
		return Vector3.new(x, y * (1 - v), front + 0.012)
	end, function()
		return -Vector3.zAxis
	end, flat(DARK))
	return mesh
end

-- Copa: bola con bultos, más clara arriba y con manchas.
local function copa()
	local mesh, surface = newMesh()
	local DEEP, MID, LIGHT = rgb(22, 46, 140), rgb(38, 82, 196), rgb(84, 142, 240)
	surface(28, 18, function(u, v)
		local a, e = u * 2 * math.pi, (v - 0.5) * math.pi
		local d = Vector3.new(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
		return d * 0.5 * (0.95 + 0.14 * math.noise(d.X * 4.3, d.Y * 4.3, d.Z * 4.3 + 9))
	end, function(p)
		return p
	end, function(p, _u, _v)
		local k = p.Y * 1.5 + math.noise(p.X * 11, p.Y * 11, p.Z * 11) * 0.8
		return if k > 0.36 then LIGHT elseif k > -0.2 then MID else DEEP
	end)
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

return { Casa = centered(casa), Copa = centered(copa) }
