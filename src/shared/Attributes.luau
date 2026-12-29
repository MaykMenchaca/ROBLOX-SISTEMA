--!strict
-- Nombres de los atributos que el servidor pone y el cliente lee.
-- Usar estas constantes evita errores de escritura en los textos.

return table.freeze({
	PHASE = "Phase",
	TIME_LEFT = "TimeLeft",
	PLAYER_COUNT = "PlayerCount",
	HUMANS_LEFT = "HumansLeft",
	WINNER = "Winner",
	LAST_SURVIVOR = "LastSurvivor",
	ROL = "Rol",
	STATE = "State",
	GRAB_ENDS_AT = "GrabEndsAt",
	HUMAN_SKILL = "HumanSkill",
	ZOMBIE_SKILL = "ZombieSkill",
	SKILL_READY_AT = "SkillReadyAt",
	-- Zombie recién empujado: hasta cuándo no lo pueden volver a empujar (hora de
	-- GetServerTimeNow; nil = nunca lo han empujado). Solo lo escribe SkillService.
	PUSH_SAFE_UNTIL = "PushSafeUntil",
	-- Habilidad prestada para practicar en el lobby. Solo la escribe SkillService.
	TRIAL_SKILL = "TrialSkill",
	-- Habilidad que presta un pedestal de práctica (atributo de la parte, lo pone el mapa).
	SKILL_ID = "SkillId",
	-- true los segundos en que los zombies, quietos, ven la silueta de los humanos antes de
	-- empezar. Solo lo escribe RoundService.
	REVEALING = "Revealing",
	-- true si el humano apagó su linterna (nil = prendida). Solo lo escribe LampService.
	LAMP_OFF = "LampOff",
	MODE = "Mode",
	-- Mapa puesto (id de Maps). Solo lo escribe MapService.
	MAP = "Map",
	-- Mapa elegido a mano por el dueño ("" = automático). Solo lo escribe RoundService.
	FORCED_MAP = "ForcedMap",
	-- Mapas que se pueden votar ahora, separados por coma ("" = votación cerrada), y el voto de
	-- cada jugador (atributo del Player). Solo los escribe MapVoteService.
	VOTE_OPTIONS = "VoteOptions",
	MAP_VOTE = "MapVote",
	-- Mapa por el que se vota al entrar a un portal (atributo de la parte, lo pone el lobby).
	MAP_ID = "MapId",
	-- true si el jugador puede elegir y visitar mapas (el dueño). Solo FriendAccessService.
	MAP_ACCESS = "MapAccess",
	-- Mapas que existen en este lugar, separados por coma. Solo lo escribe MapService.
	MAP_LIST = "MapList",
	-- Evento del mapa: cuál ("" = ninguno), cuándo empieza (antes de eso es el aviso) y cuándo
	-- termina, con la hora de GetServerTimeNow. Solo los escribe MapEventService.
	MAP_EVENT = "MapEvent",
	MAP_EVENT_STARTS_AT = "MapEventStartsAt",
	MAP_EVENT_ENDS_AT = "MapEventEndsAt",
	-- Puertas y puentes (atributos de la pieza): dónde va cerrada y a qué hora empieza a abrirse
	-- y a cerrarse (sin ellas = cerrada). Solo los escribe DoorService.
	DOOR_CLOSED = "ClosedCFrame",
	DOOR_OPENED_AT = "OpenedAt",
	DOOR_CLOSES_AT = "ClosesAt",
	-- Metro: segundos que se corre el horario, a qué parada lleva cada una (atributo de la
	-- parada; sin él no hay viaje) y, en el jugador que viaja, a cuál va.
	-- Solo los escribe MetroService.
	METRO_OFFSET = "MetroOffset",
	METRO_NEXT = "NextStop",
	METRO_RIDE = "MetroRide",
	CROSS_NUMBER = "CrossNumber",
	-- Cruces de la ronda (depende del mapa). Solo lo escribe StampedeService.
	CROSS_COUNT = "CrossCount",
	CROSS_TARGET = "CrossTarget",
	CROSS_TARGET_POSITION = "CrossTargetPosition",
	-- Monedas del jugador (atributo del Player). Solo lo escribe DataService.
	COINS = "Coins",
	-- Tienda (4.6): lo comprado (ids separados por coma) y la skin puesta ("" = ninguna).
	-- Solo los escribe DataService.
	OWNED = "Owned",
	HUMAN_SKIN = "HumanSkin",
	ZOMBIE_SKIN = "ZombieSkin",
	-- ¿Ya hizo o saltó la práctica para nuevos? nil hasta que cargan los datos.
	-- Solo lo escribe DataService.
	TUTORIAL_DONE = "TutorialDone",
	-- true si el jugador es el dueño del juego o su amigo (ve los artículos de prueba).
	-- Solo lo escribe FriendAccessService.
	FRIEND_ACCESS = "FriendAccess",
	-- Correr: energía (0 a 1, en pasos de 0.05) y si está corriendo.
	-- Solo los escribe SprintService.
	STAMINA = "Stamina",
	SPRINTING = "Sprinting",
	-- Power-ups: escudo hasta (hora de GetServerTimeNow), objetivo del olfato
	-- (UserId) e id del buff en la parte. Solo los escribe BuffService.
	SHIELD_UNTIL = "ShieldUntil",
	SCENT_TARGET = "ScentTarget",
	BUFF_ID = "BuffId",
	-- Humanos del mapa (4.14). NPC_FREE va en el modelo: true = se puede atrapar o rescatar.
	-- En el jugador: zombies que ya ganó en la ronda y si lleva a uno cargando.
	-- Solo los escribe HumanNpcService.
	NPC_FREE = "NpcFree",
	NPC_PRIZES = "NpcPrizes",
	CARRYING = "Carrying",
	-- Mejores de la semana: la tabla en texto JSON ("" = vacía o cargando) y, en cada jugador,
	-- sus rescates y atrapados de la semana. Solo los escribe LeaderboardService.
	WEEKLY_TOP = "WeeklyTop",
	WEEK_RESCUES = "WeekRescues",
	WEEK_CATCHES = "WeekCatches",
	-- true mientras miras la ronda desde el lobby. Solo existe en tu pantalla: lo pone
	-- SpectateController y nadie más lo ve.
	WATCHING = "Watching",
})
