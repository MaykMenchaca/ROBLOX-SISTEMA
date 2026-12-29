--!strict
-- Valores del juego que se pueden ajustar (tiempos, distancias, velocidades).
-- Ojo: este archivo también lo ve el cliente. No pongas nada secreto aquí, y el
-- servidor nunca confía en un valor de Config que le mande el cliente.

local SkillRules = require(script.Parent.SkillRules)
local ShopRules = require(script.Parent.ShopRules)
local BuffRules = require(script.Parent.BuffRules)

-- Recargas de las habilidades (segundos). Van aquí arriba para no repetir el número.
local WATER_COOLDOWN = 4
local PUSHER_COOLDOWN = 12
local LEAP_COOLDOWN = 10
local ROAR_COOLDOWN = 18

-- Catálogo de habilidades. El tipo anotado deja pasarlo a SkillRules con --!strict.
local function skill(info: SkillRules.SkillInfo): SkillRules.SkillInfo
	return table.freeze(info)
end

local SKILLS: { [string]: SkillRules.SkillInfo } = {
	Water = skill({ side = "Humano", label = "AGUA", cooldown = WATER_COOLDOWN }),
	Pusher = skill({ side = "Humano", label = "BATE", cooldown = PUSHER_COOLDOWN }),
	Leap = skill({ side = "Zombie", label = "SALTO", cooldown = LEAP_COOLDOWN }),
	Roar = skill({ side = "Zombie", label = "RUGIDO", cooldown = ROAR_COOLDOWN }),
}
table.freeze(SKILLS)

-- Catálogo de power-ups. El tipo anotado deja pasarlo a BuffRules con --!strict.
local function buff(info: BuffRules.BuffDef): BuffRules.BuffDef
	return table.freeze(info)
end

local BUFFS: { [string]: BuffRules.BuffDef } = {
	Energy = buff({ takers = "All" }),
	Shield = buff({ takers = "Humano" }),
	Recharge = buff({ takers = "Humano" }),
	Scent = buff({ takers = "Zombie" }),
}
table.freeze(BUFFS)

-- escalera de precios de skins (monedas); sin uso hasta las skins de Blender (GDD 10)
local SKIN_PRICES = table.freeze({ 100, 250, 500, 800 })
local PRICE_PUSHER = 300
local PRICE_ROAR = 300

-- Catálogo de la tienda. El tipo anotado deja pasarlo a ShopRules con --!strict.
local function item(info: ShopRules.ItemInfo): ShopRules.ItemInfo
	return table.freeze(info)
end

local HUMAN_SKILL_COLOR = Color3.fromRGB(60, 160, 255)
local ZOMBIE_SKILL_COLOR = Color3.fromRGB(70, 200, 90)

local SHOP_ITEMS: { [string]: ShopRules.ItemInfo } = {
	Water = item({
		kind = "Skill",
		side = "Humano",
		price = 0,
		label = "Pistola de agua",
		color = HUMAN_SKILL_COLOR,
	}),
	Pusher = item({
		kind = "Skill",
		side = "Humano",
		price = PRICE_PUSHER,
		label = "Bate inflable",
		color = HUMAN_SKILL_COLOR,
	}),
	Leap = item({
		kind = "Skill",
		side = "Zombie",
		price = 0,
		label = "Salto",
		color = ZOMBIE_SKILL_COLOR,
	}),
	Roar = item({
		kind = "Skill",
		side = "Zombie",
		price = PRICE_ROAR,
		label = "Rugido",
		color = ZOMBIE_SKILL_COLOR,
	}),
}
-- Skin de prueba del método de Blender: usa un diseño ajeno, así que solo la ven el dueño del
-- juego y sus amigos (friendsOnly). Su modelo vive en ServerStorage.SkinModels del lugar.
SHOP_ITEMS.ZombiePrueba = item({
	kind = "Skin",
	side = "Humano",
	price = 0,
	label = "Zombie de prueba",
	color = Color3.fromRGB(120, 170, 110),
	friendsOnly = true,
})
table.freeze(SHOP_ITEMS)

