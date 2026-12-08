-- Mists of Pandaria Classic (5.5.x) Overrides Container
-- Loaded only on MoP Classic clients (Compat.IS_MOP == true).
-- MoP relies on live tooltip parsing, Raidbots/Pawn string imports, and user overrides.
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_MOP) then return end

OG.Data = OG.Data or {}
OG.Data.Overrides = OG.Data.Overrides or {}
OG.Data.ItemEffects = OG.Data.ItemEffects or {}
