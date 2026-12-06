--!strict
-- Autopruebas de desarrollo (sin Studio de pruebas). Se corren a mano desde la barra de comandos:
--   require(game.ServerScriptService.Server.Dev.SelfTests).run()
-- Nadie la carga al arrancar el juego.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerStateRules = require(ReplicatedStorage.Shared.PlayerStateRules)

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

	if passed == total then
		print(`SelfTests OK {passed}/{total}`)
	else
		print(`SelfTests {passed}/{total}`)
	end
	return passed, total
end

return SelfTests
