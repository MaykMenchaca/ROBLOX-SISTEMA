--!strict
-- Tipos compartidos entre servidor y cliente.

local PlayerStateRules = require(script.Parent.PlayerStateRules)

export type Phase = "Lobby" | "Intermission" | "HeadStart" | "Round" | "Results"
export type Rol = "Humano" | "Zombie"
export type Winner = "Humanos" | "Zombies"
export type PlayerState = PlayerStateRules.PlayerState
export type MovementBase = "Humano" | "PacienteCero" | "Convertido"

return {}
