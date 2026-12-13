--!strict
-- SkinLooks: datos puros de las 8 skins (colores por región y piezas simples).
-- Sin `game` ni servicios: SkinService los aplica. Las posiciones se ajustan a ojo en Studio.
-- Región sin color = se queda la del avatar.

export type Region = "Head" | "Torso" | "Arms" | "Hands" | "Legs"
export type LookPart = {
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	attach: "Head" | "Torso",
	offset: CFrame,
	material: Enum.Material?,
	transparency: number?,
}
export type Look = {
	colors: { [Region]: Color3 },
	material: Enum.Material?,
	parts: { LookPart },
}

local ZOMBIE_GREEN = Color3.fromRGB(90, 200, 90)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function rotZ(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
end

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

local function ball(
	diameter: number,
	color: Color3,
	attach: "Head" | "Torso",
	offset: CFrame,
	material: Enum.Material?,
	transparency: number?
): LookPart
	return {
		shape = Enum.PartType.Ball,
		size = Vector3.new(diameter, diameter, diameter),
		color = color,
		attach = attach,
		offset = offset,
		material = material,
		transparency = transparency,
	}
end

local function block(
	size: Vector3,
	color: Color3,
	attach: "Head" | "Torso",
	offset: CFrame,
	material: Enum.Material?
): LookPart
	return {
		shape = Enum.PartType.Block,
		size = size,
		color = color,
		attach = attach,
		offset = offset,
		material = material,
		transparency = nil,
	}
end

-- Cylinder: el eje largo es X; rotZ 90 lo deja de pie.
local function cylinder(
	size: Vector3,
	color: Color3,
	attach: "Head" | "Torso",
	offset: CFrame,
	material: Enum.Material?
): LookPart
	return {
		shape = Enum.PartType.Cylinder,
		size = size,
		color = color,
		attach = attach,
		offset = offset,
		material = material,
		transparency = nil,
	}
end

local GOLD = rgb(255, 220, 60)
local STEEL = rgb(130, 135, 145)
local NEON_BLUE = rgb(60, 220, 255)

local LOOKS: { [string]: Look } = {
	Uniform = {
		colors = { Torso = rgb(245, 245, 245), Arms = rgb(245, 245, 245), Legs = rgb(30, 40, 90) },
		material = nil,
		parts = {
			-- gorra azul con visera e insignia dorada
			cylinder(Vector3.new(0.3, 1.3, 1.3), rgb(30, 40, 90), "Head", rotZ(0, 0.6, 0), nil),
			block(Vector3.new(1.1, 0.12, 0.5), rgb(30, 40, 90), "Head", at(0, 0.5, -0.7), nil),
			ball(0.25, GOLD, "Head", at(0, 0.7, -0.6), nil, nil),
			-- insignia en el pecho y cinturón
			block(Vector3.new(0.5, 0.5, 0.1), GOLD, "Torso", at(0.5, 0.35, -0.55), nil),
			block(Vector3.new(2.1, 0.25, 1.1), rgb(40, 40, 45), "Torso", at(0, -0.65, 0), nil),
		},
	},
	Explorer = {
		colors = { Torso = rgb(215, 190, 140), Arms = rgb(215, 190, 140), Legs = rgb(80, 110, 60) },
		material = nil,
		parts = {
			cylinder(Vector3.new(0.2, 2.6, 2.6), rgb(190, 160, 110), "Head", rotZ(0, 0.65, 0), nil),
			cylinder(Vector3.new(1, 1.4, 1.4), rgb(190, 160, 110), "Head", rotZ(0, 1.1, 0), nil),
			-- cinta de la copa y mochila con rollo de dormir
			cylinder(Vector3.new(0.25, 1.45, 1.45), rgb(120, 85, 50), "Head", rotZ(0, 0.8, 0), nil),
			block(Vector3.new(1.3, 1.5, 0.5), rgb(120, 85, 50), "Torso", at(0, 0, 0.75), nil),
			cylinder(Vector3.new(1.6, 0.5, 0.5), rgb(80, 110, 60), "Torso", at(0, 0.9, 0.8), nil),
		},
	},
	Astronaut = {
		colors = {
			Torso = rgb(230, 230, 235),
			Arms = rgb(230, 230, 235),
			Legs = rgb(230, 230, 235),
		},
		material = Enum.Material.Metal,
		parts = {
			ball(2.4, rgb(200, 230, 255), "Head", at(0, 0, 0), Enum.Material.Glass, 0.6),
			-- mochila de oxígeno y panel con luces en el pecho
			block(
				Vector3.new(1.5, 1.8, 0.7),
				rgb(170, 175, 185),
				"Torso",
				at(0, 0, 0.85),
				Enum.Material.Metal
			),
			block(Vector3.new(0.9, 0.6, 0.1), rgb(60, 65, 80), "Torso", at(0, 0.3, -0.55), nil),
			ball(0.2, rgb(255, 60, 60), "Torso", at(-0.25, 0.3, -0.62), Enum.Material.Neon, nil),
			ball(0.2, rgb(60, 255, 120), "Torso", at(0.25, 0.3, -0.62), Enum.Material.Neon, nil),
		},
	},
	Superhero = {
		colors = { Torso = rgb(200, 40, 40), Arms = rgb(200, 40, 40), Legs = rgb(40, 70, 200) },
		material = nil,
		parts = {
			block(Vector3.new(1.25, 0.3, 0.1), rgb(20, 20, 20), "Head", at(0, 0.15, -0.6), nil),
			block(Vector3.new(2, 2.6, 0.1), rgb(170, 30, 30), "Torso", at(0, -0.3, 0.6), nil),
			-- emblema dorado y cinturón
			block(Vector3.new(0.7, 0.7, 0.1), GOLD, "Torso", at(0, 0.3, -0.55), nil),
			block(Vector3.new(2.1, 0.3, 1.1), GOLD, "Torso", at(0, -0.7, 0), nil),
		},
	},
	Skull = {
		colors = {
			Head = rgb(240, 240, 240),
			Torso = rgb(30, 30, 30),
			Arms = rgb(30, 30, 30),
			Legs = rgb(30, 30, 30),
			Hands = ZOMBIE_GREEN,
		},
		material = nil,
		parts = {
			ball(0.35, rgb(255, 120, 180), "Head", at(-0.4, 0.6, 0), nil, nil),
			ball(0.35, rgb(255, 220, 60), "Head", at(0, 0.7, 0), nil, nil),
			ball(0.35, rgb(90, 160, 255), "Head", at(0.4, 0.6, 0), nil, nil),
			-- cuencas y nariz de calavera
			ball(0.3, rgb(15, 15, 15), "Head", at(-0.28, 0.1, -0.5), nil, nil),
			ball(0.3, rgb(15, 15, 15), "Head", at(0.28, 0.1, -0.5), nil, nil),
			block(Vector3.new(0.14, 0.2, 0.1), rgb(15, 15, 15), "Head", at(0, -0.12, -0.52), nil),
			-- costillas blancas en el pecho
			block(Vector3.new(1.4, 0.12, 0.1), rgb(235, 235, 235), "Torso", at(0, 0.5, -0.55), nil),
			block(Vector3.new(1.4, 0.12, 0.1), rgb(235, 235, 235), "Torso", at(0, 0.2, -0.55), nil),
			block(
				Vector3.new(1.4, 0.12, 0.1),
				rgb(235, 235, 235),
				"Torso",
				at(0, -0.1, -0.55),
				nil
			),
		},
	},
	Clown = {
		colors = {
			Head = ZOMBIE_GREEN,
			Hands = ZOMBIE_GREEN,
			Torso = rgb(250, 210, 40),
			Arms = rgb(150, 70, 200),
			Legs = rgb(240, 120, 30),
		},
		material = nil,
		parts = {
			ball(0.4, rgb(230, 30, 30), "Head", at(0, 0, -0.65), nil, nil),
			ball(0.8, rgb(255, 140, 0), "Head", at(-0.6, 0.4, 0), nil, nil),
			ball(0.8, rgb(255, 140, 0), "Head", at(0.6, 0.4, 0), nil, nil),
			-- sonrisa roja y botones grandes
			block(Vector3.new(0.8, 0.12, 0.1), rgb(230, 30, 30), "Head", at(0, -0.25, -0.52), nil),
			ball(0.4, rgb(230, 30, 30), "Torso", at(0, 0.5, -0.55), nil, nil),
			ball(0.4, rgb(60, 130, 255), "Torso", at(0, 0, -0.55), nil, nil),
			ball(0.4, rgb(230, 30, 30), "Torso", at(0, -0.5, -0.55), nil, nil),
			-- gorguera blanca
			cylinder(
				Vector3.new(0.3, 2.2, 2.2),
				rgb(250, 250, 250),
				"Torso",
				rotZ(0, 0.85, 0),
				nil
			),
		},
	},
	Wrestler = {
		colors = {
			Head = rgb(40, 90, 220),
			Torso = ZOMBIE_GREEN,
			Arms = ZOMBIE_GREEN,
			Hands = ZOMBIE_GREEN,
			Legs = rgb(210, 40, 40),
		},
		material = nil,
		parts = {
			block(Vector3.new(0.25, 1.25, 1.25), GOLD, "Head", at(0, 0, 0), nil),
			-- ojos blancos de la máscara y cinturón de campeón
			block(
				Vector3.new(0.5, 0.25, 0.1),
				rgb(250, 250, 250),
				"Head",
				at(-0.3, 0.15, -0.52),
				nil
			),
			block(
				Vector3.new(0.5, 0.25, 0.1),
				rgb(250, 250, 250),
				"Head",
				at(0.3, 0.15, -0.52),
				nil
			),
			block(Vector3.new(2.1, 0.4, 1.1), GOLD, "Torso", at(0, -0.65, 0), nil),
			ball(0.5, rgb(210, 40, 40), "Torso", at(0, -0.65, -0.55), Enum.Material.Neon, nil),
		},
	},
	Robot = {
		colors = {
			Head = rgb(160, 165, 175),
			Torso = STEEL,
			Arms = STEEL,
			Hands = ZOMBIE_GREEN,
			Legs = rgb(110, 115, 125),
		},
		material = Enum.Material.Metal,
		parts = {
			cylinder(Vector3.new(1, 0.15, 0.15), STEEL, "Head", rotZ(0, 0.9, 0), nil),
			ball(0.35, rgb(255, 60, 60), "Head", at(0, 1.45, 0), Enum.Material.Neon, nil),
			-- visor de ojos y luz del pecho
			block(
				Vector3.new(1.2, 0.25, 0.1),
				NEON_BLUE,
				"Head",
				at(0, 0.1, -0.52),
				Enum.Material.Neon
			),
			ball(0.45, NEON_BLUE, "Torso", at(0, 0.3, -0.55), Enum.Material.Neon, nil),
			block(Vector3.new(1.3, 0.12, 0.1), rgb(70, 75, 85), "Torso", at(0, -0.2, -0.55), nil),
			block(Vector3.new(1.3, 0.12, 0.1), rgb(70, 75, 85), "Torso", at(0, -0.45, -0.55), nil),
			-- tornillos en la cabeza
			ball(0.2, rgb(90, 95, 105), "Head", at(-1, 0, 0), nil, nil),
			ball(0.2, rgb(90, 95, 105), "Head", at(1, 0, 0), nil, nil),
		},
	},
}

for _, look in LOOKS do
	table.freeze(look.colors)
	table.freeze(look.parts)
	table.freeze(look)
end
table.freeze(LOOKS)

local SkinLooks = {
	ZOMBIE_GREEN = ZOMBIE_GREEN,
	LOOKS = LOOKS,
}

-- Región de una parte del personaje (R15 y R6); nil = no se pinta (p. ej. HumanoidRootPart).
function SkinLooks.regionOf(partName: string): Region?
	if partName == "Head" then
		return "Head"
	end
	if partName == "UpperTorso" or partName == "LowerTorso" or partName == "Torso" then
		return "Torso"
	end
	if partName == "LeftHand" or partName == "RightHand" then
		return "Hands"
	end
	if
		partName == "Left Arm"
		or partName == "Right Arm"
		or string.match(partName, "^%a+UpperArm$") ~= nil
		or string.match(partName, "^%a+LowerArm$") ~= nil
	then
		return "Arms"
	end
	if
		partName == "Left Leg"
		or partName == "Right Leg"
		or string.match(partName, "^%a+UpperLeg$") ~= nil
		or string.match(partName, "^%a+LowerLeg$") ~= nil
		or string.match(partName, "^%a+Foot$") ~= nil
	then
		return "Legs"
	end
	return nil
end

return SkinLooks
