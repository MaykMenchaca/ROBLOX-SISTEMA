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
})
