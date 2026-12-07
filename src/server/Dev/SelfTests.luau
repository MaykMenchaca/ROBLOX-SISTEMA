--!strict
-- Autopruebas de desarrollo (sin Studio de pruebas). Se corren con el juego en marcha, desde la barra de comandos de la ventana Server:
--   game.ServerStorage.DevCommands:Invoke("selftest")
-- (la barra de comandos con require() carga otra copia de los módulos.)
-- Nadie la carga al arrancar el juego.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerStateRules = require(ReplicatedStorage.Shared.PlayerStateRules)

local MovementRules = require(ReplicatedStorage.Shared.MovementRules)

local GrabRules = require(ReplicatedStorage.Shared.GrabRules)

local GrabFxRules = require(ReplicatedStorage.Shared.GrabFxRules)

local Sounds = require(ReplicatedStorage.Shared.Sounds)

local RoundRules = require(ReplicatedStorage.Shared.RoundRules)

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

	-- Agarre: emparejar zombies con humanos (rango 6).
	local function candidate(id: number, x: number): GrabRules.Candidate
		return { id = id, position = Vector3.new(x, 0, 0) }
	end
	check("pairUp vacío", #GrabRules.pairUp({}, {}, 6) == 0)
	check("pairUp sin humanos", #GrabRules.pairUp({ candidate(1, 0) }, {}, 6) == 0)
	check(
		"pairUp fuera de rango",
		#GrabRules.pairUp({ candidate(1, 0) }, { candidate(1, 7) }, 6) == 0
	)
	check(
		"pairUp borde cuenta",
		#GrabRules.pairUp({ candidate(1, 0) }, { candidate(1, 6) }, 6) == 1
	)
	local nearestZombie = GrabRules.pairUp(
		{ candidate(1, 0), candidate(2, 4) },
		{ candidate(1, 5) },
		6
	)
	check("pairUp zombie más cercano", #nearestZombie == 1 and nearestZombie[1].zombieId == 2)
	local nearestHuman = GrabRules.pairUp(
		{ candidate(1, 0) },
		{ candidate(1, 5), candidate(2, 2) },
		6
	)
	check("pairUp humano más cercano", #nearestHuman == 1 and nearestHuman[1].humanId == 2)
	local twoPairs = GrabRules.pairUp(
		{ candidate(1, 0), candidate(2, 10) },
		{ candidate(1, 9), candidate(2, 1) },
		6
	)
	local function hasPair(list: { GrabRules.Pair }, zombieId: number, humanId: number): boolean
		for _, pair in list do
			if pair.zombieId == zombieId and pair.humanId == humanId then
				return true
			end
		end
		return false
	end
	check(
		"pairUp dos pares",
		#twoPairs == 2 and hasPair(twoPairs, 1, 2) and hasPair(twoPairs, 2, 1)
	)

	-- Barra de conversión.
	check("progress inicio", GrabRules.progress(3, 0, 3) == 0)
	check("progress mitad", near(GrabRules.progress(3, 1.5, 3), 0.5))
	check("progress final", GrabRules.progress(3, 3, 3) == 1)
	check("progress pasado el final", GrabRules.progress(3, 5, 3) == 1)
	check("progress no baja de 0", GrabRules.progress(10, 0, 3) == 0)

	-- Forcejeo.
	check("applyStruggle atrasa", near(GrabRules.applyStruggle(2, 0, 0.1, 3), 2.1))
	check("applyStruggle tope", near(GrabRules.applyStruggle(3, 0, 0.1, 3), 3))
	check("acceptStruggle primer toque", GrabRules.acceptStruggle(nil, 5, 0.2))
	check("acceptStruggle muy rápido", not GrabRules.acceptStruggle(10, 10.19, 0.2))
	check("acceptStruggle justo a tiempo", GrabRules.acceptStruggle(10, 10.2, 0.2))

	-- Forcejeo al máximo (D-11): tocar cada 0.2 s convierte en unos 6 s en vez de 3.
	local endsAt = 3
	local lastAt: number? = nil
	local convertedAt: number? = nil
	for k = 0, 100 do
		local now = k * 0.2
		if now >= endsAt - 1e-6 then
			convertedAt = now
			break
		end
		if GrabRules.acceptStruggle(lastAt, now, 0.2) then
			lastAt = now
			endsAt = GrabRules.applyStruggle(endsAt, now, 0.1, 3)
		end
	end
	check(
		"forcejeo al máximo ≈ 6 s",
		convertedAt ~= nil and convertedAt >= 5.6 and convertedAt <= 6.2
	)

	-- Rescate (3.4): el atrapado más cercano dentro del rango (6 studs).
	check("nearestInRange vacío", GrabRules.nearestInRange(Vector3.zero, {}, 6) == nil)
	check(
		"nearestInRange fuera de rango",
		GrabRules.nearestInRange(Vector3.zero, { candidate(1, 7) }, 6) == nil
	)
	check(
		"nearestInRange borde cuenta",
		GrabRules.nearestInRange(Vector3.zero, { candidate(1, 6) }, 6) == 1
	)
	check(
		"nearestInRange más cercano",
		GrabRules.nearestInRange(Vector3.zero, { candidate(1, 5), candidate(2, 2) }, 6) == 2
	)
	check(
		"nearestInRange empate menor id",
		GrabRules.nearestInRange(Vector3.zero, { candidate(2, 3), candidate(1, -3) }, 6) == 1
	)
	check(
		"nearestInRange más cercano primero",
		GrabRules.nearestInRange(Vector3.zero, { candidate(2, 2), candidate(1, 5) }, 6) == 2
	)
	check(
		"nearestInRange más cercano en medio",
		GrabRules.nearestInRange(
			Vector3.zero,
			{ candidate(1, 5), candidate(3, 1), candidate(2, 4) },
			6
		) == 3
	)

	-- Rescate: ¿la barra ya se llenó? (entonces la conversión está decidida).
	check("isDecided antes", not GrabRules.isDecided(10, 9.9))
	check("isDecided justo", GrabRules.isDecided(10, 10))
	check("isDecided después", GrabRules.isDecided(10, 10.1))

	-- Rescate: impulso del rescatador combinado con otros modificadores.
	local rescueBoost: MovementRules.Modifier = { walkMultiplier = 1.3 }
	checkCompute("impulso", { RescueBoost = rescueBoost }, 20.8, 7.2)
	checkCompute(
		"impulso + agarre",
		{ RescueBoost = rescueBoost, State = { walkOverride = 0, jumpOverride = 0 } },
		0,
		0
	)
	checkCompute("aturdido + impulso", { RescueBoost = rescueBoost, State = stunned }, 10.4, 0)

	-- Barra (3.5): (lleno ahora, segundos hasta llenarse)
	local function checkPlan(
		name: string,
		planEndsAt: number,
		now: number,
		conversionTime: number,
		wantFraction: number,
		wantSeconds: number
	)
		local fraction, seconds = GrabRules.barPlan(planEndsAt, now, conversionTime)
		check(`barPlan {name}`, near(fraction, wantFraction) and near(seconds, wantSeconds))
	end
	checkPlan("recién agarrado", 3, 0, 3, 0, 3)
	checkPlan("mitad", 3, 1.5, 3, 0.5, 1.5)
	checkPlan("vencido", 3, 5, 3, 1, 0)
	checkPlan("sin tiempo", 3, 0, 0, 1, 0)
	-- Efectos por State
	check("stateEffect nil->Atrapado", GrabFxRules.stateEffect(nil, "Atrapado") == "Grabbed")
	check("stateEffect Libre->Atrapado", GrabFxRules.stateEffect("Libre", "Atrapado") == "Grabbed")
	check("stateEffect Atrapado->Atrapado", GrabFxRules.stateEffect("Atrapado", "Atrapado") == nil)
	check(
		"stateEffect Agarrando->Aturdido",
		GrabFxRules.stateEffect("Agarrando", "Aturdido") == "Stunned"
	)
	check("stateEffect Libre->Aturdido", GrabFxRules.stateEffect("Libre", "Aturdido") == nil)
	check("stateEffect Atrapado->Inmune", GrabFxRules.stateEffect("Atrapado", "Inmune") == "Freed")
	check("stateEffect Atrapado->Libre", GrabFxRules.stateEffect("Atrapado", "Libre") == nil)
	-- Efectos por Rol
	check("rolEffect Humano->Zombie", GrabFxRules.rolEffect("Humano", "Zombie") == "Converted")
	check("rolEffect nil->Zombie", GrabFxRules.rolEffect(nil, "Zombie") == nil)
	check("rolEffect Zombie->Zombie", GrabFxRules.rolEffect("Zombie", "Zombie") == nil)
	check("rolEffect Zombie->nil", GrabFxRules.rolEffect("Zombie", nil) == nil)
	-- Forcejeo visto desde el cliente
	check("isStruggle sube", GrabFxRules.isStruggle(3, 3.1))
	check("isStruggle igual", not GrabFxRules.isStruggle(3, 3))
	check("isStruggle baja", not GrabFxRules.isStruggle(3, 2.9))
	check("isStruggle sin anterior", not GrabFxRules.isStruggle(nil, 3))
	check("isStruggle sin actual", not GrabFxRules.isStruggle(3, nil))
	check("isStruggle margen", not GrabFxRules.isStruggle(3, 3 + 1e-7))
	-- Sonidos: las 4 entradas existen y tienen forma válida
	for _, name in { "Grab", "Struggle", "Convert", "Rescue" } do
		local info = (Sounds :: any)[name]
		check(
			`Sounds {name}`,
			typeof(info) == "table"
				and typeof(info.id) == "string"
				and (info.id == "" or string.sub(info.id, 1, 13) == "rbxassetid://")
				and typeof(info.volume) == "number"
				and info.volume >= 0
				and info.volume <= 1
		)
	end

	-- Zombie fijo para pruebas en Studio
	local original = { "A", "B" }
	local same = RoundRules.forceZombie(original, nil)
	check(
		"forceZombie sin forzado",
		#same == 2 and same[1] == "A" and same[2] == "B" and same ~= original
	)
	local already = RoundRules.forceZombie(original, "B")
	check("forceZombie ya estaba", #already == 2 and already[1] == "A" and already[2] == "B")
	local replaced = RoundRules.forceZombie(original, "C")
	check("forceZombie reemplaza", #replaced == 2 and replaced[1] == "C" and replaced[2] == "B")
	check("forceZombie no cambia la original", original[1] == "A" and #original == 2)
	local fromEmpty = RoundRules.forceZombie({}, "C")
	check("forceZombie lista vacía", #fromEmpty == 1 and fromEmpty[1] == "C")

	if passed == total then
		print(`SelfTests OK {passed}/{total}`)
	else
		print(`SelfTests {passed}/{total}`)
	end
	return passed, total
end

return SelfTests
