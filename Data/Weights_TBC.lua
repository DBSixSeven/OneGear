-- Burning Crusade Anniversary / TBC Classic (2.5.x) Stat Weights (9 Classes, 28 Specs)
-- Loaded only on TBC clients (Compat.IS_TBC == true).
-- Rating weights (CritRating, HitRating, HasteRating, ExpertiseRating, DefenseRating, DodgeRating, ParryRating, BlockRating, Resilience)
-- are per 1 Combat Rating point at Level 70 (not per 1%).
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_TBC) then return end

OG.Data = OG.Data or {}
OG.Data.Weights = {
    -- WARRIOR (classID = 1)
    {
        class = "WARRIOR", classID = 1, key = "arms", specID = 1, role = "MELEE", label = "Arms", source = "TBC Baseline",
        max = { Strength = 1.0, Agility = 0.72, Ap = 0.46, CritRating = 0.85, HitRating = 1.15, HasteRating = 0.78, ExpertiseRating = 1.10, ArmorPenetration = 0.16, MeleeDps = 3.8, Stamina = 0.12, Armor = 0.01, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "WARRIOR", classID = 1, key = "fury", specID = 2, role = "MELEE", label = "Fury", source = "TBC Baseline",
        max = { Strength = 1.0, Agility = 0.74, Ap = 0.46, CritRating = 0.88, HitRating = 1.10, HasteRating = 0.92, ExpertiseRating = 1.15, ArmorPenetration = 0.16, MeleeDps = 3.2, Stamina = 0.12, Armor = 0.01, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "WARRIOR", classID = 1, key = "protection", specID = 3, role = "TANK", label = "Protection", source = "TBC Baseline",
        max = { Stamina = 1.0, Armor = 0.12, DefenseRating = 1.15, DodgeRating = 1.05, ParryRating = 1.0, BlockRating = 0.70, BlockValue = 0.45, ExpertiseRating = 0.95, HitRating = 0.75, Strength = 0.42, Agility = 0.65, Ap = 0.18, MeleeDps = 0.9, Resilience = 0.45, AllResist = 0.25, Socket = 18, ProcDps = 1.1, ProcHps = 0.9 },
    },

    -- PALADIN (classID = 2)
    {
        class = "PALADIN", classID = 2, key = "holy", specID = 1, role = "HEALER", label = "Holy", source = "TBC Baseline",
        max = { Healing = 1.0, SpellDamage = 0.35, Intellect = 0.92, CritRating = 0.82, HasteRating = 0.88, Mp5 = 1.45, Spirit = 0.22, Stamina = 0.12, Resilience = 0.08, Socket = 16, ProcDps = 0.2, ProcHps = 1.6 },
    },
    {
        class = "PALADIN", classID = 2, key = "protection", specID = 2, role = "TANK", label = "Protection", source = "TBC Baseline",
        max = { Stamina = 1.0, Armor = 0.14, DefenseRating = 1.15, DodgeRating = 1.0, ParryRating = 0.92, BlockRating = 0.80, BlockValue = 0.45, SpellDamage = 0.62, HolySpellDamage = 0.62, Intellect = 0.30, Strength = 0.30, HitRating = 0.65, ExpertiseRating = 0.60, MeleeDps = 0.7, Resilience = 0.45, Socket = 18, ProcDps = 1.0, ProcHps = 0.9 },
    },
    {
        class = "PALADIN", classID = 2, key = "retribution", specID = 3, role = "MELEE", label = "Retribution", source = "TBC Baseline",
        max = { Strength = 1.0, Agility = 0.68, Ap = 0.45, CritRating = 0.86, HitRating = 1.15, HasteRating = 0.85, ExpertiseRating = 1.10, ArmorPenetration = 0.12, SpellDamage = 0.35, MeleeDps = 3.5, Intellect = 0.20, Stamina = 0.12, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.08 },
    },

    -- HUNTER (classID = 3)
    {
        class = "HUNTER", classID = 3, key = "beast_mastery", specID = 1, role = "RANGED", label = "Beast Mastery", source = "TBC Baseline",
        max = { Agility = 1.0, Ap = 0.42, Rap = 0.42, CritRating = 0.86, HitRating = 1.15, HasteRating = 0.95, ArmorPenetration = 0.16, RangedDps = 3.0, Intellect = 0.30, Mp5 = 0.45, Stamina = 0.10, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "HUNTER", classID = 3, key = "marksmanship", specID = 2, role = "RANGED", label = "Marksmanship", source = "TBC Baseline",
        max = { Agility = 1.0, Ap = 0.44, Rap = 0.44, CritRating = 0.90, HitRating = 1.15, HasteRating = 0.84, ArmorPenetration = 0.16, RangedDps = 3.2, Intellect = 0.32, Mp5 = 0.45, Stamina = 0.10, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "HUNTER", classID = 3, key = "survival", specID = 3, role = "RANGED", label = "Survival", source = "TBC Baseline",
        max = { Agility = 1.0, Ap = 0.36, Rap = 0.36, CritRating = 0.82, HitRating = 1.10, HasteRating = 0.78, ArmorPenetration = 0.14, RangedDps = 2.8, Intellect = 0.28, Mp5 = 0.40, Stamina = 0.10, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.05 },
    },

    -- ROGUE (classID = 4)
    {
        class = "ROGUE", classID = 4, key = "combat", specID = 2, role = "MELEE", label = "Combat", source = "TBC Baseline",
        max = { Agility = 1.0, Strength = 0.50, Ap = 0.48, CritRating = 0.84, HitRating = 1.25, HasteRating = 1.05, ExpertiseRating = 1.20, ArmorPenetration = 0.16, MeleeDps = 3.2, Stamina = 0.10, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "ROGUE", classID = 4, key = "assassination", specID = 1, role = "MELEE", label = "Assassination", source = "TBC Baseline",
        max = { Agility = 1.0, Strength = 0.48, Ap = 0.46, CritRating = 0.88, HitRating = 1.20, HasteRating = 0.98, ExpertiseRating = 1.15, ArmorPenetration = 0.14, MeleeDps = 2.9, Stamina = 0.10, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "ROGUE", classID = 4, key = "subtlety", specID = 3, role = "MELEE", label = "Subtlety", source = "TBC Baseline",
        max = { Agility = 1.0, Strength = 0.48, Ap = 0.46, CritRating = 0.82, HitRating = 1.05, HasteRating = 0.86, ExpertiseRating = 1.05, ArmorPenetration = 0.14, MeleeDps = 3.0, Stamina = 0.14, Resilience = 0.15, Socket = 16, ProcDps = 1.8, ProcHps = 0.05 },
    },

    -- PRIEST (classID = 5)
    {
        class = "PRIEST", classID = 5, key = "discipline", specID = 1, role = "HEALER", label = "Discipline", source = "TBC Baseline",
        max = { Healing = 1.0, SpellDamage = 0.35, Spirit = 0.65, Intellect = 0.55, Mp5 = 1.20, CritRating = 0.68, HasteRating = 0.78, Stamina = 0.14, Resilience = 0.14, Socket = 16, ProcDps = 0.2, ProcHps = 1.6 },
    },
    {
        class = "PRIEST", classID = 5, key = "holy", specID = 2, role = "HEALER", label = "Holy", source = "TBC Baseline",
        max = { Healing = 1.0, SpellDamage = 0.35, Spirit = 0.78, Intellect = 0.55, Mp5 = 1.35, HasteRating = 0.90, CritRating = 0.62, Stamina = 0.12, Resilience = 0.08, Socket = 16, ProcDps = 0.2, ProcHps = 1.6 },
    },
    {
        class = "PRIEST", classID = 5, key = "shadow", specID = 3, role = "CASTER", label = "Shadow", source = "TBC Baseline",
        max = { SpellDamage = 1.0, ShadowSpellDamage = 1.0, HitRating = 1.25, HasteRating = 0.95, CritRating = 0.70, Intellect = 0.35, Spirit = 0.25, Mp5 = 0.45, SpellPenetration = 0.30, Stamina = 0.12, Resilience = 0.08, Socket = 15, ProcDps = 1.6, ProcHps = 0.15 },
    },

    -- SHAMAN (classID = 7)
    {
        class = "SHAMAN", classID = 7, key = "elemental", specID = 1, role = "CASTER", label = "Elemental", source = "TBC Baseline",
        max = { SpellDamage = 1.0, NatureSpellDamage = 0.78, FireSpellDamage = 0.22, HitRating = 1.20, HasteRating = 1.05, CritRating = 0.88, Intellect = 0.42, Mp5 = 0.55, Spirit = 0.10, SpellPenetration = 0.30, Stamina = 0.12, Resilience = 0.08, Socket = 15, ProcDps = 1.6, ProcHps = 0.08 },
    },
    {
        class = "SHAMAN", classID = 7, key = "enhancement", specID = 2, role = "MELEE", label = "Enhancement", source = "TBC Baseline",
        max = { Strength = 1.0, Agility = 0.76, Ap = 0.46, CritRating = 0.92, HitRating = 1.18, HasteRating = 1.02, ExpertiseRating = 1.15, ArmorPenetration = 0.14, SpellDamage = 0.38, Intellect = 0.32, MeleeDps = 3.2, Stamina = 0.12, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.1 },
    },
    {
        class = "SHAMAN", classID = 7, key = "restoration", specID = 3, role = "HEALER", label = "Restoration", source = "TBC Baseline",
        max = { Healing = 1.0, SpellDamage = 0.35, Mp5 = 1.65, HasteRating = 1.05, CritRating = 0.72, Intellect = 0.55, Spirit = 0.25, Stamina = 0.12, Resilience = 0.08, Socket = 16, ProcDps = 0.2, ProcHps = 1.6 },
    },

    -- MAGE (classID = 8)
    {
        class = "MAGE", classID = 8, key = "arcane", specID = 1, role = "CASTER", label = "Arcane", source = "TBC Baseline",
        max = { SpellDamage = 1.0, ArcaneSpellDamage = 0.78, FrostSpellDamage = 0.22, HitRating = 1.25, HasteRating = 1.05, CritRating = 0.82, Intellect = 0.65, Mp5 = 0.75, Spirit = 0.30, SpellPenetration = 0.30, Stamina = 0.12, Resilience = 0.08, Socket = 15, ProcDps = 1.6, ProcHps = 0.05 },
    },
    {
        class = "MAGE", classID = 8, key = "fire", specID = 2, role = "CASTER", label = "Fire", source = "TBC Baseline",
        max = { SpellDamage = 1.0, FireSpellDamage = 0.95, HitRating = 1.25, HasteRating = 1.05, CritRating = 0.96, Intellect = 0.45, Mp5 = 0.45, Spirit = 0.20, SpellPenetration = 0.30, Stamina = 0.12, Resilience = 0.08, Socket = 15, ProcDps = 1.6, ProcHps = 0.05 },
    },
    {
        class = "MAGE", classID = 8, key = "frost", specID = 3, role = "CASTER", label = "Frost", source = "TBC Baseline",
        max = { SpellDamage = 1.0, FrostSpellDamage = 0.95, HitRating = 1.20, HasteRating = 1.0, CritRating = 0.84, Intellect = 0.42, Mp5 = 0.45, Spirit = 0.20, SpellPenetration = 0.35, Stamina = 0.14, Resilience = 0.14, Socket = 15, ProcDps = 1.6, ProcHps = 0.05 },
    },

    -- WARLOCK (classID = 9)
    {
        class = "WARLOCK", classID = 9, key = "affliction", specID = 1, role = "CASTER", label = "Affliction", source = "TBC Baseline",
        max = { SpellDamage = 1.0, ShadowSpellDamage = 0.88, FireSpellDamage = 0.12, HitRating = 1.25, HasteRating = 0.95, CritRating = 0.74, Intellect = 0.32, Spirit = 0.15, Stamina = 0.18, SpellPenetration = 0.30, Resilience = 0.12, Socket = 15, ProcDps = 1.6, ProcHps = 0.1 },
    },
    {
        class = "WARLOCK", classID = 9, key = "demonology", specID = 2, role = "CASTER", label = "Demonology", source = "TBC Baseline",
        max = { SpellDamage = 1.0, ShadowSpellDamage = 0.70, FireSpellDamage = 0.30, HitRating = 1.25, HasteRating = 1.02, CritRating = 0.82, Intellect = 0.35, Spirit = 0.15, Stamina = 0.20, SpellPenetration = 0.30, Resilience = 0.10, Socket = 15, ProcDps = 1.6, ProcHps = 0.1 },
    },
    {
        class = "WARLOCK", classID = 9, key = "destruction", specID = 3, role = "CASTER", label = "Destruction", source = "TBC Baseline",
        max = { SpellDamage = 1.0, ShadowSpellDamage = 0.60, FireSpellDamage = 0.40, HitRating = 1.30, HasteRating = 1.15, CritRating = 0.92, Intellect = 0.35, Spirit = 0.15, Stamina = 0.16, SpellPenetration = 0.30, Resilience = 0.08, Socket = 15, ProcDps = 1.6, ProcHps = 0.08 },
    },

    -- DRUID (classID = 11)
    {
        class = "DRUID", classID = 11, key = "feral", specID = 2, role = "MELEE", label = "Feral Cat", source = "TBC Baseline",
        max = { Agility = 1.0, Strength = 0.88, Ap = 0.42, FeralAp = 0.42, CritRating = 0.86, HitRating = 1.15, ExpertiseRating = 1.10, HasteRating = 0.82, ArmorPenetration = 0.16, Stamina = 0.14, Armor = 0.01, Resilience = 0.08, Socket = 16, ProcDps = 1.8, ProcHps = 0.1 },
    },
    {
        class = "DRUID", classID = 11, key = "bear", specID = nil, role = "TANK", label = "Bear Tank", source = "TBC Baseline",
        max = { Stamina = 1.0, Agility = 0.95, Armor = 0.18, DefenseRating = 0.90, DodgeRating = 0.95, ExpertiseRating = 0.95, HitRating = 0.78, Strength = 0.42, Ap = 0.20, FeralAp = 0.20, CritRating = 0.55, Resilience = 0.85, Health = 0.08, Socket = 18, ProcDps = 1.1, ProcHps = 0.9 },
    },
    {
        class = "DRUID", classID = 11, key = "balance", specID = 1, role = "CASTER", label = "Balance", source = "TBC Baseline",
        max = { SpellDamage = 1.0, ArcaneSpellDamage = 0.65, NatureSpellDamage = 0.35, HitRating = 1.25, HasteRating = 1.05, CritRating = 0.88, Intellect = 0.45, Mp5 = 0.55, Spirit = 0.25, SpellPenetration = 0.30, Stamina = 0.12, Resilience = 0.08, Socket = 15, ProcDps = 1.6, ProcHps = 0.1 },
    },
    {
        class = "DRUID", classID = 11, key = "restoration", specID = 3, role = "HEALER", label = "Restoration", source = "TBC Baseline",
        max = { Healing = 1.0, SpellDamage = 0.35, Spirit = 0.75, Mp5 = 1.25, Intellect = 0.45, HasteRating = 0.92, CritRating = 0.45, Stamina = 0.14, Resilience = 0.14, Socket = 16, ProcDps = 0.2, ProcHps = 1.6 },
    },
}
