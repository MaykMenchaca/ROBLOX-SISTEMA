--!strict
-- Tipos compartidos entre servidor y cliente.

local AwardRules = require(script.Parent.AwardRules)
local GrabRules = require(script.Parent.GrabRules)
local MomentRules = require(script.Parent.MomentRules)
local PlayerStateRules = require(script.Parent.PlayerStateRules)
local SkillRules = require(script.Parent.SkillRules)
local StampedeRules = require(script.Parent.StampedeRules)

export type Phase = "Lobby" | "Intermission" | "HeadStart" | "Round" | "Results"
export type Rol = "Humano" | "Zombie"
export type Winner = "Humanos" | "Zombies"
export type PlayerState = PlayerStateRules.PlayerState
export type MovementBase = "Humano" | "PacienteCero" | "Convertido"
export type GrabEndReason = GrabRules.GrabEndReason
export type AwardCard = AwardRules.AwardCard
export type RoundAwards = AwardRules.RoundAwards
export type SkillId = SkillRules.SkillId
export type SkillResult = SkillRules.SkillResult
export type MomentKind = MomentRules.MomentKind
export type SkillFeedbackKind = "Hit" | "Bonk" | "Swing" | "Water" | "Leap" | "RoarWarn" | "Roar"
export type Mode = StampedeRules.Mode
export type ZoneName = StampedeRules.ZoneName

return {}