local SHOP_ORDER = table.freeze({ "Water", "Pusher", "Leap", "Roar", "ZombiePrueba" })

return table.freeze({
	GAME_NAME = "Atrapa al Humano", -- nombre del juego (D-23)

	MIN_PLAYERS = 2, -- jugadores mínimos para empezar una ronda (jugadores)
	INTERMISSION_TIME = 20, -- espera antes de la ronda (segundos)
	VOTE_CLOSE_TIME = 6, -- lo que falta de esa espera al cerrar la votación: ahí se pone el mapa (segundos)
	HEAD_START_TIME = 10, -- ventaja de los humanos antes de soltar al zombie (segundos)
	REVEAL_TIME = 5, -- final de esa ventaja: los zombies, quietos en el mapa, ven las siluetas (segundos)
	-- Zombies al inicio según cuántos juegan (D-09, provisional): desde `minPlayers` jugadores salen `zombies`.
	INITIAL_ZOMBIE_STEPS = table.freeze({
		table.freeze({ minPlayers = 1, zombies = 1 }),
		table.freeze({ minPlayers = 15, zombies = 2 }),
		table.freeze({ minPlayers = 21, zombies = 3 }),
	}),
	ROUND_TIME = 120, -- duración de la ronda (segundos)
	RESULTS_TIME = 8, -- tiempo mostrando el resultado y los premios (segundos; se ajusta en el playtest 3.8)
	MAP_FALLBACK_RADIUS = 60, -- radio de los puntos de respaldo si no hay mapa (studs)
	MAP_FALLBACK_MIN_RADIUS = 25, -- radio mínimo del anillo: no caer sobre el lobby (studs)
	LOBBY_MIN_Z = 3000, -- el lobby está en Z = 6000 y los mapas en Z = 0: de aquí para allá es lobby (studs)
	SPAWN_HEIGHT_OFFSET = 3, -- altura extra al aparecer para no quedar enterrado (studs)
	ZOMBIE_HIGHLIGHT_NAME = "ZombieHighlight", -- nombre del resplandor en el personaje
	ZOMBIE_HIGHLIGHT_COLOR = Color3.fromRGB(60, 220, 90), -- color del resplandor del zombie (RGB)

	-- Estado y movimiento (3.2)
	HUMAN_WALK_SPEED = 16, -- velocidad base del humano (studs/s)
	ZOMBIE_SPEED_PATIENT_ZERO = 16, -- velocidad del paciente cero (studs/s, D-12)
	ZOMBIE_SPEED_CONVERTED = 16, -- velocidad del zombie convertido (studs/s, D-12)
	BASE_JUMP_HEIGHT = 7.2, -- altura de salto base (studs)
	MAX_WALK_SPEED = 40, -- tope absoluto de velocidad (studs/s)
	STUN_TIME = 2, -- duración del aturdimiento (segundos)
	STUN_SPEED_MULTIPLIER = 0.5, -- multiplicador de velocidad aturdido (×, D-14)
	IMMUNITY_TIME = 2, -- duración de la inmunidad tras el rescate (segundos, D-13)

	-- Agarre y forcejeo (3.3)
	GRAB_CONVERSION_TIME = 3, -- tiempo de agarre hasta convertir (segundos, D-11)
	STRUGGLE_REDUCTION = 0.1, -- tiempo que atrasa cada toque de forcejeo (segundos por toque, D-11)
	STRUGGLE_MIN_INTERVAL = 0.2, -- intervalo mínimo entre toques que cuentan (segundos, D-11)
	GRAB_DISTANCE = 6, -- distancia máxima para agarrar, con margen por latencia (studs)
	GRAB_COOLDOWN = 1, -- espera del zombie antes de volver a agarrar (segundos, D-15)
	GRAB_MISS_COOLDOWN = 0.5, -- espera tras un AGARRAR fallido (segundos)
	GRAB_FACE_DISTANCE = 3, -- distancia a la que queda la víctima frente al zombie (studs)
	NET_MAX_PER_SECOND = 15, -- tope de mensajes por jugador y por remote (mensajes/segundo)

	-- Sprint con energía (más emoción; D-20, propuesta hasta el playtest)
	SPRINT_MULTIPLIER = 1.5, -- multiplicador de velocidad al correr (×)
	SPRINT_DRAIN_TIME = 4, -- de energía llena a vacía corriendo (segundos)
	SPRINT_REGEN_DELAY = 1.5, -- espera antes de recargar al soltar o vaciarse (segundos)
	SPRINT_REGEN_TIME = 9, -- de energía vacía a llena (segundos)
	SPRINT_MIN_START = 0.15, -- energía mínima para empezar a correr (fracción)
	SPRINT_TICK = 0.1, -- cada cuánto se recalcula la energía (segundos)
	STAMINA_STEP = 0.05, -- redondeo del atributo de energía (fracción)
	SPRINT_AUTO_RESUME = 0.5, -- energía con la que la palanca vuelve a correr sola tras vaciarse (fracción)
	STICK_RUN_DISTANCE = 95, -- cuánto se sube la palanca para correr (píxeles; caminar normal usa unos 60)
	STICK_LOCK_DISTANCE = 180, -- a qué altura queda el candado para seguir corriendo (píxeles)
	SPRINT_MAX_PER_SECOND = 10, -- tope de mensajes de sprint por jugador (mensajes/segundo)

	-- Momentos (más emoción; propuesta hasta el playtest)
	NEAR_MISS_PROGRESS = 0.8, -- fracción de la barra a partir de la cual un rescate cuenta "por poco" (fracción)
	FINAL_COUNTDOWN_FROM = 10, -- desde qué segundo se cuenta al final de la ronda (segundos)
	MOMENT_TEXT_TIME = 1.2, -- duración del texto grande de un momento (segundos)
	MOMENT_MAX_COUNT = 999, -- tope del conteo aceptado en un momento (cantidad)
	SPRINT_FOV_BOOST = 8, -- campo de visión extra al correr (grados)
	SPRINT_FOV_TIME = 0.2, -- duración del cambio de campo de visión (segundos)

	-- Rescate (3.4)
	RESCUE_DISTANCE = 6, -- distancia a la que el cliente muestra el botón de rescatar (studs, GDD 7)
	RESCUE_DISTANCE_MARGIN = 2, -- tolerancia extra del servidor por latencia (studs)
	RESCUE_BOOST_MULTIPLIER = 1.3, -- multiplicador de velocidad de rescatador y rescatado (×, D-16)
	RESCUE_BOOST_TIME = 2.5, -- duración del impulso de rescatador y rescatado (segundos, D-16)

	-- Barra y efectos del agarre (3.5)
	GRAB_BAR_MAX_DISTANCE = 120, -- hasta dónde se ven la barra y los textos de efectos de otros jugadores (studs)
	FX_BURST_PARTICLES = 12, -- partículas por ráfaga (partículas)
	FX_TEXT_TIME = 1, -- duración de los textos flotantes (segundos)
	FX_SOUND_MAX_DISTANCE = 80, -- a partir de esta distancia no se oye (studs)
	CAMERA_SHAKE_TIME = 0.25, -- duración del temblor de cámara (segundos)
	CAMERA_SHAKE_STRENGTH = 0.3, -- desplazamiento máximo de la cámara (studs)
	HIT_FX_MAX_DISTANCE = 110, -- más lejos que esto no se dibujan los golpes (studs)
	HIT_SHAKE_TIME = 0.22, -- temblor de cámara de quien da el golpe (segundos)
	HIT_SHAKE_STRENGTH = 0.45, -- fuerza de ese temblor (studs)

	-- Premios (3.6)
	AWARDS_MIN_SCORE = 1, -- mínimo para ganar Héroe o Mejor zombie (rescates o conversiones)
	AWARDS_MAX_NAMES = 2, -- nombres visibles en una tarjeta antes del "+N" (nombres)

	-- Habilidades (4.8; GDD 10, propuesta hasta 4.9)
	WATER_RANGE = 30, -- alcance del chorro: va solo al zombie más cercano que se vea (studs)
	WATER_PUSH = 8, -- distancia que empuja el agua (studs)
	AIM_MIN_Y = -0.8, -- componente Y mínima de la dirección que manda el cliente
	AIM_UNIT_TOLERANCE = 0.1, -- tolerancia del largo de la dirección enviada
	WATER_COOLDOWN = WATER_COOLDOWN, -- recarga del agua (segundos)
	PUSHER_RANGE = 11, -- alcance del bate (studs; el zombie agarra a 6, así da tiempo de reaccionar)
	PUSHER_LAG_SLACK = 1.5, -- alcance extra que perdona el servidor por la latencia: si la zona se ve naranja, le das (studs)
	PUSHER_PUSH = 18, -- distancia que empuja el empujador (studs)
	PUSHER_CONE = 120, -- apertura del cono del empujador (grados)
	PUSHER_COOLDOWN = PUSHER_COOLDOWN, -- recarga del empujador (segundos)
	PUSH_SLOW_MULTIPLIER = 0.5, -- velocidad del zombie tras ser empujado (×)
	PUSH_SLOW_TIME = 1, -- duración del freno tras el empuje (segundos)
	PUSH_PROTECTION_TIME = 3, -- tiempo sin poder volver a ser empujado (segundos)
	PUSH_TIME = 0.25, -- duración del empuje (segundos, propuesta)
	PUSH_MAX_FORCE = 100000, -- fuerza máxima del empuje (fuerza de LinearVelocity, propuesta)
	LEAP_DISTANCE = 20, -- distancia del salto del zombie (studs)
	LEAP_TIME = 0.5, -- duración del salto (segundos)
	LEAP_COOLDOWN = LEAP_COOLDOWN, -- recarga del salto (segundos)
	ROAR_WINDUP = 0.4, -- aviso antes del rugido (segundos)
	ROAR_WINDUP_WALK = 0.5, -- velocidad del zombie durante el aviso: sigue moviéndose, más lento (×)
	ROAR_RADIUS = 30, -- radio del rugido (studs)
	ROAR_SLOW_MULTIPLIER = 0.85, -- velocidad de los humanos alcanzados por el rugido (×)
	ROAR_SLOW_TIME = 3, -- duración del freno del rugido (segundos)
	ROAR_EXHAUST_TIME = 3, -- segundos sin energía (no recarga) de los humanos alcanzados
	ROAR_COOLDOWN = ROAR_COOLDOWN, -- recarga del rugido (segundos)
	SKILL_MAX_PER_SECOND = 4, -- tope de peticiones de usar habilidad (mensajes/segundo)
	SKILL_SELECT_MAX_PER_SECOND = 6, -- tope de cambios en la barra de abajo (mensajes/segundo)
	SKILL_ID_MAX_LENGTH = 32, -- largo máximo del nombre de habilidad que manda el cliente (caracteres)
	SKILLS = SKILLS,
	-- Habilidades de cada bando; la primera es la equipada por defecto.
	SKILL_ORDER = table.freeze({
		Humano = table.freeze({ "Water", "Pusher" }),
		Zombie = table.freeze({ "Leap", "Roar" }),
	}),

	-- Zona del lobby para probar las habilidades antes de comprarlas
	TRAINING_PAD_TAG = "TrainingPad", -- etiqueta de los pedestales (atributo SkillId)
	TRAINING_DUMMY_TAG = "TrainingDummy", -- etiqueta de los puntos con muñeco
	TRAINING_PAD_DISTANCE = 3.6, -- distancia al pedestal para que preste la habilidad (studs)
	TRAINING_RADIUS = 27, -- al alejarse esto del centro de la zona se quita (studs)
	TRAINING_TICK = 0.15, -- cada cuánto se revisa quién está en la zona (segundos)
	TRAINING_COOLDOWN = 2, -- recarga de las habilidades al practicar (segundos)
	TRAINING_HIT_ANGLE = 60, -- cuánto se dobla el muñeco con un golpe (grados)
	TRAINING_ROAR_ANGLE = 25, -- cuánto se dobla el muñeco con el rugido (grados)

	-- Práctica para jugadores nuevos (5.5): todo ocurre en la pantalla de quien practica
	TUTORIAL_START_DELAY = 1.5, -- espera en el lobby antes de empezar sola (segundos)
	TUTORIAL_DISTANCE = 16, -- a qué distancia aparecen los muñecos (studs)
	TUTORIAL_ZOMBIE_SPEED = 26, -- velocidad del zombie de práctica: más que correr (studs/s)
	TUTORIAL_FRIEND_SPEED = 26, -- velocidad del amigo que llega a salvarte (studs/s)
	TUTORIAL_CHASE_TIME = 5, -- persecución máxima antes de atraparte (segundos)
	TUTORIAL_TAPS = 8, -- toques de forcejeo para que llegue tu amigo (toques)
	TUTORIAL_TRAPPED_TIME = 8, -- si no forcejeas, tu amigo llega igual (segundos)
	TUTORIAL_READ_TIME = 2.6, -- pausa para leer entre pasos (segundos)
	TUTORIAL_END_TIME = 4, -- cuánto se ve el mensaje final (segundos)
	RESCUE_TIPS = 2, -- avisos de "rescátalo" por visita, para quien apenas aprende (veces)

	-- Power-ups (más emoción; propuesta hasta el playtest)
	BUFFS = BUFFS, -- catálogo de power-ups (quién puede tomarlos)
	BUFF_ORDER = table.freeze({ "Energy", "Shield", "Recharge", "Scent" }), -- mismo peso
	BUFF_MAX_ACTIVE = 3, -- power-ups a la vez como máximo (buffs)
	BUFF_SPAWN_INTERVAL = 15, -- espera entre intentos de crear un power-up (segundos)
	BUFF_FIRST_DELAY = 10, -- primer power-up tras soltar a los zombies (segundos)
	BUFF_PICKUP_DISTANCE = 6, -- distancia para tomar un power-up (studs)
	BUFF_PICKUP_TICK = 0.15, -- cada cuánto se revisa quién toma un power-up (segundos)
	SHIELD_TIME = 3, -- duración del escudo (segundos)
	SCENT_TIME = 3, -- duración del olfato (segundos)
	BUFF_SPAWN_TAG = "BuffSpawn", -- etiqueta de los puntos de aparición en el mapa
	BUFF_FOLDER = "Buffs", -- carpeta del Workspace con los power-ups activos
	BUFF_PRACTICE_TAG = "BuffPractice", -- etiqueta de los pedestales del lobby para probarlos
	BUFF_PRACTICE_DISTANCE = 4, -- distancia para tomar uno de práctica (studs)
	BUFF_PRACTICE_DELAY = 4, -- espera hasta que vuelve el de práctica (segundos)

	-- Modo Estampida (5.2; GDD 11, propuesta hasta el playtest)
	STAMPEDE_MIN_PLAYERS = 3, -- jugadores mínimos para jugar Estampida (jugadores)
	CROSS_TIME = 12, -- duración del primer cruce (segundos)
	CROSS_TIME_STEP = 1, -- cuánto se acorta cada cruce siguiente (segundos)
	CROSS_TIME_MIN = 8, -- duración mínima de un cruce (segundos)
	CROSS_REST_TIME = 5, -- descanso entre cruces (segundos)
	CROSS_GRACE_TIME = 4, -- prórroga después de que terminan los agarres (segundos)
	CROSS_MAX_EXTENSION = 10, -- tope total de la prórroga (segundos)
	STAMPEDE_MAX_CROSSES = 8, -- cruces máximos por ronda (cruces)
	STAMPEDE_GUARD_INTERVAL = 0.2, -- cada cuánto se saca a los zombies de las zonas (segundos, propuesta)
	ZONE_PUSH_MARGIN = 2, -- a qué distancia del borde queda el zombie expulsado (studs, propuesta)
	ZONE_SPAWN_INSET = 3, -- distancia mínima al borde al aparecer en una zona (studs, propuesta)
	CROSS_BANNER_TIME = 2, -- tiempo que se ve el cartel del cruce (segundos, propuesta)

	-- Mapas interactivos (docs/mapas/interactivo.md; propuesta hasta el playtest)
	EVENT_WARNING = 3, -- aviso antes de un evento de mapa (segundos)
	EVENT_END_MARGIN = 10, -- el evento termina al menos así de lejos del final de la ronda (segundos)
	BLACKOUT_EXHAUST_TIME = 1, -- susto del apagón: la energía de todos baja a cero y espera esto para recargar (segundos)
	SIGHT_PULSE_EVERY = 4, -- a oscuras, cada cuánto ve el zombie las siluetas (segundos)
	SIGHT_PULSE_TIME = 0.8, -- cuánto dura cada destello (segundos)
	LAMP_MAX_PER_SECOND = 5, -- tope de prender o apagar la linterna (mensajes/segundo)
	TIDE_RAMP = 5, -- lo que tarda en subir la marea, y en bajar (segundos)
	TIDE_GRACE = 1.5, -- tiempo que el servidor deja estar en el agua antes de sacarte (segundos)
	DOOR_MOVE_TIME = 1.2, -- lo que tarda una puerta en abrirse o cerrarse (segundos)
	DOOR_DURATION = 6, -- cuánto queda abierta si la pieza no lo dice (segundos)
	LEVER_DISTANCE = 10, -- distancia para usar una palanca (studs)
	LEVER_DISTANCE_MARGIN = 4, -- tolerancia extra del servidor por latencia (studs)
	LEVER_COOLDOWN = 8, -- espera después de que se cierran sus puertas (segundos)
	-- Horario del metro: puertas cerradas, aviso y abiertas (segundos).
	METRO_TIMES = table.freeze({ closed = 14, warning = 3, open = 5 }),
	METRO_FADE = 0.4, -- lo que tarda la pantalla en taparse antes del viaje (segundos)
	METRO_STREAM_TIMEOUT = 2, -- espera máxima a que el cliente reciba la otra parada (segundos)
	ZIPLINE_SPEED = 40, -- velocidad de la tirolesa si la pieza no lo dice (studs/s)
	ZIPLINE_HEIGHT = 6, -- altura del cuerpo sobre la línea de A a B si la pieza no lo dice (studs)

	-- Humanos del mapa y zombies coleccionables (4.14; GDD 12, propuesta hasta el playtest 4.9)
	-- Humanos extra del mapa y zombie de premio: en pausa (D-27). Con true vuelven a salir.
	COLLECTIBLES_ENABLED = false,
	NPC_BASE_COUNT = 3, -- humanos del mapa a la vez, como mínimo (humanos)
	NPC_PLAYERS_PER_EXTRA = 3, -- uno más por cada tantos jugadores (jugadores)
	NPC_MAX_COUNT = 7, -- tope de humanos del mapa a la vez (humanos)
	NPC_PRIZES_PER_ROUND = 2, -- zombies que cada jugador puede ganar por ronda (zombies)
	NPC_RESPAWN_TIME = 8, -- espera hasta que sale otro humano (segundos)
	NPC_WALK_SPEED = 7, -- velocidad paseando (studs/s)
	NPC_FLEE_SPEED = 14.5, -- velocidad huyendo: menos que un zombie caminando (studs/s)
	NPC_SCARE_DISTANCE = 26, -- a esta distancia de un zombie empieza a huir (studs)
	NPC_FLEE_DISTANCE = 30, -- qué tan lejos intenta huir cada vez (studs)
	NPC_WANDER_DISTANCE = 22, -- qué tan lejos pasea cada vez (studs)
	NPC_TICK = 0.15, -- cada cuánto deciden qué hacer (segundos)
	NPC_FLEE_REPLAN = 1, -- cada cuánto busca otro camino mientras huye (segundos)
	NPC_STUCK_TIME = 1.2, -- sin avanzar este tiempo, cambia de camino (segundos)
	NPC_STUCK_MAX = 3, -- veces atorado antes de aparecer en otro lugar (veces)
	NPC_REVEAL_TIME = 3.5, -- cuánto se ve el zombie que salió (segundos)
	ZOMBIE_MODELS_FOLDER = "ZombieModels", -- carpeta de ReplicatedStorage con los coleccionables
	NPC_FOLDER = "HumanNpcs", -- carpeta del Workspace con los humanos del mapa
	REFUGE_FOLDER = "Refuge", -- carpeta del Workspace con el refugio
	REFUGE_RADIUS = 7, -- distancia al centro del refugio para entregar (studs)
	REFUGE_MIN_DISTANCE = 80, -- el refugio aparece al menos así de lejos (studs)

	-- Monedas (4.5; GDD 10, propuesta hasta el playtest 4.9)
	MIN_PAID_ROUND_TIME = 45, -- duración mínima de la ronda para pagar ronda y victoria (segundos, propuesta)
	ROUND_COINS = 10, -- por jugar la ronda sin quedarse quieto (monedas)
	SURVIVE_COINS = 2, -- por seguir vivo como humano en cada intervalo (monedas)
	SURVIVE_INTERVAL = 10, -- cada cuánto se paga sobrevivir (segundos)
	RESCUE_COINS = 15, -- por rescatar a un humano (monedas)
	RESCUE_PAID_MAX = 4, -- rescates pagados como máximo (rescates/ronda)
	INFECT_COINS = 10, -- por convertir a un humano (monedas)
	INFECT_PAID_MAX = 6, -- conversiones pagadas como máximo (conversiones/ronda)
	HUMAN_WIN_COINS = 20, -- a cada sobreviviente si ganan los humanos (monedas)
	ZOMBIE_WIN_COINS = 10, -- a cada zombie si ganan los zombies (monedas)
	CROSS_COINS = 3, -- por completar un cruce en Estampida (monedas)
	WELCOME_COINS = 50, -- regalo de bienvenida, una sola vez (monedas)
	GROUP_BONUS = 10, -- extra por ser del grupo (%)
	GROUP_ID = 0, -- id del grupo de Roblox; 0 = sin grupo: bono apagado
	AFK_MIN_MOVE = 8, -- recorrido mínimo para no contar como quieto (studs, propuesta)
	AFK_MAX_STEP = 60, -- avance máximo creíble entre dos muestras (studs por muestra, propuesta)
	REWARD_SAMPLE_INTERVAL = 1, -- cada cuánto se mira cuánto se movió cada quien (segundos, propuesta)

	-- Tienda (4.6; GDD 10, propuesta hasta el playtest 4.9)
	SKIN_PRICES = SKIN_PRICES, -- escalera de precios de skins (monedas); sin uso hasta las skins de Blender (GDD 10)
	PRICE_PUSHER = PRICE_PUSHER, -- precio del empujador inflable (monedas)
	PRICE_ROAR = PRICE_ROAR, -- precio del rugido (monedas)
	SHOP_ID_MAX_LENGTH = 32, -- largo máximo del nombre de artículo que manda el cliente (caracteres)
	SHOP_BUY_MAX_PER_SECOND = 1, -- tope de peticiones de compra (mensajes/segundo)
	SHOP_EQUIP_MAX_PER_SECOND = 2, -- tope de peticiones de equipar (mensajes/segundo)
	SHOP_ITEMS = SHOP_ITEMS,
	-- Orden de las tarjetas en la tienda.
	SHOP_ORDER = SHOP_ORDER,
})
