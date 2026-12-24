--!strict
-- Reglas puras de la práctica para jugadores nuevos (5.5): textos, cuándo empieza y
-- cómo se mueve la barra de mentira. Sin require ni servicios: se prueban en SelfTests.

export type Step = "Rescue" | "Rescued" | "Coming" | "Trapped" | "Saved" | "Done"
-- Con qué juega la persona (Enum.PreferredInput resumido).
export type InputKind = "Touch" | "Keyboard" | "Gamepad"

export type StartInfo = {
	done: unknown, -- atributo TutorialDone: nil mientras no cargan los datos
	rol: unknown, -- atributo Rol: nil = no está jugando
	phase: unknown,
	alive: boolean,
}

local TutorialRules = {}

TutorialRules.PRACTICE_COUNT = 2 -- partes que se practican (rescatar y forcejear)

local TITLES: { [Step]: string } = {
	Rescue = "¡RESCATA A TU AMIGO!",
	Rescued = "¡LO SALVASTE!",
	Coming = "¡CUIDADO, VA POR TI!",
	Trapped = "¡TE ATRAPÓ! FORCEJEA",
	Saved = "¡TU AMIGO TE SALVÓ!",
	Done = "¡YA SABES JUGAR!",
}

local HINTS: { [Step]: string } = {
	Rescued = "El zombie queda mareado un momento: ¡aprovecha para correr!",
	Coming = "Cuando un zombie te alcanza, te quedas quieto",
	Saved = "Forcejear te da tiempo hasta que alguien llegue",
	Done = "Si la barra se llena, te vuelves zombie y ahora tú atrapas",
}

local RESCUE_HINTS: { [InputKind]: string } = {
	Touch = "Sigue la línea y toca ¡RESCATAR!",
	Keyboard = "Sigue la línea y presiona E",
	Gamepad = "Sigue la línea y presiona X",
}

local STRUGGLE_HINTS: { [InputKind]: string } = {
	Touch = "Toca ¡FORCEJEAR! muchas veces",
	Keyboard = "Presiona ESPACIO muchas veces",
	Gamepad = "Presiona A muchas veces",
}

-- Título y explicación de un paso, según con qué juega la persona.
function TutorialRules.text(step: Step, input: InputKind): (string, string)
	local hint = HINTS[step]
	if step == "Rescue" then
		hint = RESCUE_HINTS[input]
	elseif step == "Trapped" then
		hint = STRUGGLE_HINTS[input]
	end
	return TITLES[step], hint or ""
end

-- Qué parte de la práctica es (1 o 2); nil al final.
function TutorialRules.partOf(step: Step): number?
	if step == "Rescue" or step == "Rescued" then
		return 1
	elseif step == "Done" then
		return nil
	end
	return 2
end

-- ¿Puede haber práctica ahora? Solo en el lobby, con vida y sin la pantalla de premios.
function TutorialRules.canPractice(info: StartInfo): boolean
	return info.alive and info.rol == nil and info.phase ~= "Results"
end

-- ¿Empieza sola? Solo si los datos ya cargaron y dicen que nunca la hizo.
function TutorialRules.shouldAutoStart(info: StartInfo): boolean
	return info.done == false and TutorialRules.canPractice(info)
end

-- En la práctica nadie se convierte: si la barra está por llenarse, vuelve a empezar.
function TutorialRules.keepAlive(
	endsAt: number,
	now: number,
	margin: number,
	conversionTime: number
): number
	if endsAt - now <= margin then
		return now + conversionTime
	end
	return endsAt
end

-- ¿Ya viene el amigo? Cuando forcejeó lo suficiente o pasó el tiempo máximo.
function TutorialRules.friendArrives(
	taps: number,
	elapsed: number,
	tapsNeeded: number,
	maxTime: number
): boolean
	return taps >= tapsNeeded or elapsed >= maxTime
end

return TutorialRules
