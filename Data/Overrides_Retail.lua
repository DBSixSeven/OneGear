-- Retail / Mainline Overrides Container
-- Loaded only on Retail clients (Compat.IS_RETAIL == true).
-- Retail relies on live tooltip parsing, Raidbots/Pawn string imports, and user overrides.
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_RETAIL) then return end

OG.Data = OG.Data or {}
OG.Data.Overrides = OG.Data.Overrides or {}
OG.Data.ItemEffects = OG.Data.ItemEffects or {}
