--!strict
-- Tipos compartidos entre servidor y cliente.

local AwardRules = require(script.Parent.AwardRules)
local GrabRules = require(script.Parent.GrabRules)
local PlayerStateRules = require(script.Parent.PlayerStateRules)

export type Phase = "Lobby" | "Intermission" | "HeadStart" | "Round" | "Results"
export type Rol = "Humano" | "Zombie"
export type Winner = "Humanos" | "Zombies"
export type PlayerState = PlayerStateRules.PlayerState
export type MovementBase = "Humano" | "PacienteCero" | "Convertido"
export type GrabEndReason = GrabRules.GrabEndReason
export type AwardCard = AwardRules.AwardCard
export type RoundAwards = AwardRules.RoundAwards

return {}
