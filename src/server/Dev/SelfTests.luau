--!strict
-- Autopruebas de desarrollo (sin Studio de pruebas). Se corren con el juego en marcha, desde la barra de comandos de la ventana Server:
--   game.ServerStorage.DevCommands:Invoke("selftest")
-- (la barra de comandos con require() carga otra copia de los módulos.)
-- Nadie la carga al arrancar el juego.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AwardRules = require(ReplicatedStorage.Shared.AwardRules)

local BuffRules = require(ReplicatedStorage.Shared.BuffRules)

local PlayerStateRules = require(ReplicatedStorage.Shared.PlayerStateRules)

local MovementRules = require(ReplicatedStorage.Shared.MovementRules)

local HudText = require(ReplicatedStorage.Shared.HudText)

local GrabRules = require(ReplicatedStorage.Shared.GrabRules)

local GrabFxRules = require(ReplicatedStorage.Shared.GrabFxRules)

local Sounds = require(ReplicatedStorage.Shared.Sounds)

local Animations = require(ReplicatedStorage.Shared.Animations)

local RoundRules = require(ReplicatedStorage.Shared.RoundRules)

local SkillRules = require(ReplicatedStorage.Shared.SkillRules)

local StampedeRules = require(ReplicatedStorage.Shared.StampedeRules)

local Collectibles = require(ReplicatedStorage.Shared.Collectibles)
local DataRules = require(ReplicatedStorage.Shared.DataRules)
local HumanNpcRules = require(ReplicatedStorage.Shared.HumanNpcRules)

local RewardRules = require(ReplicatedStorage.Shared.RewardRules)

local ShopRules = require(ReplicatedStorage.Shared.ShopRules)

local Config = require(ReplicatedStorage.Shared.Config)

local SprintRules = require(ReplicatedStorage.Shared.SprintRules)

local AimRules = require(ReplicatedStorage.Shared.AimRules)

local StickRules = require(ReplicatedStorage.Shared.StickRules)

local MomentRules = require(ReplicatedStorage.Shared.MomentRules)

local TutorialRules = require(ReplicatedStorage.Shared.TutorialRules)

local MapRules = require(ReplicatedStorage.Shared.MapRules)

local Maps = require(ReplicatedStorage.Shared.Maps)

local ObstacleRules = require(ReplicatedStorage.Shared.ObstacleRules)
local ZoneRules = require(ReplicatedStorage.Shared.ZoneRules)
local BlackoutRules = require(ReplicatedStorage.Shared.BlackoutRules)
local CameraRules = require(ReplicatedStorage.Shared.CameraRules)
local SightRules = require(ReplicatedStorage.Shared.SightRules)
local DoorRules = require(ReplicatedStorage.Shared.DoorRules)
local FlashlightRules = require(ReplicatedStorage.Shared.FlashlightRules)
local FogRules = require(ReplicatedStorage.Shared.FogRules)
local MapEventRules = require(ReplicatedStorage.Shared.MapEventRules)
local WindRules = require(ReplicatedStorage.Shared.WindRules)
local MetroRules = require(ReplicatedStorage.Shared.MetroRules)
local TideRules = require(ReplicatedStorage.Shared.TideRules)
local WeeklyRules = require(ReplicatedStorage.Shared.WeeklyRules)
local SpectateRules = require(ReplicatedStorage.Shared.SpectateRules)
local TransportRules = require(ReplicatedStorage.Shared.TransportRules)

