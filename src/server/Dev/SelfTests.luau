--!strict
-- Autopruebas de desarrollo (sin Studio de pruebas). Se corren con el juego en marcha, desde la barra de comandos de la ventana Server:
--   game.ServerStorage.DevCommands:Invoke("selftest")
-- (la barra de comandos con require() carga otra copia de los módulos.)
-- Nadie la carga al arrancar el juego.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerStateRules = require(ReplicatedStorage.Shared.PlayerStateRules)

local MovementRules = require(ReplicatedStorage.Shared.MovementRules)

local SelfTests = {}

function SelfTests.run(): (number, number)
	local passed = 0
	local total = 0

	local function check(name: string, ok: boolean)
		total += 1
		if ok then
			passed += 1
		else
			print(`SelfTests FALLA: {name}`)
		end
	end

	-- Transiciones esperadas, escritas a mano.
	local expected: { [string]: { string } } = {
		Libre = { "Agarrando", "Atrapado", "Aturdido" },
		Agarrando = { "Libre", "Aturdido" },
		Atrapado = { "Libre", "Inmune" },
		Aturdido = { "Libre" },
		Inmune = { "Libre" },
	}
	for _, from in PlayerStateRules.ALL_STATES do
		for _, to in PlayerStateRules.ALL_STATES do
			local want = table.find(expected[from], to) ~= nil
			check(`canTransition {from}->{to}`, PlayerStateRules.canTransition(from, to) == want)
		end
	end

	-- Movimiento por estado.
	check("movementFor Libre es nil", PlayerStateRules.movementFor("Libre", 0.5) == nil)
	check("movementFor Inmune es nil", PlayerStateRules.movementFor("Inmune", 0.5) == nil)
	for _, state in { "Agarrando", "Atrapado" } do
		local m = PlayerStateRules.movementFor(state :: PlayerStateRules.PlayerState, 0.5)
		check(
			`movementFor {state} congela`,
			m ~= nil and m.walkOverride == 0 and m.jumpOverride == 0
		)
	end
	local stun = PlayerStateRules.movementFor("Aturdido", 0.5)
	check(
		"movementFor Aturdido lento y sin salto",
		stun ~= nil
			and stun.walkMultiplier == 0.5
			and stun.jumpOverride == 0
			and stun.walkOverride == nil
	)

	-- Combinación de modificadores (base 16, salto 7.2, tope 40).
	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end
	local function checkCompute(
		name: string,
		modifiers: { [string]: MovementRules.Modifier },
		wantWalk: number,
		wantJump: number
	)
		local walk, jump = MovementRules.compute(16, 7.2, modifiers, 40)
		check(`compute {name}`, near(walk, wantWalk) and near(jump, wantJump))
	end
	local sprint: MovementRules.Modifier = { walkMultiplier = 1.5 }
	checkCompute("sin modificadores", {}, 16, 7.2)
	checkCompute("sprint", { Sprint = sprint }, 24, 7.2)
	checkCompute(
		"sprint + agarre",
		{ Sprint = sprint, State = { walkOverride = 0, jumpOverride = 0 } },
		0,
		0
	)
	local stunned: MovementRules.Modifier = { walkMultiplier = 0.5, jumpOverride = 0 }
	checkCompute("sprint + aturdido", { Sprint = sprint, State = stunned }, 12, 0)
	checkCompute(
		"sprint + aturdido + impulso",
		{ Sprint = sprint, State = stunned, Impulso = { walkMultiplier = 1.3 } },
		15.6,
		0
	)
	checkCompute(
		"override más bajo gana",
		{ A = { walkOverride = 10 }, B = { walkOverride = 0 } },
		0,
		7.2
	)
	checkCompute("tope", { A = { walkMultiplier = 3 }, B = { walkMultiplier = 3 } }, 40, 7.2)

	check("isValidModifier vacío", MovementRules.isValidModifier({}))
	check("isValidModifier override 0", MovementRules.isValidModifier({ walkOverride = 0 }))
	check("isValidModifier NaN", not MovementRules.isValidModifier({ walkMultiplier = 0 / 0 }))
	check("isValidModifier negativo", not MovementRules.isValidModifier({ walkMultiplier = -1 }))
	check(
		"isValidModifier infinito",
		not MovementRules.isValidModifier({ jumpMultiplier = math.huge })
	)
	check(
		"isValidModifier campo no numérico",
		not MovementRules.isValidModifier({ walkMultiplier = "x" } :: any)
	)

	if passed == total then
		print(`SelfTests OK {passed}/{total}`)
	else
		print(`SelfTests {passed}/{total}`)
	end
	return passed, total
end

return SelfTests