local SkinLooks = require(script.Parent.Parent.SkinLooks)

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
	for _, name in
		{
			"Grab",
			"Struggle",
			"Convert",
			"Rescue",
			"Whistle",
			"Hit",
			"Bonk",
			"BatSwing",
			"WaterShot",
			"WaterSplash",
			"Leap",
			"LeapLand",
			"RoarWarn",
			"Roar",
			"Streak",
			"Tick",
			"NearMiss",
			"SprintStart",
			"BuffPickup",
		}
	do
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

	-- Premios (3.6)
	local function stat(
		id: number,
		name: string,
		r: number,
		c: number,
		present: boolean?
	): AwardRules.PlayerStats
		return { userId = id, name = name, rescues = r, conversions = c, present = present ~= false }
	end
	local function awards(
		winner: AwardRules.Winner,
		stats: { AwardRules.PlayerStats },
		order: { number },
		survivors: { number }
	): AwardRules.RoundAwards
		return AwardRules.compute(
			{ winner = winner, stats = stats, convertedOrder = order, survivors = survivors },
			1,
			2
		)
	end
	local function cardOf(
		a: AwardRules.RoundAwards,
		kind: AwardRules.AwardKind
	): AwardRules.AwardCard?
		for _, c in a.cards do
			if c.kind == kind then
				return c
			end
		end
		return nil
	end
	-- ¿La tarjeta muestra exactamente estos nombres, este "+N", este puntaje y cuántos ganadores?
	local function is(
		c: AwardRules.AwardCard?,
		names: { string },
		extra: number,
		score: number,
		winners: number
	): boolean
		if
			not c
			or #c.names ~= #names
			or c.extra ~= extra
			or c.score ~= score
			or #c.winnerIds ~= winners
		then
			return false
		end
		for i, n in names do
			if c.names[i] ~= n then
				return false
			end
		end
		return true
	end
	local ana, beto, carla, dani =
		stat(1, "Ana", 0, 0), stat(2, "Beto", 0, 0), stat(3, "Carla", 0, 0), stat(4, "Dani", 0, 0)
	local z = awards("Zombies", {}, {}, {})
	check(
		"awards 1 orden con zombies",
		#z.cards == 3
			and z.cards[1].kind == "Hero"
			and z.cards[2].kind == "BestZombie"
			and z.cards[3].kind == "LastSurvivor"
	)
	check(
		"awards 2 nadie",
		is(cardOf(z, "Hero"), {}, 0, 0, 0)
			and is(cardOf(z, "BestZombie"), {}, 0, 0, 0)
			and is(cardOf(z, "LastSurvivor"), {}, 0, 0, 0)
	)
	check(
		"awards 3 humanos -> Survivors",
		awards("Humanos", {}, {}, {}).cards[3].kind == "Survivors"
	)
	local one = awards("Humanos", { stat(2, "Beto", 1, 0), stat(1, "Ana", 2, 0) }, {}, {})
	check(
		"awards 4 héroe único",
		is(cardOf(one, "Hero"), { "Ana" }, 0, 2, 1)
			and (cardOf(one, "Hero") :: any).winnerIds[1] == 1
	)
	check(
		"awards 5 empate comparte",
		is(
			cardOf(
				awards("Humanos", { stat(2, "Beto", 2, 0), stat(1, "Ana", 2, 0) }, {}, {}),
				"Hero"
			),
			{ "Ana", "Beto" },
			0,
			2,
			2
		)
	)
	check(
		"awards 6 mínimo 1",
		is(cardOf(awards("Humanos", { ana, beto }, {}, {}), "Hero"), {}, 0, 0, 0)
	)
	check(
		"awards 7 +N",
		is(
			cardOf(
				awards("Humanos", {
					stat(4, "Dani", 1, 0),
					stat(3, "Carla", 1, 0),
					stat(2, "beto", 1, 0),
					stat(1, "Ana", 1, 0),
				}, {}, {}),
				"Hero"
			),
			{ "Ana", "beto" },
			2,
			1,
			4
		)
	)
	check(
		"awards 8 quien se fue no gana",
		is(
			cardOf(
				awards("Humanos", { stat(1, "Ana", 3, 0, false), stat(2, "Beto", 1, 0) }, {}, {}),
				"Hero"
			),
			{ "Beto" },
			0,
			1,
			1
		)
	)
	check(
		"awards 9 mejor zombie",
		is(
			cardOf(
				awards("Zombies", { stat(3, "Carla", 0, 4), stat(2, "Beto", 0, 1) }, {}, {}),
				"BestZombie"
			),
			{ "Carla" },
			0,
			4,
			1
		)
	)
	local both = awards("Zombies", { stat(1, "Ana", 1, 2), beto }, {}, {})
	check(
		"awards 10 cambia de bando y conserva",
		is(cardOf(both, "Hero"), { "Ana" }, 0, 1, 1)
			and is(cardOf(both, "BestZombie"), { "Ana" }, 0, 2, 1)
	)
	check(
		"awards 11 último sobreviviente",
		is(
			cardOf(awards("Zombies", { ana, beto, carla }, { 1, 2, 3 }, {}), "LastSurvivor"),
			{ "Carla" },
			0,
			0,
			1
		)
	)
	check(
		"awards 12 último se fue -> anterior",
		is(
			cardOf(
				awards("Zombies", { ana, beto, stat(3, "Carla", 0, 0, false) }, { 1, 2, 3 }, {}),
				"LastSurvivor"
			),
			{ "Beto" },
			0,
			0,
			1
		)
	)
	check(
		"awards 13 último sin conversiones",
		is(cardOf(awards("Zombies", { ana }, {}, {}), "LastSurvivor"), {}, 0, 0, 0)
	)
	check(
		"awards 14 ignora a quien no empezó",
		is(cardOf(awards("Zombies", { ana }, { 1, 99 }, {}), "LastSurvivor"), { "Ana" }, 0, 0, 1)
	)
	check(
		"awards 15 sobrevivientes nombrados",
		is(
			cardOf(awards("Humanos", { ana, beto, carla, dani }, {}, { 3, 1, 2 }), "Survivors"),
			{ "Ana", "Beto" },
			1,
			0,
			3
		)
	)
	check(
		"awards 16 sobreviviente que se fue",
		is(
			cardOf(
				awards("Humanos", { ana, stat(2, "Beto", 0, 0, false) }, {}, { 1, 2 }),
				"Survivors"
			),
			{ "Ana" },
			0,
			0,
			1
		)
	)
	check(
		"awards 17 sin sobrevivientes",
		is(cardOf(awards("Humanos", { ana }, {}, {}), "Survivors"), {}, 0, 0, 0)
	)
	local input = { stat(2, "Beto", 1, 0), stat(1, "Ana", 1, 0) }
	awards("Humanos", input, {}, {})
	check(
		"awards 18 no cambia la entrada",
		#input == 2 and input[1].name == "Beto" and input[2].name == "Ana"
	)
	local twins =
		cardOf(awards("Humanos", { stat(7, "Ana", 1, 0), stat(5, "Ana", 1, 0) }, {}, {}), "Hero")
	check(
		"awards 19 desempate por userId",
		is(twins, { "Ana", "Ana" }, 0, 1, 2) and (twins :: any).winnerIds[1] == 5
	)
	check(
		"awards 20 sobreviviente repetido",
		is(cardOf(awards("Humanos", { ana }, {}, { 1, 1 }), "Survivors"), { "Ana" }, 0, 0, 1)
	)

	-- Textos de los premios (3.6)
	local function textCard(
		kind: AwardRules.AwardKind,
		names: { string },
		extra: number
	): AwardRules.AwardCard
		return { kind = kind, names = names, extra = extra, score = 0, winnerIds = {} }
	end
	check("scoreText 1 rescate", AwardRules.scoreText("Hero", 1) == "1 rescate")
	check("scoreText 2 rescates", AwardRules.scoreText("Hero", 2) == "2 rescates")
	check("scoreText 1 conversión", AwardRules.scoreText("BestZombie", 1) == "1 conversión")
	check("scoreText 4 conversiones", AwardRules.scoreText("BestZombie", 4) == "4 conversiones")
	check("scoreText último vacío", AwardRules.scoreText("LastSurvivor", 0) == "")
	check("scoreText héroe sin puntaje", AwardRules.scoreText("Hero", 0) == "")
	check(
		"namesText +N",
		AwardRules.namesText(textCard("Survivors", { "Ana", "Beto" }, 3)) == "Ana, Beto +3"
	)
	check("namesText uno", AwardRules.namesText(textCard("Hero", { "Ana" }, 0)) == "Ana")
	check(
		"namesText héroe vacío",
		AwardRules.namesText(textCard("Hero", {}, 0)) == "Nadie esta vez. ¡Rescata en la próxima!"
	)
	check(
		"namesText zombie vacío",
		AwardRules.namesText(textCard("BestZombie", {}, 0))
			== "Nadie esta vez. ¡Atrapa en la próxima!"
	)
	check(
		"namesText último vacío",
		AwardRules.namesText(textCard("LastSurvivor", {}, 0)) == "Nadie esta vez"
	)
	check(
		"namesText sobrevivientes vacío",
		AwardRules.namesText(textCard("Survivors", {}, 0)) == "Nadie esta vez"
	)
	check("winnerTitle zombies", AwardRules.winnerTitle("Zombies") == "¡GANAN LOS ZOMBIES!")
	check("winnerTitle humanos", AwardRules.winnerTitle("Humanos") == "¡GANAN LOS HUMANOS!")
	check(
		"title 4 premios",
		AwardRules.title("Hero") == "HÉROE"
			and AwardRules.title("BestZombie") == "MEJOR ZOMBIE"
			and AwardRules.title("LastSurvivor") == "ÚLTIMO SOBREVIVIENTE"
			and AwardRules.title("Survivors") == "SOBREVIVIENTES"
	)

	-- Habilidades (4.8)
	local catalog: { [string]: SkillRules.SkillInfo } = {
		Water = { side = "Humano", label = "AGUA", cooldown = 8 },
	}
	check("isSkillId Water", SkillRules.isSkillId("Water", catalog, 32))
	local badIds: { [string]: unknown } = {
		desconocida = "Fly",
		numero = 5,
		tabla = {},
		metametodo = "__index",
		larga = string.rep("a", 40),
	}
	for name, value in badIds do
		check(`isSkillId {name}`, not SkillRules.isSkillId(value, catalog, 32))
	end
	check("isSkillId nil", not SkillRules.isSkillId(nil, catalog, 32))

	local function checkUse(
		phase: string?,
		rol: string?,
		state: string?,
		want: SkillRules.SkillResult
	)
		check(`canUse {phase} {rol} {state}`, SkillRules.canUse(phase, rol, state) == want)
	end
	checkUse("Round", "Humano", "Libre", "Ok")
	checkUse("Round", "Humano", "Inmune", "Ok")
	checkUse("Round", "Zombie", "Libre", "Ok")
	checkUse("HeadStart", "Humano", "Libre", "NotRound")
	checkUse("Round", nil, "Libre", "NoRol")
	checkUse("Round", "Zombie", "Inmune", "BadState")
	checkUse("Round", "Zombie", "Agarrando", "BadState")
	checkUse("Round", "Zombie", "Aturdido", "BadState")
	checkUse("Round", "Humano", "Atrapado", "BadState")

	check("isReady sin recarga", SkillRules.isReady(nil, 5))
	check("isReady antes", not SkillRules.isReady(10, 9.9))
	check("isReady justo", SkillRules.isReady(10, 10))

	local order = { "Water", "Pusher" }
	check("nextSkill siguiente", SkillRules.nextSkill(order, "Water") == "Pusher")
	check("nextSkill da la vuelta", SkillRules.nextSkill(order, "Pusher") == "Water")
	check("nextSkill sin actual", SkillRules.nextSkill(order, nil) == "Water")

	local look = Vector3.new(0, 0, -1)
	local function sameVector(a: Vector3, b: Vector3): boolean
		return (a - b).Magnitude < 1e-6
	end
	check(
		"flatDirection ignora la altura",
		sameVector(
			SkillRules.flatDirection(Vector3.zero, Vector3.new(10, 5, 0), look),
			Vector3.new(1, 0, 0)
		)
	)
	check(
		"flatDirection usa el respaldo",
		sameVector(
			SkillRules.flatDirection(Vector3.zero, Vector3.zero, Vector3.new(0, 0, -2)),
			Vector3.new(0, 0, -1)
		)
	)
	check(
		"flatDirection sin respaldo válido",
		sameVector(
			SkillRules.flatDirection(Vector3.zero, Vector3.new(0, 9, 0), Vector3.zero),
			Vector3.new(0, 0, -1)
		)
	)

	local function checkCone(tx: number, tz: number, range: number, degrees: number, want: boolean)
		local target = Vector3.new(tx, 0, tz)
		check(
			`inCone ({tx}, {tz}) {range} {degrees}`,
			SkillRules.inCone(Vector3.zero, look, target, range, degrees) == want
		)
	end
	checkCone(0, -10, 30, 60, true)
	checkCone(0, 10, 30, 60, false)
	checkCone(10, -10, 30, 60, false)
	checkCone(0, -30, 30, 60, true)
	checkCone(0, -31, 30, 60, false)
	checkCone(10, -10, 30, 120, true)
	checkCone(0, 10, 20, 360, true)

	local function c(id: number, tx: number, tz: number): SkillRules.Candidate
		return { id = id, position = Vector3.new(tx, 0, tz) }
	end
	local picked =
		SkillRules.pickInCone(Vector3.zero, look, { c(1, 0, -20), c(2, 0, -5), c(3, 0, 5) }, 30, 60)
	check(
		"pickInCone del más cercano al más lejano",
		#picked == 2 and picked[1] == 2 and picked[2] == 1
	)
	local tied = SkillRules.pickInCone(Vector3.zero, look, { c(2, 0, -5), c(1, 0, -5) }, 30, 60)
	check("pickInCone empate menor id", #tied == 2 and tied[1] == 1 and tied[2] == 2)

	check(
		"pushVelocity distancia / tiempo",
		sameVector(SkillRules.pushVelocity(8, 0.25, Vector3.new(1, 0, 0)), Vector3.new(32, 0, 0))
	)
	check(
		"pushVelocity sin duración",
		SkillRules.pushVelocity(8, 0, Vector3.new(1, 0, 0)) == Vector3.zero
	)

	-- Estampida (5.2)
	for _, case in { { 1, 12 }, { 2, 11 }, { 5, 8 }, { 8, 8 }, { 100, 8 } } do
		check(`crossTime {case[1]}`, StampedeRules.crossTime(case[1], 12, 1, 8) == case[2])
	end

	check("targetZone 1", StampedeRules.targetZone(1) == "ZonaB")
	check("targetZone 2", StampedeRules.targetZone(2) == "ZonaA")
	check("targetZone 7", StampedeRules.targetZone(7) == "ZonaB")

	local zoneSize = Vector3.new(16, 12, 100)
	local zoneA: StampedeRules.Zone = { cframe = CFrame.new(252, 7, 0), size = zoneSize }
	local zoneB: StampedeRules.Zone = { cframe = CFrame.new(348, 7, 0), size = zoneSize }
	local turned: StampedeRules.Zone =
		{ cframe = CFrame.Angles(0, math.rad(90), 0), size = zoneSize }

	local function checkInside(
		label: string,
		zone: StampedeRules.Zone,
		position: Vector3,
		want: boolean
	)
		check(`isInside {label} {position}`, StampedeRules.isInside(zone, position) == want)
	end
	checkInside("A", zoneA, Vector3.new(252, 4, 0), true)
	checkInside("A borde", zoneA, Vector3.new(260, 4, 0), true)
	checkInside("A", zoneA, Vector3.new(261, 4, 0), false)
	checkInside("A", zoneA, Vector3.new(252, 4, 51), false)
	checkInside("A altura", zoneA, Vector3.new(252, 40, 0), true)
	checkInside("girada", turned, Vector3.new(40, 0, 0), true)
	checkInside("girada", turned, Vector3.new(0, 0, 40), false)

	local function samePoint(a: Vector3?, b: Vector3): boolean
		return a ~= nil and (a - b).Magnitude < 1e-3
	end
	local towards = Vector3.new(300, 4, 0)
	check(
		"pushOut zona A",
		samePoint(
			StampedeRules.pushOut(zoneA, Vector3.new(255, 4, 10), towards, 2),
			Vector3.new(262, 4, 10)
		)
	)
	check(
		"pushOut zona B",
		samePoint(
			StampedeRules.pushOut(zoneB, Vector3.new(345, 4, -5), towards, 2),
			Vector3.new(338, 4, -5)
		)
	)
	check(
		"pushOut fuera es nil",
		StampedeRules.pushOut(zoneA, Vector3.new(270, 4, 0), towards, 2) == nil
	)
	-- Si `towards` es el centro de la zona no hay lado preferido: igual debe salir.
	check(
		"pushOut hacia el centro",
		samePoint(
			StampedeRules.pushOut(zoneA, Vector3.new(255, 4, 10), Vector3.new(252, 4, 0), 2),
			Vector3.new(262, 4, 10)
		)
	)

	local function pushedIn(zone: StampedeRules.Zone, position: Vector3, margin: number): Vector3?
		return StampedeRules.pushIn(zone, position, margin)
	end
	check("pushIn dentro es nil", pushedIn(zoneA, Vector3.new(255, 4, 10), 2) == nil)
	check("pushIn borde es nil", pushedIn(zoneA, Vector3.new(260, 4, 0), 2) == nil)
	check(
		"pushIn un lado",
		samePoint(pushedIn(zoneA, Vector3.new(270, 4, 10), 2), Vector3.new(258, 4, 10))
	)
	check(
		"pushIn esquina",
		samePoint(pushedIn(zoneA, Vector3.new(230, 4, 70), 2), Vector3.new(246, 4, 48))
	)
	check(
		"pushIn girada",
		samePoint(pushedIn(turned, Vector3.new(0, 0, 40), 2), Vector3.new(0, 0, 6))
	)
	check(
		"pushIn margen enorme",
		samePoint(pushedIn(zoneA, Vector3.new(270, 4, 10), 20), Vector3.new(252, 4, 10))
	)

	local lowest = StampedeRules.randomPointIn(zoneA, 3, 3, function(a: number, _: number): number
		return a
	end)
	check("randomPointIn mínimo", samePoint(lowest, Vector3.new(247, 4, -47)))
	local highest = StampedeRules.randomPointIn(zoneA, 3, 3, function(_: number, b: number): number
		return b
	end)
	check("randomPointIn máximo", samePoint(highest, Vector3.new(257, 4, 47)))

	-- Prórroga: ahora, fin del tiempo, agarres abiertos, último con agarres; 4 s y tope 10 s.
	local function checkEnd(now: number, open: number, lastOpen: number?, want: boolean)
		check(
			`shouldEndCross {now} {open} {lastOpen}`,
			StampedeRules.shouldEndCross(now, 10, open, lastOpen, 4, 10) == want
		)
	end
	checkEnd(10, 0, nil, true)
	checkEnd(10, 1, 10, false)
	checkEnd(13, 0, 12, false)
	checkEnd(16, 0, 12, true)
	checkEnd(20, 1, 20, true)
	checkEnd(19.9, 1, 19.9, false)

	check("llegaron todos", StampedeRules.everyoneArrived(3, 3))
	check("falta uno por llegar", not StampedeRules.everyoneArrived(3, 2))
	check("sin humanos no hay llegada", not StampedeRules.everyoneArrived(0, 0))

	local function checkWinner(humans: number, zombies: number, done: boolean, want: string?)
		check(
			`getWinner {humans} {zombies} {done}`,
			StampedeRules.getWinner(humans, zombies, done) == want
		)
	end
	checkWinner(0, 1, false, "Zombies")
	checkWinner(2, 0, false, "Humanos")
	checkWinner(1, 1, false, "Humanos")
	checkWinner(2, 1, false, nil)
	checkWinner(2, 1, true, "Humanos")
	checkWinner(0, 1, true, "Zombies")

	-- Elegir el modo: modo anterior, jugadores, mínimo y modo forzado.
	local function checkMode(
		previous: StampedeRules.Mode?,
		players: number,
		forced: StampedeRules.Mode?,
		want: StampedeRules.Mode
	)
		check(
			`pickMode {previous} {players} {forced}`,
			StampedeRules.pickMode(previous, players, 3, forced) == want
		)
	end
	checkMode(nil, 3, nil, "Infection")
	checkMode("Infection", 3, nil, "Stampede")
	checkMode("Stampede", 5, nil, "Infection")
	checkMode("Infection", 2, nil, "Infection")
	checkMode(nil, 5, "Stampede", "Stampede")
	checkMode("Stampede", 5, "Stampede", "Stampede")
	checkMode("Infection", 5, "Infection", "Infection")
	checkMode(nil, 2, "Stampede", "Infection")

	-- Textos del HUD (5.2). `over` cambia solo lo que cada caso necesita.
	local function hud(over: { [string]: any }): string
		local state: { [string]: any } = {
			phase = "Round",
			timeLeft = 0,
			playerCount = 3,
			minPlayers = 2,
			humansLeft = 3,
			winner = "",
			lastSurvivor = "",
			mode = "Stampede",
			crossNumber = 0,
			maxCrosses = 8,
			crossTarget = "",
		}
		for key, value in over do
			state[key] = value
		end
		return HudText.build((state :: any) :: HudText.HudState)
	end

	local function checkHud(name: string, over: { [string]: any }, want: string)
		check(`hud {name}`, hud(over) == want)
	end
	checkHud("lobby sin modo", { phase = "Lobby", playerCount = 1 }, "Esperando jugadores (1/2)")
	checkHud(
		"intermedio Estampida",
		{ phase = "Intermission", timeLeft = 10 },
		"Modo Estampida · Empieza en 10"
	)
	checkHud(
		"intermedio Infección",
		{ phase = "Intermission", timeLeft = 10, mode = "Infection" },
		"Modo Infección · Empieza en 10"
	)
	checkHud(
		"intermedio sin modo",
		{ phase = "Intermission", timeLeft = 10, mode = "" },
		"Empieza en 10"
	)
	checkHud(
		"ventaja Estampida",
		{ phase = "HeadStart", timeLeft = 7 },
		"Estampida: el silbato suena en 7"
	)
	checkHud(
		"ventaja Infección",
		{ phase = "HeadStart", timeLeft = 7, mode = "Infection" },
		"¡Corre! Los zombies salen en 7"
	)
	checkHud(
		"cruce",
		{ crossNumber = 2, crossTarget = "ZonaA", timeLeft = 11 },
		"Cruce 2/8 · ¡A la zona AZUL! 0:11 · Humanos 3"
	)
	checkHud("descanso", { timeLeft = 5 }, "Descanso 5 · Humanos 3")
	checkHud("ronda Infección", { timeLeft = 100, mode = "Infection" }, "Tiempo 1:40 · Humanos 3")
	checkHud(
		"último en pie",
		{ phase = "Results", winner = "Humanos", humansLeft = 1, lastSurvivor = "Ana" },
		"¡Ana gana: último en pie!"
	)
	checkHud(
		"ganan varios humanos",
		{ phase = "Results", winner = "Humanos", humansLeft = 3 },
		"¡Ganan los humanos! Sobrevivientes: 3"
	)
	-- Tarjeta de arriba (pantalla v2): título, texto grande y si se ven los conteos.
	local function checkCard(
		name: string,
		over: { [string]: any },
		title: string,
		main: string,
		counts: boolean
	)
		local state: { [string]: any } = {
			phase = "Round",
			timeLeft = 0,
			playerCount = 3,
			minPlayers = 2,
			humansLeft = 3,
			winner = "",
			lastSurvivor = "",
			mode = "Stampede",
			crossNumber = 0,
			maxCrosses = 8,
			crossTarget = "",
		}
		for key, value in over do
			state[key] = value
		end
		local gotTitle, gotMain, gotCounts = HudText.card((state :: any) :: HudText.HudState)
		check(`card {name}`, gotTitle == title and gotMain == main and gotCounts == counts)
	end
	checkCard("lobby", { phase = "Lobby", playerCount = 1 }, "ESPERANDO JUGADORES", "1/2", false)
	checkCard(
		"votación",
		{ phase = "Intermission", timeLeft = 20, mode = "" },
		"¡VOTA EL MAPA!",
		"0:20",
		false
	)
	checkCard(
		"intermedio Infección",
		{ phase = "Intermission", timeLeft = 10, mode = "Infection" },
		"MODO INFECCIÓN",
		"0:10",
		false
	)
	checkCard(
		"cruce",
		{ crossNumber = 2, crossTarget = "ZonaB", timeLeft = 11 },
		"CRUCE 2/8 → NARANJA",
		"0:11",
		true
	)
	checkCard("descanso", { timeLeft = 5 }, "DESCANSO", "0:05", true)
	checkCard(
		"ronda Infección",
		{ timeLeft = 100, mode = "Infection" },
		"¡SOBREVIVE!",
		"1:40",
		true
	)
	checkCard(
		"último en pie",
		{ phase = "Results", winner = "Humanos", humansLeft = 1, lastSurvivor = "Ana" },
		"FIN DE LA RONDA",
		"¡Gana Ana!",
		false
	)
	check("zoneLabel ZonaA", HudText.zoneLabel("ZonaA") == "AZUL")
	check("zoneLabel ZonaB", HudText.zoneLabel("ZonaB") == "NARANJA")
	check("zoneLabel vacío", HudText.zoneLabel("") == "")

	-- Datos (4.4)
	local function skillFor(side: string, id: string): boolean
		return (side == "Humano" and (id == "Water" or id == "Pusher"))
			or (side == "Zombie" and (id == "Leap" or id == "Roar"))
	end
	local function fresh(): DataRules.ProfileData
		return DataRules.template("Water", "Leap")
	end

	local profile = fresh()
	check(
		"template valores iniciales",
		profile.SchemaVersion == 2
			and profile.Coins == 0
			and profile.RoundsWon == 0
			and profile.Infections == 0
			and profile.WelcomeClaimed == false
	)
	check(
		"template habilidades gratis",
		profile.EquippedSkill.Humano == "Water" and profile.EquippedSkill.Zombie == "Leap"
	)
	check(
		"template sin skins",
		profile.EquippedSkin.Humano == "" and next(profile.Inventory.Skins) == nil
	)
	check("template tablas nuevas", fresh().Inventory.Skins ~= fresh().Inventory.Skins)

	local function checkStore(isStudio: boolean, gameId: number, productionId: number, want: string)
		check(
			`storeName {isStudio} {gameId} {productionId}`,
			DataRules.storeName("PlayerData", isStudio, gameId, productionId) == want
		)
	end
	checkStore(true, 0, 0, "PlayerData_DEV")
	checkStore(false, 10782036987, 0, "PlayerData_DEV")
	checkStore(false, 123, 123, "PlayerData")
	checkStore(true, 123, 123, "PlayerData_DEV")
	checkStore(false, 5, 123, "PlayerData_DEV")

	local function checkGrant(amount: unknown, want: boolean)
		check(
			`isValidGrant {typeof(amount)} {amount}`,
			DataRules.isValidGrant(amount, 1000) == want
		)
	end
	checkGrant(15, true)
	checkGrant(1000, true)
	checkGrant(1001, false)
	checkGrant(0, false)
	checkGrant(-5, false)
	checkGrant(1.5, false)
	checkGrant(0 / 0, false)
	checkGrant(math.huge, false)
	checkGrant("15", false)

	-- Cambia un campo del perfil, lo sanea y devuelve el perfil y cuántos arreglos hubo.
	local function sanitized(change: (data: any) -> ()): (any, number)
		local data = fresh() :: any
		change(data)
		local fixes = DataRules.sanitize(data, fresh(), skillFor)
		return data, fixes
	end
	local function checkField(name: string, key: string, value: unknown, want: unknown)
		local data = sanitized(function(d)
			d[key] = value
		end)
		check(`sanitize {name}`, data[key] == want)
	end

	local _, noFixes = sanitized(function(_) end)
	check("sanitize sin cambios", noFixes == 0)
	local negative, negativeFixes = sanitized(function(d)
		d.Coins = -3
	end)
	check("sanitize Coins negativo", negative.Coins == 0 and negativeFixes >= 1)
	checkField("Coins NaN", "Coins", 0 / 0, 0)
	checkField("Coins decimal", "Coins", 12.7, 12)
	checkField("Coins texto", "Coins", "x", 0)
	checkField("Coins sobre el tope", "Coins", 2e9, 1e9)
	checkField("RoundsWon infinito", "RoundsWon", math.huge, 0)
	checkField("WelcomeClaimed texto", "WelcomeClaimed", "si", false)
	checkField("TutorialDone texto", "TutorialDone", "si", false)
	checkField("TutorialDone hecho", "TutorialDone", true, true)
	checkField("SchemaVersion vieja", "SchemaVersion", 1, 2)
	local skills = sanitized(function(d)
		d.EquippedSkill.Humano = "Roar"
		d.EquippedSkill.Zombie = "Roar"
	end)
	check(
		"sanitize habilidad del otro bando",
		skills.EquippedSkill.Humano == "Water" and skills.EquippedSkill.Zombie == "Roar"
	)
	local inventory = sanitized(function(d)
		d.Inventory.Skins = { Uniforme = true, Otra = "si" }
	end)
	check(
		"sanitize inventario",
		inventory.Inventory.Skins.Uniforme == true and inventory.Inventory.Skins.Otra == nil
	)

	-- Zombies coleccionables (4.14)
	local collection = sanitized(function(d)
		d.Zombies = { Karateka = 3, Malo = -1, Raro = "si", Medio = 1.5 }
	end)
	check(
		"sanitize zombies",
		collection.Zombies.Karateka == 3
			and collection.Zombies.Malo == nil
			and collection.Zombies.Raro == nil
			and collection.Zombies.Medio == nil
	)
	local oldProfile, oldFixes = sanitized(function(d)
		d.Zombies = nil
	end)
	check("sanitize perfil sin zombies", typeof(oldProfile.Zombies) == "table" and oldFixes >= 1)

	check("zombies: ORDER completo", #Collectibles.ORDER > 0)
	local listed = 0
	for id, info in Collectibles.LIST do
		listed += 1
		check(`zombie {id} en ORDER`, table.find(Collectibles.ORDER, id) ~= nil)
		check(`zombie {id} con rareza`, Collectibles.RARITIES[info.rarity] ~= nil)
		check(`zombie {id} id corto`, #id <= DataRules.ID_MAX_LENGTH)
	end
	check("zombies: sin repetidos en ORDER", listed == #Collectibles.ORDER)
	local weights = 0
	for _, rarity in Collectibles.RARITIES do
		weights += rarity.weight
	end
	check("rarezas suman 100", weights == 100)
	local chances = Collectibles.chances(Collectibles.ORDER)
	local chanceSum = 0
	for _, chance in chances do
		chanceSum += chance
	end
	check("probabilidades suman 1", math.abs(chanceSum - 1) < 1e-6)
	check("Karateka 60 de 90", math.abs(chances.Karateka - 60 / 90) < 1e-6)
	check("pick al inicio", Collectibles.pick(Collectibles.ORDER, 0) == "Karateka")
	check("pick al final", Collectibles.pick(Collectibles.ORDER, 1) == "Guerrero")
	check("pick con uno", Collectibles.pick({ "Guerrero" }, 0.5) == "Guerrero")
	check("pick sin nadie", Collectibles.pick({}, 0.5) == nil)
	check("get desconocido", Collectibles.get("Nadie") == nil and Collectibles.get(4) == nil)
	for copies, want in { [0] = 0, [1] = 1, [2] = 1, [3] = 2, [8] = 2, [9] = 3, [40] = 3 } do
		check(`nivel con {copies} copias`, Collectibles.level(copies) == want)
	end
	check("texto nuevo", (Collectibles.wonText("Karateka", 1)) == "¡ZOMBIE NUEVO!")
	check("texto repetido", (Collectibles.wonText("Karateka", 2)) == "¡OTRA VEZ!")
	check("texto dorado", (Collectibles.wonText("Karateka", 3)) == "¡AHORA ES DORADO!")
	check("texto progreso", select(3, Collectibles.wonText("Karateka", 2)) == "2 de 3 para DORADO")
	check("texto al tope", select(3, Collectibles.wonText("Karateka", 12)) == "Ya tienes 12")

	-- Humanos del mapa (4.14)
	check("humanos con 1 jugador", HumanNpcRules.count(1, 3, 3, 7) == 3)
	check("humanos con 6 jugadores", HumanNpcRules.count(6, 3, 3, 7) == 5)
	check("humanos con tope", HumanNpcRules.count(30, 3, 3, 7) == 7)
	local flee = HumanNpcRules.fleePoints(Vector3.new(10, 2, 0), Vector3.zero, 30)
	check("huir: primero derecho", (flee[1] - Vector3.new(40, 2, 0)).Magnitude < 0.01)
	local fleeDistance = true
	for _, point in flee do
		fleeDistance = fleeDistance
			and math.abs((point - Vector3.new(10, 2, 0)).Magnitude - 30) < 0.01
	end
	check("huir: misma distancia", fleeDistance)
	local stacked = HumanNpcRules.fleePoints(Vector3.zero, Vector3.zero, 30)[1]
	check("huir: encimados sin NaN", stacked == stacked)
	check("tope: sin contar", HumanNpcRules.canTake(nil, 2))
	check("tope: falta uno", HumanNpcRules.canTake(1, 2))
	check("tope: lleno", not HumanNpcRules.canTake(2, 2))

	-- Monedas (4.5)
	local function checkStep(from: Vector3, to: Vector3, want: number)
		check(`horizontalStep {from} -> {to}`, RewardRules.horizontalStep(from, to, 60) == want)
	end
	checkStep(Vector3.new(0, 0, 0), Vector3.new(3, 10, 4), 5) -- la altura no cuenta
	checkStep(Vector3.new(0, 0, 0), Vector3.new(60, 0, 0), 60) -- el borde cuenta
	checkStep(Vector3.new(0, 0, 0), Vector3.new(100, 0, 0), 0) -- teletransporte
	checkStep(Vector3.new(7, 2, 7), Vector3.new(7, 2, 7), 0)

	local function checkCapped(paidCount: number, want: number)
		check(`cappedAmount {paidCount}`, RewardRules.cappedAmount(paidCount, 4, 15) == want)
	end
	checkCapped(0, 15)
	checkCapped(3, 15)
	checkCapped(4, 0)
	checkCapped(10, 0)

	local function checkSurvive(isHuman: boolean, isAlive: boolean, moved: number, want: boolean)
		check(
			`shouldPaySurvive {isHuman} {isAlive} {moved}`,
			RewardRules.shouldPaySurvive(isHuman, isAlive, moved, 8) == want
		)
	end
	checkSurvive(true, true, 8, true)
	checkSurvive(true, true, 7.9, false)
	checkSurvive(false, true, 50, false)
	checkSurvive(true, false, 50, false)

	local endValues = { roundCoins = 10, humanWinCoins = 20, zombieWinCoins = 10 }
	local function checkPayout(
		name: string,
		endInput: RewardRules.EndInput,
		wantRound: number,
		wantWin: number
	)
		local payout = RewardRules.endOfRound(endInput, endValues)
		check(`endOfRound {name}`, payout.round == wantRound and payout.win == wantWin)
	end
	checkPayout(
		"sobreviviente, Humanos",
		{ moved = true, isSurvivor = true, isZombie = false, winner = "Humanos" },
		10,
		20
	)
	checkPayout(
		"sobreviviente quieto, Humanos",
		{ moved = false, isSurvivor = true, isZombie = false, winner = "Humanos" },
		0,
		20
	)
	checkPayout(
		"zombie, Humanos",
		{ moved = true, isSurvivor = false, isZombie = true, winner = "Humanos" },
		10,
		0
	)
	checkPayout(
		"zombie, Zombies",
		{ moved = true, isSurvivor = false, isZombie = true, winner = "Zombies" },
		10,
		10
	)
	checkPayout(
		"zombie quieto, Zombies",
		{ moved = false, isSurvivor = false, isZombie = true, winner = "Zombies" },
		0,
		10
	)
	checkPayout(
		"ni sobreviviente ni zombie, Humanos",
		{ moved = true, isSurvivor = false, isZombie = false, winner = "Humanos" },
		10,
		0
	)

	local function checkBonus(earned: number, isMember: boolean, percent: number, want: number)
		check(
			`groupBonus {earned} {isMember} {percent}`,
			RewardRules.groupBonus(earned, isMember, percent) == want
		)
	end
	checkBonus(45, true, 10, 4)
	checkBonus(45, false, 10, 0)
	checkBonus(9, true, 10, 0)
	checkBonus(0, true, 10, 0)
	checkBonus(100, true, 0, 0)
	checkBonus(100, true, 10, 10)

	check("formatCoins 0", HudText.formatCoins(0) == "0")
	check("formatCoins 999", HudText.formatCoins(999) == "999")
	check("formatCoins 1000", HudText.formatCoins(1000) == "1.000")
	check("formatCoins millones", HudText.formatCoins(1234567) == "1.234.567")
	check("formatCoins decimales", HudText.formatCoins(12.9) == "12")
	check("formatCoins negativo", HudText.formatCoins(-5) == "0")
	check("formatCoins NaN", HudText.formatCoins(0 / 0) == "0")
	check("coinGain 15", HudText.coinGain(15) == "+15")
	check("coinGain 1000", HudText.coinGain(1000) == "+1.000")

	-- Tienda (4.6)
	local items = Config.SHOP_ITEMS

	local function testSkin(side: ShopRules.Side, price: number): ShopRules.ItemInfo
		return {
			kind = "Skin",
			side = side,
			price = price,
			label = "Prueba",
			color = Color3.new(1, 1, 1),
		}
	end
	local testItems: { [string]: ShopRules.ItemInfo } = {
		Water = items.Water,
		Pusher = items.Pusher,
		TestHumanSkin = testSkin("Humano", 100),
		TestHumanSkin2 = testSkin("Humano", 250),
		TestZombieSkin = testSkin("Zombie", 250),
	}

	check("isShopOpen Lobby", ShopRules.isShopOpen("Lobby"))
	check("isShopOpen Intermission", ShopRules.isShopOpen("Intermission"))
	check("isShopOpen Results", ShopRules.isShopOpen("Results"))
	check("isShopOpen HeadStart", not ShopRules.isShopOpen("HeadStart"))
	check("isShopOpen Round", not ShopRules.isShopOpen("Round"))
	check("isShopOpen nil", not ShopRules.isShopOpen(nil))

	local foundId, foundItem = ShopRules.findItem("TestHumanSkin", testItems, 32)
	check(
		"findItem TestHumanSkin",
		foundId == "TestHumanSkin" and foundItem ~= nil and foundItem.kind == "Skin"
	)
	check("findItem inexistente", ShopRules.findItem("Nope", testItems, 32) == nil)
	check("findItem no texto", ShopRules.findItem(123, testItems, 32) == nil)
	check("findItem muy largo", ShopRules.findItem(string.rep("a", 33), testItems, 32) == nil)
	check("findItem __index", ShopRules.findItem("__index", testItems, 32) == nil)

	check("isOwned gratis", ShopRules.isOwned(items.Water, false))
	check("isOwned de pago sin tener", not ShopRules.isOwned(items.Pusher, false))
	check("isOwned de pago con tener", ShopRules.isOwned(items.Pusher, true))

	check("canBuy sin artículo", ShopRules.canBuy(nil, false, 500) == "Unknown")
	check("canBuy sin datos", ShopRules.canBuy(testItems.TestHumanSkin, false, nil) == "NoData")
	check("canBuy ya tiene", ShopRules.canBuy(testItems.TestHumanSkin, true, 500) == "Owned")
	check("canBuy sin monedas", ShopRules.canBuy(testItems.TestHumanSkin, false, 99) == "NotEnough")
	check("canBuy justo", ShopRules.canBuy(testItems.TestHumanSkin, false, 100) == "Ok")

	check("canEquip sin artículo", ShopRules.canEquip(nil, true) == "Unknown")
	check("canEquip sin tenerla", ShopRules.canEquip(testItems.TestZombieSkin, false) == "NotOwned")
	check("canEquip teniéndola", ShopRules.canEquip(testItems.TestZombieSkin, true) == "Ok")

	check("nextSkin equipar", ShopRules.nextSkin("", "TestHumanSkin") == "TestHumanSkin")
	check("nextSkin quitar", ShopRules.nextSkin("TestHumanSkin", "TestHumanSkin") == "")

	local function ownsTestSkin(id: string): boolean
		return id == "TestHumanSkin"
	end
	local function ownsAll(_id: string): boolean
		return true
	end
	check(
		"validEquipped skin válida",
		ShopRules.validEquipped(testItems, "Skin", "Humano", "TestHumanSkin", ownsTestSkin, "")
			== "TestHumanSkin"
	)
	check(
		"validEquipped skin sin tenerla",
		ShopRules.validEquipped(testItems, "Skin", "Humano", "TestHumanSkin2", ownsTestSkin, "")
			== ""
	)
	check(
		"validEquipped otro bando",
		ShopRules.validEquipped(testItems, "Skin", "Humano", "TestZombieSkin", ownsAll, "") == ""
	)
	check(
		"validEquipped habilidad válida",
		ShopRules.validEquipped(testItems, "Skill", "Humano", "Pusher", ownsTestSkin, "Water")
			== "Water"
	)
	check(
		"validEquipped otro tipo",
		ShopRules.validEquipped(
			testItems,
			"Skill",
			"Humano",
			"TestHumanSkin",
			ownsTestSkin,
			"Water"
		) == "Water"
	)
	check(
		"validEquipped inexistente",
		ShopRules.validEquipped(testItems, "Skin", "Zombie", "Gone", ownsAll, "") == ""
	)

	check("encodeOwned", ShopRules.encodeOwned({
		Skins = { Uniform = true, Clown = true },
		Skills = { Roar = true },
	}) == "Clown,Roar,Uniform")
	check("encodeOwned vacío", ShopRules.encodeOwned({ Skins = {}, Skills = {} }) == "")
	local decoded = ShopRules.decodeOwned("Clown,Roar")
	check("decodeOwned", decoded.Clown == true and decoded.Roar == true and decoded.Uniform == nil)
	check("decodeOwned no texto", next(ShopRules.decodeOwned(123)) == nil)

	check(
		"cardState Unequip",
		ShopRules.cardState(testItems.TestHumanSkin, true, true, 0) == "Unequip"
	)
	check("cardState Equipped", ShopRules.cardState(items.Water, true, true, 0) == "Equipped")
	check(
		"cardState Equip",
		ShopRules.cardState(testItems.TestHumanSkin, true, false, 0) == "Equip"
	)
	check(
		"cardState Buy",
		ShopRules.cardState(testItems.TestHumanSkin2, false, false, 300) == "Buy"
	)
	check(
		"cardState CantAfford",
		ShopRules.cardState(testItems.TestHumanSkin2, false, false, 249) == "CantAfford"
	)
	check(
		"cardState sin datos",
		ShopRules.cardState(testItems.TestHumanSkin2, false, false, nil) == "CantAfford"
	)

	local itemCount = 0
	for _ in items do
		itemCount += 1
	end
	local orderComplete = #Config.SHOP_ORDER == itemCount
	for _, id in Config.SHOP_ORDER do
		if rawget(items, id) == nil then
			orderComplete = false
		end
	end
	-- 4 habilidades y la skin de prueba (solo para el dueño y sus amigos).
	check("catálogo: orden e ids coinciden", orderComplete and itemCount == 5)

	local skillsMatch = true
	for id, info in items do
		if info.kind == "Skill" then
			local skillInfo = Config.SKILLS[id]
			if skillInfo == nil or skillInfo.side ~= info.side then
				skillsMatch = false
			end
		end
	end
	check("catálogo: habilidades existen con el mismo bando", skillsMatch)

	local onlyTestSkin = true
	for id, info in items do
		if info.kind == "Skin" and id ~= "ZombiePrueba" then
			onlyTestSkin = false
		end
	end
	check("catálogo: sin skins de venta todavía (solo la de prueba)", onlyTestSkin)

	check(
		"catálogo: skin vieja se ignora",
		ShopRules.findItem("Uniform", items, 32) == nil
			and ShopRules.validEquipped(items, "Skin", "Humano", "Uniform", ownsAll, "") == ""
	)

	check(
		"catálogo: primeras habilidades gratis",
		items.Water.price == 0
			and items.Leap.price == 0
			and Config.SKILL_ORDER.Humano[1] == "Water"
			and Config.SKILL_ORDER.Zombie[1] == "Leap"
	)

	-- Skins (4.7)
	local pruebaSkin = Config.SHOP_ITEMS.ZombiePrueba
	check(
		"skins: la de prueba es solo para amigos, gratis, de humano y con modelo",
		pruebaSkin ~= nil
			and pruebaSkin.friendsOnly == true
			and pruebaSkin.price == 0
			and pruebaSkin.side == "Humano"
			and SkinLooks.LOOKS.ZombiePrueba ~= nil
			and SkinLooks.LOOKS.ZombiePrueba.model == "ZombiePrueba"
	)

	if pruebaSkin ~= nil then
		check("canSeeItem prueba sin acceso", not ShopRules.canSeeItem(pruebaSkin, false))
		check("canSeeItem prueba con acceso", ShopRules.canSeeItem(pruebaSkin, true))
	end
	check("canSeeItem normal sin acceso", ShopRules.canSeeItem(Config.SHOP_ITEMS.Water, false))

	local regionCases: { { name: string, want: string? } } = {
		{ name = "Head", want = "Head" },
		{ name = "UpperTorso", want = "Torso" },
		{ name = "Torso", want = "Torso" },
		{ name = "LeftHand", want = "Hands" },
		{ name = "RightLowerArm", want = "Arms" },
		{ name = "Left Arm", want = "Arms" },
		{ name = "LeftFoot", want = "Legs" },
		{ name = "Right Leg", want = "Legs" },
		{ name = "HumanoidRootPart", want = nil },
	}
	for _, case in regionCases do
		check(`skins: regionOf {case.name}`, SkinLooks.regionOf(case.name) == case.want)
	end

	local looksMatch = true
	local skinCount = 0
	for id, info in Config.SHOP_ITEMS do
		if info.kind == "Skin" then
			skinCount += 1
			if SkinLooks.LOOKS[id] == nil then
				looksMatch = false
			end
		end
	end
	local looksCount = 0
	for _ in SkinLooks.LOOKS do
		looksCount += 1
	end
	check("skins: un aspecto por cada skin del catálogo", looksMatch and looksCount == skinCount)

	local zombiesGreen = true
	for id, info in Config.SHOP_ITEMS do
		if info.kind == "Skin" and info.side == "Zombie" then
			local skinLook = SkinLooks.LOOKS[id]
			local hands = skinLook and skinLook.colors.Hands
			local head = skinLook and skinLook.colors.Head
			if hands ~= SkinLooks.ZOMBIE_GREEN and head ~= SkinLooks.ZOMBIE_GREEN then
				zombiesGreen = false
			end
		end
	end
	check("skins: los zombies conservan algo verde", zombiesGreen)

	local partsOk = true
	for _, skinLookItem in SkinLooks.LOOKS do
		for _, part in skinLookItem.parts do
			local size = part.size
			if size.X > 3 or size.Y > 3 or size.Z > 3 then
				partsOk = false
			end
			local t = part.transparency
			if t ~= nil and (t < 0 or t > 1) then
				partsOk = false
			end
		end
	end
	check("skins: piezas pequeñas y transparencia válida", partsOk)

	-- Cuerpo de bloques para las skins con modelo
	local avatar = Instance.new("HumanoidDescription")
	avatar.Torso = 86500008
	avatar.RightLeg = 86500078
	avatar.HeightScale = 0.9
	avatar.ProportionScale = 1
	avatar.HatAccessory = "48474313"
	local block = SkinLooks.toBlockBody(avatar)
	check(
		"skins: toBlockBody pone el cuerpo básico",
		block.Head == 0
			and block.Torso == 0
			and block.LeftArm == 0
			and block.RightArm == 0
			and block.LeftLeg == 0
			and block.RightLeg == 0
	)
	check(
		"skins: toBlockBody usa tamaño normal",
		block.HeightScale == 1 and block.BodyTypeScale == 0 and block.ProportionScale == 0
	)
	check("skins: toBlockBody conserva los accesorios", block.HatAccessory == "48474313")
	check(
		"skins: toBlockBody no toca el original",
		avatar.Torso == 86500008 and avatar.ProportionScale == 1
	)

	-- Botón AGARRAR (más emoción)
	local grabBase: GrabRules.GrabRequestInfo = {
		active = true,
		rol = "Zombie",
		state = "Libre",
		busy = false,
		cooldownUntil = nil,
		now = 10,
		safe = false,
	}
	local function grabWith(over: { [string]: any }): GrabRules.GrabRequestInfo
		local info: { [string]: any } = table.clone(grabBase :: any)
		for key, value in over do
			info[key] = value
		end
		return info :: any
	end
	check("checkGrabRequest Ok", GrabRules.checkGrabRequest(grabBase) == "Ok")
	check(
		"checkGrabRequest ronda inactiva",
		GrabRules.checkGrabRequest(grabWith({ active = false })) == "NotActive"
	)
	check(
		"checkGrabRequest humano",
		GrabRules.checkGrabRequest(grabWith({ rol = "Humano" })) == "NotZombie"
	)
	local noRol = grabWith({})
	noRol.rol = nil
	check("checkGrabRequest sin rol", GrabRules.checkGrabRequest(noRol) == "NotZombie")
	check(
		"checkGrabRequest aturdido",
		GrabRules.checkGrabRequest(grabWith({ state = "Aturdido" })) == "BadState"
	)
	check(
		"checkGrabRequest agarrando",
		GrabRules.checkGrabRequest(grabWith({ state = "Agarrando" })) == "BadState"
	)
	check(
		"checkGrabRequest ocupado",
		GrabRules.checkGrabRequest(grabWith({ busy = true })) == "Busy"
	)
	check(
		"checkGrabRequest en espera",
		GrabRules.checkGrabRequest(grabWith({ cooldownUntil = 10.4 })) == "Cooldown"
	)
	check(
		"checkGrabRequest borde de la espera",
		GrabRules.checkGrabRequest(grabWith({ cooldownUntil = 10 })) == "Ok"
	)
	check(
		"checkGrabRequest zona segura",
		GrabRules.checkGrabRequest(grabWith({ safe = true })) == "Safe"
	)
	check(
		"checkGrabRequest el orden manda",
		GrabRules.checkGrabRequest(grabWith({ active = false, rol = "Humano" })) == "NotActive"
	)

	-- Sprint (más emoción)
	local sprintTuning: SprintRules.SprintTuning =
		{ drainTime = 4, regenDelay = 1, regenTime = 5, minStart = 0.15 }
	local function sprintNear(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end
	local function sprintSame(a: SprintRules.SprintState, b: SprintRules.SprintState): boolean
		return a.stamina == b.stamina
			and a.sprinting == b.sprinting
			and a.waitLeft == b.waitLeft
			and a.locked == b.locked
	end
	local fullState = SprintRules.full()
	check(
		"sprint full",
		fullState.stamina == 1
			and fullState.sprinting == false
			and fullState.waitLeft == 0
			and fullState.locked == false
	)
	local pressed = SprintRules.press(fullState, true, sprintTuning)
	check("sprint press empieza a correr", pressed.sprinting == true)
	check("sprint press no modifica el original", fullState.sprinting == false)
	check(
		"sprint step 1 s gasta un cuarto",
		sprintNear(SprintRules.step(pressed, 1, sprintTuning).stamina, 0.75)
	)
	local emptied = SprintRules.step(pressed, 4, sprintTuning)
	check("sprint vacío stamina 0", emptied.stamina == 0)
	check("sprint vacío deja de correr", emptied.sprinting == false)
	check("sprint vacío bloquea", emptied.locked == true)
	check("sprint vacío espera", sprintNear(emptied.waitLeft, 1))
	check(
		"sprint vacío no vuelve a correr",
		SprintRules.press(emptied, true, sprintTuning).sprinting == false
	)
	-- Rugido: deja sin energía, sin correr y sin recargar durante la espera.
	local exhausted = SprintRules.exhaust(3)
	check(
		"sprint exhaust vacía y espera",
		exhausted.stamina == 0 and exhausted.sprinting == false and exhausted.waitLeft == 3
	)
	check(
		"sprint exhaust no deja correr",
		SprintRules.press(exhausted, true, sprintTuning).sprinting == false
	)
	check(
		"sprint exhaust no recarga en la espera",
		SprintRules.step(exhausted, 2.9, sprintTuning).stamina == 0
	)
	check("sprint exhaust espera negativa = 0", SprintRules.exhaust(-1).waitLeft == 0)
	local released = SprintRules.press(emptied, false, sprintTuning)
	check("sprint soltar desbloquea", released.locked == false)
	check("sprint soltar conserva la espera", sprintNear(released.waitLeft, 1))
	local half = SprintRules.step(pressed, 2, sprintTuning)
	local halfOff = SprintRules.press(half, false, sprintTuning)
	check("sprint soltar a medias", halfOff.sprinting == false and sprintNear(halfOff.waitLeft, 1))
	local wait1 = SprintRules.step(halfOff, 0.5, sprintTuning)
	check(
		"sprint espera antes de recargar",
		sprintNear(wait1.stamina, 0.5) and sprintNear(wait1.waitLeft, 0.5)
	)
	local wait2 = SprintRules.step(wait1, 0.5, sprintTuning)
	check(
		"sprint fin de la espera",
		sprintNear(wait2.waitLeft, 0) and sprintNear(wait2.stamina, 0.5)
	)
	check(
		"sprint recarga completa",
		sprintNear(SprintRules.step(wait2, 2.5, sprintTuning).stamina, 1.0)
	)
	local almostFull: SprintRules.SprintState =
		{ stamina = 0.9, sprinting = false, waitLeft = 0, locked = false }
	check("sprint recarga con tope", SprintRules.step(almostFull, 10, sprintTuning).stamina == 1)
	local noStamina: SprintRules.SprintState =
		{ stamina = 0, sprinting = false, waitLeft = 0, locked = false }
	check(
		"sprint sin energía no corre",
		SprintRules.press(noStamina, true, sprintTuning).sprinting == false
	)
	local tired: SprintRules.SprintState =
		{ stamina = 0.1, sprinting = false, waitLeft = 0, locked = false }
	check(
		"sprint con muy poca energía no corre",
		SprintRules.press(tired, true, sprintTuning).sprinting == false
	)
	local rested: SprintRules.SprintState =
		{ stamina = 0.15, sprinting = false, waitLeft = 0, locked = false }
	check(
		"sprint con la energía mínima corre",
		SprintRules.press(rested, true, sprintTuning).sprinting == true
	)
	check("sprint dt cero", sprintSame(SprintRules.step(pressed, 0, sprintTuning), pressed))
	check("sprint dt NaN", sprintSame(SprintRules.step(pressed, 0 / 0, sprintTuning), pressed))
	check("sprint canSprint Libre", SprintRules.canSprint("Libre", true))
	check("sprint canSprint Inmune", SprintRules.canSprint("Inmune", true))
	check("sprint canSprint Aturdido", not SprintRules.canSprint("Aturdido", true))
	check("sprint canSprint Atrapado", not SprintRules.canSprint("Atrapado", true))
	check("sprint canSprint Agarrando", not SprintRules.canSprint("Agarrando", true))
	check("sprint canSprint muerto", not SprintRules.canSprint("Libre", false))
	check("sprint canSprint sin estado", not SprintRules.canSprint(nil, true))
	check("sprint rounded 0.737", sprintNear(SprintRules.rounded(0.737, 0.05), 0.75))
	check("sprint rounded 1.02", SprintRules.rounded(1.02, 0.05) == 1)
	check("sprint rounded negativo", SprintRules.rounded(-0.1, 0.05) == 0)

	do
		local low: SprintRules.SprintState =
			{ stamina = 0.2, sprinting = true, waitLeft = 0, locked = false }
		local topped = SprintRules.topUp(low)
		check(
			"sprint topUp llena sin cortar",
			topped.stamina == 1
				and topped.sprinting == true
				and topped.waitLeft == 0
				and topped.locked == false
		)
		local emptied2: SprintRules.SprintState =
			{ stamina = 0, sprinting = false, waitLeft = 1, locked = true }
		local unblocked = SprintRules.topUp(emptied2)
		check(
			"sprint topUp desbloquea y limpia la espera",
			unblocked.stamina == 1
				and unblocked.sprinting == false
				and unblocked.waitLeft == 0
				and unblocked.locked == false
		)
		check("sprint topUp no modifica el original", low.stamina == 0.2)
	end

	-- Mira (más emoción)
	local aimLook = Vector3.new(0, 0, -1)
	local function aimC(id: number, px: number, py: number, pz: number): AimRules.Candidate
		return { id = id, position = Vector3.new(px, py, pz) }
	end
	local function aimIds(a: { number }, b: { number }): boolean
		if #a ~= #b then
			return false
		end
		for i, v in a do
			if b[i] ~= v then
				return false
			end
		end
		return true
	end
	local aimUnit = AimRules.sanitizeAim(Vector3.new(0, 0, -1), -0.8, 0.1)
	check("aim sanitize unidad", aimUnit ~= nil and (aimUnit - aimLook).Magnitude < 1e-6)
	local sanitizedNear = AimRules.sanitizeAim(Vector3.new(0, 0, -1.05), -0.8, 0.1)
	check(
		"aim sanitize casi unidad",
		sanitizedNear ~= nil and math.abs(sanitizedNear.Magnitude - 1) < 1e-6
	)
	check("aim sanitize largo 2", AimRules.sanitizeAim(Vector3.new(0, 0, -2), -0.8, 0.1) == nil)
	check("aim sanitize cero", AimRules.sanitizeAim(Vector3.zero, -0.8, 0.1) == nil)
	check("aim sanitize NaN", AimRules.sanitizeAim(Vector3.new(0 / 0, 0, -1), -0.8, 0.1) == nil)
	check(
		"aim sanitize infinito",
		AimRules.sanitizeAim(Vector3.new(math.huge, 0, 0), -0.8, 0.1) == nil
	)
	check("aim sanitize hacia abajo", AimRules.sanitizeAim(Vector3.new(0, -1, 0), -0.8, 0.1) == nil)
	check("aim sanitize texto", AimRules.sanitizeAim("x", -0.8, 0.1) == nil)
	check("aim sanitize nil", AimRules.sanitizeAim(nil, -0.8, 0.1) == nil)
	check("aim sanitize tabla", AimRules.sanitizeAim({}, -0.8, 0.1) == nil)
	check("aim isAimMode Round", AimRules.isAimMode("Round", "Humano", "Water", "Libre"))
	check("aim isAimMode HeadStart", AimRules.isAimMode("HeadStart", "Humano", "Water", "Inmune"))
	check(
		"aim isAimMode otra habilidad",
		not AimRules.isAimMode("Round", "Humano", "Pusher", "Libre")
	)
	check("aim isAimMode zombie", not AimRules.isAimMode("Round", "Zombie", "Water", "Libre"))
	check("aim isAimMode lobby", not AimRules.isAimMode("Lobby", "Humano", "Water", "Libre"))
	check("aim isAimMode atrapado", not AimRules.isAimMode("Round", "Humano", "Water", "Atrapado"))
	local function aimNear(list: { AimRules.Candidate }): { number }
		return AimRules.byDistance(Vector3.zero, list, 30)
	end
	check("aim cerca al frente", aimIds(aimNear({ aimC(1, 0, 0, -20) }), { 1 }))
	check("aim cerca también detrás", aimIds(aimNear({ aimC(1, 0, 0, 20) }), { 1 }))
	check("aim cerca justo en el alcance", aimIds(aimNear({ aimC(1, 0, 0, 30) }), { 1 }))
	check("aim cerca fuera de alcance", aimIds(aimNear({ aimC(1, 0, 0, -31) }), {}))
	check("aim cerca cuenta la altura", aimIds(aimNear({ aimC(1, 0, 25, -25) }), {}))
	check(
		"aim cerca orden por distancia",
		aimIds(aimNear({ aimC(2, 0, 0, 15), aimC(1, 5, 0, 0) }), { 1, 2 })
	)
	check(
		"aim cerca empate por id",
		aimIds(aimNear({ aimC(2, 0, 0, -5), aimC(1, 0, 0, 5) }), { 1, 2 })
	)
	check("aim cerca sin nadie", aimIds(aimNear({}), {}))
	-- Arrastre: con la cámara viendo a -Z (y un poco hacia abajo), arriba es -Z y derecha es +X.
	local dragLook = Vector3.new(0, -0.5, -1)
	local function dragIs(x: number, y: number, wanted: Vector3): boolean
		local direction = AimRules.dragDirection(Vector2.new(x, y), dragLook)
		return direction ~= nil and (direction - wanted).Magnitude < 1e-4
	end
	check("aim arrastre arriba", dragIs(0, -1, Vector3.new(0, 0, -1)))
	check("aim arrastre abajo", dragIs(0, 0.5, Vector3.new(0, 0, 1)))
	check("aim arrastre derecha", dragIs(2, 0, Vector3.new(1, 0, 0)))
	check("aim arrastre izquierda", dragIs(-1, 0, Vector3.new(-1, 0, 0)))
	check("aim arrastre diagonal", dragIs(1, -1, Vector3.new(1, 0, -1).Unit))
	check("aim arrastre nulo", AimRules.dragDirection(Vector2.zero, dragLook) == nil)
	check(
		"aim arrastre cámara vertical",
		AimRules.dragDirection(Vector2.new(1, 0), Vector3.new(0, -1, 0)) == nil
	)

	-- Momentos (más emoción)
	local momentPal = { Color3.new(1, 0, 0), Color3.new(0, 1, 0), Color3.new(0, 0, 1) }
	local function momentKind(kind: unknown, count: unknown): (string?, number)
		return MomentRules.readMoment(kind, count, 999)
	end
	local mk, mc = momentKind("Rescue", 2)
	check("moment read Rescue", mk == "Rescue" and mc == 2)
	mk, mc = momentKind("NearMiss", 0)
	check("moment read NearMiss", mk == "NearMiss" and mc == 0)
	check("moment read tipo inválido", (momentKind("Nope", 2)) == nil)
	check("moment read NaN", (momentKind("Rescue", 0 / 0)) == nil)
	check("moment read decimal", (momentKind("Rescue", 2.5)) == nil)
	check("moment read negativo", (momentKind("Rescue", -1)) == nil)
	check("moment read sobre el tope", (momentKind("Rescue", 1000)) == nil)
	check("moment read kind número", (momentKind(5, 2)) == nil)
	check("moment read count texto", (momentKind("Rescue", "2")) == nil)
	check("moment read nil", (momentKind(nil, nil)) == nil)
	check("moment texto rescate 1", MomentRules.streakText("Rescue", 1) == nil)
	check("moment texto rescate 2", MomentRules.streakText("Rescue", 2) == "¡x2 RESCATES!")
	check(
		"moment texto conversión 3",
		MomentRules.streakText("Converted", 3) == "¡x3 CONVERSIONES!"
	)
	check("moment texto conversión 1", MomentRules.streakText("Converted", 1) == nil)
	check("moment texto por poco", MomentRules.streakText("NearMiss", 5) == nil)
	check("moment color 1", MomentRules.streakColor(1, momentPal) == momentPal[1])
	check("moment color 2", MomentRules.streakColor(2, momentPal) == momentPal[1])
	check("moment color 3", MomentRules.streakColor(3, momentPal) == momentPal[2])
	check("moment color 4", MomentRules.streakColor(4, momentPal) == momentPal[3])
	check("moment color 9", MomentRules.streakColor(9, momentPal) == momentPal[3])
	check("moment nearMiss justo", MomentRules.isNearMiss(0.8, 0.8))
	check("moment nearMiss bajo", not MomentRules.isNearMiss(0.79, 0.8))
	check("moment nearMiss lleno", MomentRules.isNearMiss(1, 0.8))
	check("moment nearMiss NaN", not MomentRules.isNearMiss(0 / 0, 0.8))
	check("moment cuenta 10", MomentRules.countdownNumber("Round", "Infection", "", 10, 10) == 10)
	check("moment cuenta 11", MomentRules.countdownNumber("Round", "Infection", "", 11, 10) == nil)
	check("moment cuenta 0", MomentRules.countdownNumber("Round", "Infection", "", 0, 10) == nil)
	check(
		"moment cuenta HeadStart",
		MomentRules.countdownNumber("HeadStart", "Infection", "", 5, 10) == nil
	)
	check(
		"moment cuenta cruce",
		MomentRules.countdownNumber("Round", "Stampede", "ZonaA", 3, 10) == 3
	)
	check(
		"moment cuenta descanso",
		MomentRules.countdownNumber("Round", "Stampede", "", 3, 10) == nil
	)

	-- Animaciones (más emoción): las 7 entradas existen y tienen forma válida.
	for _, name in
		{
			"WaterAim",
			"WaterShoot",
			"BatSwing",
			"ZombieGrab",
			"ZombieLeap",
			"ZombieRoar",
			"HumanStruggle",
		}
	do
		local info = (Animations :: any)[name]
		check(
			`Animations {name}`,
			typeof(info) == "table"
				and typeof(info.id) == "string"
				and (info.id == "" or string.match(info.id, "^rbxassetid://%d+$") ~= nil)
				and typeof(info.priority) == "EnumItem"
				and typeof(info.fadeIn) == "number"
		)
	end
	check(
		"Animations disparar tapa a apuntar",
		Animations.WaterShoot.priority == Enum.AnimationPriority.Action2
			and Animations.WaterAim.priority == Enum.AnimationPriority.Action
	)

	-- Power-ups (más emoción)
	do
		local defs = Config.BUFFS
		local buffOrder = Config.BUFF_ORDER
		local base: BuffRules.PickupInfo = {
			alive = true,
			state = "Libre",
			rol = "Humano",
			distance = 5,
			maxDistance = 6,
		}
		local function with(over: { [string]: any }): BuffRules.PickupInfo
			local info: { [string]: any } = table.clone(base :: any)
			for key, value in over do
				info[key] = value
			end
			return info :: any
		end

		check("isBuffId Energy", BuffRules.isBuffId("Energy", defs))
		check("isBuffId desconocido", not BuffRules.isBuffId("Nope", defs))
		check("isBuffId número", not BuffRules.isBuffId(5, defs))
		check("isBuffId nil", not BuffRules.isBuffId(nil, defs))

		check("canTake Energy Humano", BuffRules.canTake(defs.Energy, "Humano"))
		check("canTake Energy Zombie", BuffRules.canTake(defs.Energy, "Zombie"))
		check("canTake Shield Humano", BuffRules.canTake(defs.Shield, "Humano"))
		check("canTake Scent Zombie", BuffRules.canTake(defs.Scent, "Zombie"))
		check("canTake Energy sin rol", not BuffRules.canTake(defs.Energy, nil))
		check("canTake Shield Zombie", not BuffRules.canTake(defs.Shield, "Zombie"))
		check("canTake Recharge Zombie", not BuffRules.canTake(defs.Recharge, "Zombie"))
		check("canTake Scent Humano", not BuffRules.canTake(defs.Scent, "Humano"))
		check("canTake sin def", not BuffRules.canTake(nil, "Humano"))

		check("canPickUp base", BuffRules.canPickUp(base, defs.Shield))
		check(
			"canPickUp distancia exacta",
			BuffRules.canPickUp(with({ distance = 6 }), defs.Shield)
		)
		check("canPickUp lejos", not BuffRules.canPickUp(with({ distance = 6.1 }), defs.Shield))
		check("canPickUp NaN", not BuffRules.canPickUp(with({ distance = 0 / 0 }), defs.Shield))
		check("canPickUp muerto", not BuffRules.canPickUp(with({ alive = false }), defs.Shield))
		check("canPickUp inmune", not BuffRules.canPickUp(with({ state = "Inmune" }), defs.Shield))
		check(
			"canPickUp atrapado",
			not BuffRules.canPickUp(with({ state = "Atrapado" }), defs.Shield)
		)
		check("canPickUp zombie", not BuffRules.canPickUp(with({ rol = "Zombie" }), defs.Shield))

		-- Práctica en el lobby: solo sin bando
		local idle: BuffRules.PickupInfo =
			{ alive = true, state = "Libre", rol = nil, distance = 4, maxDistance = 4 }
		check("canPractice sin bando", BuffRules.canPractice(idle))
		check("canPractice jugando", not BuffRules.canPractice(with({ distance = 1 })))
		local function idleWith(key: string, value: any): BuffRules.PickupInfo
			local info: { [string]: any } = table.clone(idle :: any)
			info[key] = value
			return info :: any
		end
		check("canPractice lejos", not BuffRules.canPractice(idleWith("distance", 4.1)))
		check("canPractice NaN", not BuffRules.canPractice(idleWith("distance", 0 / 0)))
		check("canPractice muerto", not BuffRules.canPractice(idleWith("alive", false)))
		check("canPractice aturdido", not BuffRules.canPractice(idleWith("state", "Aturdido")))

		check("pickFreeSpot sin puntos", BuffRules.pickFreeSpot(0, {}, 0.5) == nil)
		check("pickFreeSpot primero", BuffRules.pickFreeSpot(3, {}, 0) == 1)
		check("pickFreeSpot último", BuffRules.pickFreeSpot(3, {}, 0.99) == 3)
		check(
			"pickFreeSpot salta ocupados",
			BuffRules.pickFreeSpot(3, { [1] = true, [3] = true }, 0.7) == 2
		)
		check(
			"pickFreeSpot todo ocupado",
			BuffRules.pickFreeSpot(2, { [1] = true, [2] = true }, 0.3) == nil
		)
		check("pickFreeSpot NaN", BuffRules.pickFreeSpot(3, {}, 0 / 0) == 1)
		check("pickFreeSpot roll 1", BuffRules.pickFreeSpot(3, {}, 1) == 3)

		check("pickKind vacío", BuffRules.pickKind({}, 0.5) == nil)
		check("pickKind primero", BuffRules.pickKind(buffOrder, 0) == "Energy")
		check("pickKind medio", BuffRules.pickKind(buffOrder, 0.5) == "Recharge")
		check("pickKind último", BuffRules.pickKind(buffOrder, 0.999) == "Scent")

		check("isShielded futuro", BuffRules.isShielded(10.5, 10))
		check("isShielded justo", not BuffRules.isShielded(10, 10))
		check("isShielded nil", not BuffRules.isShielded(nil, 10))
		check("isShielded texto", not BuffRules.isShielded("11", 10))
		check("isShielded NaN", not BuffRules.isShielded(0 / 0, 10))

		check("isActivePhase ronda", BuffRules.isActivePhase("Round", "Infection"))
		check("isActivePhase ventaja", not BuffRules.isActivePhase("HeadStart", "Infection"))
		check("isActivePhase estampida", not BuffRules.isActivePhase("Round", "Stampede"))
		check("isActivePhase nil", not BuffRules.isActivePhase(nil, nil))
	end

	-- Correr con la palanca.
	do
		local tuning = StickRules.tuningFor(40, 90, 1, 500)
		local function zoneAt(x: number, y: number, current: StickRules.Zone): StickRules.Zone
			return StickRules.zone(Vector2.new(x, y), current, tuning)
		end
		check("palanca quieta", zoneAt(0, 0, "Walk") == "Walk")
		check("palanca poco", zoneAt(0, -39, "Walk") == "Walk")
		check("palanca corre", zoneAt(0, -40, "Walk") == "Run")
		check("palanca abajo", zoneAt(0, 90, "Run") == "Walk")
		check("palanca de lado", zoneAt(80, -40, "Walk") == "Walk")
		check("palanca diagonal al correr", zoneAt(80, -40, "Run") == "Run")
		check("palanca sin parpadeo", zoneAt(0, -31, "Run") == "Run")
		check("palanca se suelta", zoneAt(0, -29, "Run") == "Walk")
		check("palanca candado", zoneAt(0, -90, "Run") == "Lock")
		check("palanca candado de lado", zoneAt(90, -90, "Run") == "Run")
		check("palanca candado se quita", zoneAt(0, -60, "Lock") == "Run")
		check("palanca NaN", zoneAt(0 / 0, 0 / 0, "Run") == "Walk")
		check("palanca sin espacio", StickRules.tuningFor(40, 90, 1, 70).lock == 70)
		check("palanca pegada arriba", StickRules.tuningFor(40, 90, 1, 5).lock == 56)
		-- Con los valores reales, caminar normal (unos 60 px hacia arriba) nunca corre solo.
		local real =
			StickRules.tuningFor(Config.STICK_RUN_DISTANCE, Config.STICK_LOCK_DISTANCE, 1, 500)
		check(
			"palanca caminar normal no corre",
			StickRules.zone(Vector2.new(0, -70), "Walk", real) == "Walk"
		)
		check(
			"palanca diagonal no arranca a correr",
			StickRules.zone(Vector2.new(100, -110), "Walk", real) == "Walk"
		)
		check(
			"palanca arriba del todo corre",
			StickRules.zone(Vector2.new(0, -100), "Walk", real) == "Run"
		)
		check("palanca tableta", StickRules.tuningFor(40, 90, 1.5, 500).lock == 135)
	end

	-- Practicar habilidades en el lobby.
	do
		local current = SkillRules.currentSkill
		local aims = AimRules.isAimMode
		check("canTry lobby", SkillRules.canTry(nil, "Libre", "Roar"))
		check("canTry sin prestada", not SkillRules.canTry(nil, "Libre", nil))
		check("canTry jugando", not SkillRules.canTry("Humano", "Libre", "Roar"))
		check("canTry aturdido", not SkillRules.canTry(nil, "Aturdido", "Roar"))
		check("currentSkill humano", current("Humano", "Water", "Leap", "Roar") == "Water")
		check("currentSkill zombie", current("Zombie", "Water", "Leap", "Roar") == "Leap")
		check("currentSkill prestada", current(nil, "Water", "Leap", "Roar") == "Roar")
		check("currentSkill nada", current(nil, "Water", "Leap", nil) == nil)
		check("mira al practicar", aims("Lobby", nil, "Water", "Libre", "Water"))
		check("mira con otra", not aims("Lobby", nil, "Water", "Libre", "Pusher"))
		check("mira jugando", not aims("Lobby", "Humano", "Water", "Libre", "Water"))
	end

	-- Práctica para jugadores nuevos (5.5)
	do
		local function starts(done: unknown, rol: unknown, phase: unknown, alive: boolean): boolean
			return TutorialRules.shouldAutoStart({
				done = done,
				rol = rol,
				phase = phase,
				alive = alive,
			})
		end
		check("tutorial nuevo", starts(false, nil, "Lobby", true))
		check("tutorial a media ronda en el lobby", starts(false, nil, "Round", true))
		check("tutorial ya hecho", not starts(true, nil, "Lobby", true))
		check("tutorial sin datos", not starts(nil, nil, "Lobby", true))
		check("tutorial jugando", not starts(false, "Humano", "Round", true))
		check("tutorial con premios", not starts(false, nil, "Results", true))
		check("tutorial sin personaje", not starts(false, nil, "Lobby", false))
		check(
			"tutorial repetir ya hecho",
			TutorialRules.canPractice({ done = true, rol = nil, phase = "Lobby", alive = true })
		)

		check("tutorial barra con tiempo", TutorialRules.keepAlive(12, 10, 0.15, 3) == 12)
		check("tutorial barra casi llena", TutorialRules.keepAlive(10.1, 10, 0.15, 3) == 13)
		check("tutorial barra vencida", TutorialRules.keepAlive(9, 10, 0.15, 3) == 13)
		check("tutorial amigo por toques", TutorialRules.friendArrives(8, 1, 8, 8))
		check("tutorial amigo por tiempo", TutorialRules.friendArrives(0, 8, 8, 8))
		check("tutorial amigo aún no", not TutorialRules.friendArrives(7, 7.9, 8, 8))

		local steps: { TutorialRules.Step } =
			{ "Rescue", "Rescued", "Coming", "Trapped", "Saved", "Done" }
		local inputs: { TutorialRules.InputKind } = { "Touch", "Keyboard", "Gamepad" }
		for _, step in steps do
			for _, kind in inputs do
				local title, hint = TutorialRules.text(step, kind)
				check(`tutorial texto {step} {kind}`, title ~= "" and hint ~= "")
			end
		end
		check("tutorial parte 1", TutorialRules.partOf("Rescued") == 1)
		check("tutorial parte 2", TutorialRules.partOf("Coming") == 2)
		check("tutorial final", TutorialRules.partOf("Done") == nil)
	end

	-- Varios mapas: elegir modo y mapa
	do
		local modes: { [string]: { MapRules.Mode } } =
			{ A = { "Infection" }, B = { "Infection" }, C = { "Stampede" } }
		local function modesOf(id: string): { MapRules.Mode }
			return modes[id]
		end
		local function first(a: number, _b: number): number
			return a
		end
		local ids = { "A", "B", "C" }
		check("mapa por modo", MapRules.pick(ids, modesOf, "Stampede", nil, first) == "C")
		check("mapa sin repetir", MapRules.pick(ids, modesOf, "Infection", "A", first) == "B")
		check("mapa único sí repite", MapRules.pick(ids, modesOf, "Stampede", "C", first) == "C")
		check("mapa inexistente", MapRules.pick({ "A" }, modesOf, "Stampede", nil, first) == nil)
		check("modo del mapa", MapRules.modeFor({ "Stampede" }, "Infection", 5, 3) == "Stampede")
		check(
			"modo pocos jugadores",
			MapRules.modeFor({ "Stampede" }, "Stampede", 2, 3) == "Infection"
		)
		check(
			"modo que ya tocaba",
			MapRules.modeFor({ "Infection" }, "Infection", 5, 3) == "Infection"
		)
		-- Votación
		local votable = MapRules.votable(ids, modesOf, 2, 3)
		check("votar con pocos", table.concat(votable, ",") == "A,B")
		check("votar con todos", #MapRules.votable(ids, modesOf, 3, 3) == 3)
		check("gana el más votado", MapRules.mostVoted(ids, { A = 1, C = 2 }, first) == "C")
		check("empate", MapRules.mostVoted(ids, { B = 2, C = 2 }, first) == "B")
		check("nadie votó", MapRules.mostVoted(ids, {}, first) == nil)
		check("voto a mapa quitado", MapRules.mostVoted({ "A" }, { C = 3 }, first) == nil)
		-- Zonas (portales y tienda)
		local tilted = CFrame.new(10, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
		local box = Vector3.new(8, 4, 2)
		check("zona dentro", ZoneRules.contains(tilted, box, Vector3.new(10, 1, 3.5)))
		check("zona girada fuera", not ZoneRules.contains(tilted, box, Vector3.new(13.5, 1, 0)))
		check("mapa por defecto en el catálogo", Maps.get(Maps.DEFAULT) ~= nil)
		check("mapa raro", Maps.get(5) == nil and Maps.get("nada") == nil)
		for _, id in Maps.ORDER do
			local info = Maps.get(id)
			check(`catálogo {id}`, info ~= nil and info.name ~= "" and #info.modes > 0)
		end
	end

	-- Obstáculos: movimiento y golpes
	do
		local function close(a: number, b: number): boolean
			return math.abs(a - b) < 0.001
		end
		check("obstáculo gira", close(ObstacleRules.spinAngle(2, 0.5, 0.25), 1.25))
		check("obstáculo va", close(ObstacleRules.slide(1, 4, 0), 1))
		check("obstáculo viene", close(ObstacleRules.slide(3, 4, 0), -1))
		check("piso encendido", ObstacleRules.blink(0, 4, 0, 0.5, 0.5) == "On")
		check("piso avisa", ObstacleRules.blink(1.6, 4, 0, 0.5, 0.5) == "Warning")
		check("piso apagado", ObstacleRules.blink(2.5, 4, 0, 0.5, 0.5) == "Off")
		-- Flipper cada 4 s: el golpe empieza 0.79 s antes de que acabe el ciclo.
		local rest, restUp = ObstacleRules.swing(1, 4, 0)
		check("flipper descansa", rest == 0 and not restUp)
		local up, rising = ObstacleRules.swing(4 - 0.79 + 0.07, 4, 0)
		check("flipper sube", close(up, 0.5) and rising)
		local top, topRising = ObstacleRules.swing(4 - 0.79 + 0.2, 4, 0)
		check("flipper arriba no golpea", top == 1 and not topRising)
		local down, downRising = ObstacleRules.swing(4 - 0.225, 4, 0)
		check("flipper baja", close(down, 0.5) and not downRising)
		-- Elevador cada 16 s: descansa 4.5 s, se mueve 3.5 s, y lo mismo arriba.
		check("elevador abajo", ObstacleRules.lift(4.4, 16, 0) == 0)
		check("elevador a medio subir", close(ObstacleRules.lift(6.25, 16, 0), 0.5))
		check(
			"elevador arriba",
			ObstacleRules.lift(8, 16, 0) == 1 and ObstacleRules.lift(12.4, 16, 0) == 1
		)
		check("elevador a medio bajar", close(ObstacleRules.lift(14.25, 16, 0), 0.5))
		check("puerta abierta con el elevador", ObstacleRules.liftDoor(2, 16, 0, 1) == 1)
		check("puerta de arriba espera", ObstacleRules.liftDoor(2, 16, 0, 2) == 0)
		check("puerta de arriba abre", ObstacleRules.liftDoor(10, 16, 0, 2) == 1)
		local safe = true
		for tenth = 0, 320 do
			local height = ObstacleRules.lift(tenth / 10, 16, 0.3)
			for stop = 1, 2 do
				local open = ObstacleRules.liftDoor(tenth / 10, 16, 0.3, stop)
				safe = safe and (open == 0 or math.abs(height - (stop - 1)) < 0.001)
			end
		end
		check("puerta del elevador nunca abre al hueco", safe)
		check("bola da una vuelta", close(ObstacleRules.rollAngle(16 * math.pi, 8), 2 * math.pi))
		check("bola del primer cruce", ObstacleRules.hasEntered(1, 1))
		check("bola del primer cruce al visitar", ObstacleRules.hasEntered(1, 0))
		check("bola que aún no entra", not ObstacleRules.hasEntered(3, 2))
		check("pieza sin cruce", ObstacleRules.hasEntered(0, 0))
		local bar = CFrame.new(0, 2, 0)
		local size = Vector3.new(10, 1, 1)
		local function hits(position: Vector3): boolean
			return ObstacleRules.touches(bar, size, position, 1.4, 2.8, 2)
		end
		check("golpe de frente", hits(Vector3.new(4, 4, 1)))
		check("golpe lejos", not hits(Vector3.new(4, 4, 3)))
		check("golpe saltado", not hits(Vector3.new(4, 5.5, 0)))
		local from, to = Vector3.new(0, 5, 0), Vector3.new(40, 9, -20)
		local v = ObstacleRules.launchVelocity(from, to, 1, 196.2)
		local landed = from + v + Vector3.new(0, -196.2 / 2, 0)
		check("géiser cae en su sitio", (landed - to).Magnitude < 0.01)
	end

	-- Mapas interactivos: eventos, marea, metro, tirolesa y puertas
	do
		local function close(a: number, b: number): boolean
			return math.abs(a - b) < 0.001
		end

		-- Eventos
		check("evento espera mínima", close(MapEventRules.nextDelay(40, 0), 30))
		check("evento espera máxima", close(MapEventRules.nextDelay(40, 1), 50))
		check("evento cabe justo", MapEventRules.fits(28, 3, 15, 10))
		check("evento no cabe", not MapEventRules.fits(27, 3, 15, 10))
		check("evento avisa", MapEventRules.stage(9, 10, 25) == "Warning")
		check("evento activo", MapEventRules.stage(10, 10, 25) == "Active")
		check("evento terminado", MapEventRules.stage(25, 10, 25) == "Idle")
		for _, id in Maps.ORDER do
			local info = Maps.get(id)
			local event = info and info.event
			if event then
				-- El primero siempre debe caber en una ronda normal.
				local left = Config.ROUND_TIME - MapEventRules.nextDelay(event.every, 1)
				check(
					`evento de {id} cabe en la ronda`,
					MapEventRules.fits(
						left,
						Config.EVENT_WARNING,
						event.duration,
						Config.EVENT_END_MARGIN
					)
				)
			end
		end
		check("mapa con modelo", Maps.isInstalled("Patio,Arcade", "Arcade"))
		check("mapa sin modelo", not Maps.isInstalled("Patio,Arcade", "Ciudad"))
		check("lista de mapas sin llegar", Maps.isInstalled(nil, "Ciudad"))

		-- Apagón: más oscuro, pero nunca negro
		local esmeralda = Maps.get("Esmeralda")
		local mood = esmeralda and esmeralda.mood
		if mood then
			local before = mood.brightness
			local dark = BlackoutRules.darken(mood)
			check("apagón baja la luz", dark.brightness < before and dark.exposure < mood.exposure)
			check("apagón no toca el original", mood.brightness == before)
			check("apagón no es negro", dark.brightness >= 0.4 and dark.ambient.R > 0.25)
			check("apagón es de noche", dark.clockTime < 5 or dark.clockTime > 19)
		end
		local hospital = Maps.get("Hospital")
		local ward = hospital and hospital.mood
		if ward then
			local dark = BlackoutRules.darken(ward)
			check(
				"apagón oscurece un mapa de noche",
				dark.brightness < ward.brightness
					and dark.ambient.B < ward.ambient.B
					and dark.outdoorAmbient.B < ward.outdoorAmbient.B
			)
			check("apagón de noche no es negro", dark.ambient.R > 0.15 and dark.fog ~= nil)
		end

		-- Viento: ventiladores y zonas que te llevan volando
		check("viento apagado", WindRules.targetPower("", "Idle") == 0)
		check("viento de otro evento", WindRules.targetPower("Fog", "Active") == 0)
		check("viento al máximo", WindRules.targetPower("Wind", "Active") == 1)
		local soft = WindRules.targetPower("Wind", "Warning")
		check("viento avisa suave", soft > 0 and soft < 1)
		check("ventilador sin brincos", WindRules.spin(0, 1, 0.1) < 0.1)
		check("ventilador llega y no se pasa", WindRules.spin(0.99, 1, 1) == 1)
		check("ventilador se apaga", WindRules.spin(0.05, 0, 1) == 0)
		local gust: WindRules.Zone = {
			cframe = CFrame.new(0, 40, 0),
			size = Vector3.new(100, 40, 20),
			push = Vector3.new(36, 0, 0),
			height = 37,
		}
		check("dentro del viento", WindRules.contains(gust, Vector3.new(49, 25, -9)))
		check("fuera del viento", not WindRules.contains(gust, Vector3.new(0, 25, 11)))
		check("el piso no tiene viento", not WindRules.contains(gust, Vector3.new(0, 4, 0)))
		-- Brincar de la mesa (cuerpo a 26) y volar dos segundos, cuadro por cuadro.
		local flying, speed = Vector3.new(-40, 26, 0), Vector3.new(0, 50, 0)
		local lowPoint, highPoint = flying.Y, flying.Y
		for _ = 1, 120 do
			speed = WindRules.velocity(gust, flying, speed, Vector3.zero, 1 / 60)
			flying += speed / 60
			lowPoint, highPoint = math.min(lowPoint, flying.Y), math.max(highPoint, flying.Y)
		end
		check("viento cruza de mesa a mesa", flying.X > 15)
		check("viento te lleva a su altura", math.abs(flying.Y - gust.height) < 1)
		check("viento no te tira ni te estrella", lowPoint >= 26 and highPoint < 50)
		local aside = WindRules.velocity(gust, flying, speed, Vector3.zAxis, 1)
		check("en el viento puedes moverte de lado", aside.Z > 12)

		-- Niebla: más cerrada, pero nunca negra
		local pueblo = Maps.get("Pueblo")
		local night = pueblo and pueblo.mood
		check(
			"pueblo con linternas y luz",
			night ~= nil and pueblo ~= nil and pueblo.flashlight == true
		)
		if night then
			local bright, clear = night.brightness, night.fog
			local fog = FogRules.thicken(night)
			local thick = fog.fog
			check("pueblo con neblina", clear ~= nil and thick ~= nil)
			if clear and thick then
				check(
					"niebla más cerrada",
					thick.finish < clear.finish and thick.start < clear.start
				)
				check("niebla deja ver de cerca", thick.finish >= 90)
				check("niebla no es negra", fog.brightness >= 0.4 and thick.color.B > 0.5)
			end
			check("niebla baja un poco la luz", fog.brightness < bright)
			check("niebla no toca el original", night.fog == clear and night.brightness == bright)
			local dim = table.clone(night)
			dim.brightness = 0
			check("niebla con piso de brillo", close(FogRules.thicken(dim).brightness, 0.4))
		end

		-- Campana: aviso de 3 s, el evento empieza en 100
		check("campana antes del aviso", FogRules.bellAngle(96.9, 100, 3) == 0)
		check("campana al terminar", FogRules.bellAngle(104, 100, 3) == 0)
		check("campana después", FogRules.bellAngle(110, 100, 3) == 0)
		check("campana sin sonar antes", FogRules.bellStrike(96.9, 100, 3) == 0)
		check("campana sin sonar después", FogRules.bellStrike(104, 100, 3) == 0)
		check("campana primera", FogRules.bellStrike(97.5, 100, 3) == 1)
		check("campana segunda", FogRules.bellStrike(99, 100, 3) == 2)
		local widest, narrowest = 0, 0
		for tick = 0, 140 do
			local angle = FogRules.bellAngle(97 + tick * 0.05, 100, 3)
			widest = math.max(widest, angle)
			narrowest = math.min(narrowest, angle)
		end
		local limit = math.rad(32) + 0.001
		check("campana no se pasa", widest <= limit and narrowest >= -limit)
		check("campana a los dos lados", widest > limit * 0.9 and narrowest < -limit * 0.9)

		-- Linternas y ojos
		local kindFor = FlashlightRules.kindFor
		check("linterna humano", kindFor("Humano", "Libre", true, true) == "Light")
		check("linterna atrapado", kindFor("Humano", "Atrapado", true, true) == "None")
		check("ojos zombie", kindFor("Zombie", "Agarrando", true, true) == "Eyes")
		check("linterna en el lobby", kindFor("Humano", "Libre", false, true) == "None")
		check("ojos en el lobby", kindFor("Zombie", "Libre", false, true) == "None")
		check("mapa sin linternas", kindFor("Humano", "Libre", true, false) == "None")
		check("mapa sin ojos", kindFor("Zombie", "Libre", true, false) == "None")
		check("linterna sin rol", kindFor(nil, "Libre", true, true) == "None")
		check("linterna apagada", kindFor("Humano", "Libre", true, true, true) == "Off")
		check("apagada y atrapado", kindFor("Humano", "Atrapado", true, true, true) == "None")
		check("ojos no se apagan", kindFor("Zombie", "Libre", true, true, true) == "Eyes")

		-- A oscuras: linternas y siluetas
		check("oscuro en apagón", SightRules.isDark("Blackout", "Active"))
		check("oscuro en niebla", SightRules.isDark("Fog", "Active"))
		check("aviso no es oscuro", not SightRules.isDark("Blackout", "Warning"))
		check("marea no es oscuro", not SightRules.isDark("Tide", "Active"))
		check("viento no es oscuro", not SightRules.isDark("Wind", "Active"))
		check("linternas de noche", SightRules.hasLamps(true, false))
		check("linternas en el apagón", SightRules.hasLamps(false, true))
		check("sin linternas de día", not SightRules.hasLamps(false, false))
		check("destello al empezar", SightRules.pulseOn(100, 100, 4, 0.8))
		check("destello termina", not SightRules.pulseOn(101, 100, 4, 0.8))
		check("destello se repite", SightRules.pulseOn(108.5, 100, 4, 0.8))
		check("destello no antes", not SightRules.pulseOn(99.9, 100, 4, 0.8))
		check("siluetas al empezar", SightRules.seesHumans("Zombie", true, false))
		check("siluetas en destello", SightRules.seesHumans("Zombie", false, true))
		check("siluetas nada más zombie", not SightRules.seesHumans("Humano", true, true))
		check("siluetas sin rol", not SightRules.seesHumans(nil, true, true))
		check("siluetas entre destellos", not SightRules.seesHumans("Zombie", false, false))
		check(
			"siluetas caben en la ventaja",
			Config.REVEAL_TIME > 0 and Config.REVEAL_TIME < Config.HEAD_START_TIME
		)

		-- Barra de abajo: lo gratis y lo comprado
		local toolOrder = Config.SKILL_ORDER.Humano
		local gratis = ShopRules.carried(toolOrder, Config.SHOP_ITEMS, {})
		check("barra con lo gratis", #gratis == 1 and gratis[1] == "Water")
		local bought =
			ShopRules.carried(toolOrder, Config.SHOP_ITEMS, { Pusher = true, Roar = true })
		check(
			"barra con lo comprado",
			#bought == 2 and bought[1] == "Water" and bought[2] == "Pusher"
		)
		local closest = FlashlightRules.nearest({
			{ id = 1, distance = 50 },
			{ id = 2, distance = 5 },
			{ id = 3, distance = 90 },
			{ id = 4, distance = 20 },
		}, 2)
		check("linternas con tope", #closest == 2)
		check("linternas más cercanas", closest[1].id == 2 and closest[2].id == 4)
		check("linternas de sobra", #FlashlightRules.nearest({ { id = 1, distance = 5 } }, 6) == 1)
		check("sin linternas", #FlashlightRules.nearest({}, 6) == 0)

		-- Cámara: solo la acercan las paredes y los pisos
		check("cámara: pared", CameraRules.blocksView(Vector3.new(1, 12, 20)))
		check("cámara: piso", CameraRules.blocksView(Vector3.new(30, 1, 20)))
		check("cámara: barandal", not CameraRules.blocksView(Vector3.new(30, 3, 1)))
		check("cámara: poste", not CameraRules.blocksView(Vector3.new(2, 20, 2)))
		check("cámara: pared lejos", close(CameraRules.distance(12, 40), 12))
		check("cámara: pared cerca", CameraRules.distance(12, 6) < 6)
		check("cámara: nunca en la cabeza", close(CameraRules.distance(12, 0.5), 2))

		-- Marea: sube de Y = -4 a Y = 6
		local plate = TideRules.plate(CFrame.new(300, -4.5, 0), Vector3.new(100, 1, 100), -4, 6)
		check("marea en reposo", close(TideRules.surface(plate, 0), -4))
		check("marea alta", close(TideRules.surface(plate, 1), 6))
		check("marea empieza abajo", close(TideRules.level(10, 10, 30, 5), 0))
		check("marea a medio subir", close(TideRules.level(12.5, 10, 30, 5), 0.5))
		check("marea arriba", close(TideRules.level(20, 10, 30, 5), 1))
		check("marea termina abajo", close(TideRules.level(30, 10, 30, 5), 0))
		check("marea fuera de hora", close(TideRules.level(99, 10, 30, 5), 0))
		local low, high = Vector3.new(310, 4, 5), Vector3.new(310, 12, 5)
		check("marea baja no moja", not TideRules.touches(plate, 0, low))
		check("marea alta moja", TideRules.touches(plate, 1, low))
		check("marea no moja lo alto", not TideRules.touches(plate, 1, high))
		check("marea no moja afuera", not TideRules.touches(plate, 1, low + Vector3.xAxis * 90))
		check("marea no llega al túnel", not TideRules.touches(plate, 1, low - Vector3.yAxis * 20))
		check("lugar alto seco", TideRules.isDry({ plate }, 1, high))
		check("lugar bajo mojado", not TideRules.isDry({ plate }, 1, low))
		check("sin agua todo es seco", TideRules.isDry({}, 1, low))
		-- Un cilindro acostado tiene su eje X hacia arriba.
		local round = TideRules.plate(
			CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Vector3.new(2, 60, 60),
			0,
			5
		)
		check("agua girada", close(TideRules.surface(round, 0), 1))
		check("agua girada cubre", TideRules.touches(round, 0, Vector3.new(20, 1, 20)))

		-- Metro
		local times: MetroRules.Timetable = { closed = 14, warning = 3, open = 5 }
		local function phaseAt(now: number): string
			local phase = MetroRules.at(now, times)
			return phase
		end
		check("metro cerrado", phaseAt(22 * 7) == "Closed")
		check("metro avisa", phaseAt(22 * 7 + 14) == "Warning")
		check("metro abierto", phaseAt(22 * 7 + 17) == "Open")
		local _, untilOpen = MetroRules.at(4, times)
		check("metro cuenta atrás", close(untilOpen, 13))
		local _, untilLeave = MetroRules.at(20, times)
		check("metro se va", close(untilLeave, 2))
		local shifted, left = MetroRules.at(50 + MetroRules.offsetToWarning(50, times), times)
		check("metro adelantado", shifted == "Warning" and close(left, 3))
		local nextOf = MetroRules.nextStops({ 3, 1, 2, 2 })
		check("metro en orden", nextOf[1] == 2 and nextOf[2] == 3)
		check("metro última a la primera", nextOf[3] == 1)
		check("metro con una parada", next(MetroRules.nextStops({ 1 })) == nil)
		local size = Vector3.new(12, 8, 12)
		local separated, inside = true, true
		for a = 1, 12 do
			local seat = MetroRules.seat(a, size)
			inside = inside and math.abs(seat.X) <= 5 and math.abs(seat.Z) <= 5
			for b = a + 1, 12 do
				separated = separated and (seat - MetroRules.seat(b, size)).Magnitude > 2.5
			end
		end
		check("metro 12 sin encimarse", separated)
		check("metro 12 dentro de la parada", inside)

		-- Transportes y tirolesa
		check("transporte libre", TransportRules.canUse("Libre"))
		check("transporte inmune", TransportRules.canUse("Inmune"))
		for _, state in { "Agarrando", "Atrapado", "Aturdido" } do
			check(`transporte {state}`, not TransportRules.canUse(state))
		end
		check("transporte sin estado", not TransportRules.canUse(nil))
		local top, bottom = Vector3.new(0, 30, 0), Vector3.new(80, 10, 0)
		local slide = TransportRules.slideVelocity(top, bottom, top, 40)
		check("tirolesa velocidad", close(slide.Magnitude, 40) and slide.X > 0 and slide.Y < 0)
		local below = TransportRules.slideVelocity(top, bottom, top - Vector3.yAxis * 3, 40)
		check("tirolesa te sube a la línea", below.Y > slide.Y)
		check("tirolesa no ha llegado", not TransportRules.arrived(top, bottom, top))
		check("tirolesa llegó", TransportRules.arrived(top, bottom, bottom))
		local progress, away =
			TransportRules.along(top, bottom, top:Lerp(bottom, 0.5) + Vector3.zAxis * 2)
		check("tirolesa avance", close(progress, (bottom - top).Magnitude / 2) and close(away, 2))
		check("tirolesa sin largo", TransportRules.slideVelocity(top, top, top, 40) == Vector3.zero)

		-- Puertas
		check("puerta quieta", DoorRules.amount(5, nil, nil, 1) == 0)
		check("puerta a medio abrir", close(DoorRules.amount(10.5, 10, 16, 1), 0.5))
		check("puerta abierta", close(DoorRules.amount(12, 10, 16, 1), 1))
		check("puerta a medio cerrar", close(DoorRules.amount(16.5, 10, 16, 1), 0.5))
		check("puerta cerrada otra vez", close(DoorRules.amount(17, 10, 16, 1), 0))
		check(
			"puerta cortada no brinca",
			close(DoorRules.rawAmount(10.4, 10, 10.4, 1), 0.4)
				and DoorRules.rawAmount(10.5, 10, 10.4, 1) <= 0.9
		)
		local wall = CFrame.new(0, 5, 0)
		local wallSize = Vector3.new(10, 10, 2)
		local out = DoorRules.pushOut(wall, wallSize, Vector3.new(4, 3, 0.5))
		check("puerta te saca por su lado", out ~= nil and out.Z > 1.5 and close(out.X, 0))
		check("puerta no te toca", DoorRules.pushOut(wall, wallSize, Vector3.new(0, 3, 5)) == nil)
		local deck = DoorRules.pushOut(CFrame.new(), Vector3.new(20, 1, 8), Vector3.new(0, 1, 0))
		check("puente te sube", deck ~= nil and deck.Y > 2 and close(deck.X, 0))
	end

	-- Mejores de la semana
	do
		local monday = 1798416000 -- lunes 28 de diciembre de 2026, 00:00 UTC
		local week = WeeklyRules.week(monday)
		check("la semana empieza en lunes", WeeklyRules.week(monday - 1) == week - 1)
		check("el domingo es la misma semana", WeeklyRules.week(monday + 604799) == week)
		check("el otro lunes ya es otra", WeeklyRules.week(monday + 604800) == week + 1)
		check("al empezar falta la semana entera", WeeklyRules.secondsLeft(monday) == 604800)
		check("al acabar falta un segundo", WeeklyRules.secondsLeft(monday + 604799) == 1)
		check(
			"cada semana y tabla tiene su almacén",
			WeeklyRules.storeName("M", "Rescues", week)
					~= WeeklyRules.storeName("M", "Rescues", week + 1)
				and WeeklyRules.storeName("M", "Rescues", week)
					~= WeeklyRules.storeName("M", "Catches", week)
		)
		check("la llave lleva el número", WeeklyRules.key(12345678901) == "User_12345678901")
		check("la llave va y vuelve", WeeklyRules.userIdOf(WeeklyRules.key(77)) == 77)
		check("la llave de prueba va y vuelve", WeeklyRules.userIdOf(WeeklyRules.key(-2)) == -2)
		check("una llave ajena no cuenta", WeeklyRules.userIdOf("Otra_77") == nil)
		local ranked = WeeklyRules.rank({
			{ id = 9, score = 3 },
			{ id = 4, score = 3 },
			{ id = 1, score = 0 },
			{ id = 7, score = 8 },
			{ id = 2, score = 1 },
		}, 3)
		check("la tabla respeta el tope", #ranked == 3)
		check(
			"la tabla ordena y desempata",
			ranked[1].id == 7 and ranked[2].id == 4 and ranked[3].id == 9
		)
		check("sin puntos no hay lugar", #WeeklyRules.rank({ { id = 1, score = 0 } }, 5) == 0)
		check("faltan días", WeeklyRules.timeText(3 * 86400 + 4 * 3600) == "3 d 4 h")
		check("faltan horas", WeeklyRules.timeText(5 * 3600 + 600) == "5 h 10 min")
		check("faltan minutos", WeeklyRules.timeText(61) == "2 min")
		check("nunca dice cero", WeeklyRules.timeText(0) == "1 min")
	end

	-- Ver la ronda desde el lobby
	do
		check("en la ronda se puede ver", SpectateRules.canWatch("Round", nil))
		check("en la ventaja se puede ver", SpectateRules.canWatch("HeadStart", nil))
		check("en el lobby no hay qué ver", not SpectateRules.canWatch("Lobby", nil))
		check("en los premios ya no", not SpectateRules.canWatch("Results", nil))
		check("quien juega no mira", not SpectateRules.canWatch("Round", "Humano"))
		check("solo se mira a quien juega", SpectateRules.isTarget("Zombie"))
		check("a quien espera no", not SpectateRules.isTarget(nil))
		local ids = { 30, 10, 20 }
		check("empieza por el primero", SpectateRules.next(ids, nil, 1) == 10)
		check("sigue el siguiente", SpectateRules.next(ids, 10, 1) == 20)
		check("da la vuelta", SpectateRules.next(ids, 30, 1) == 10)
		check("va hacia atrás", SpectateRules.next(ids, 20, -1) == 10)
		check("da la vuelta hacia atrás", SpectateRules.next(ids, 10, -1) == 30)
		check("si se fue, sigue el que toca", SpectateRules.next(ids, 15, 1) == 20)
		check("sin nadie no hay a quién", SpectateRules.next({}, 10, 1) == nil)
	end

	if passed == total then
		print(`SelfTests OK {passed}/{total}`)
	else
		print(`SelfTests {passed}/{total}`)
	end
	return passed, total
end

return SelfTests
