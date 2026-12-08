-- Mists of Pandaria Classic (5.5.x) Stat Weights (11 Classes, 34 Specs)
-- Loaded only on MoP Classic clients (Compat.IS_MOP == true).
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_MOP) then return end

OG.Data = OG.Data or {}
OG.Data.Weights = {
    -- WARRIOR (classID = 1)
    {
        class = "WARRIOR", classID = 1, key = "arms", specID = 71, role = "MELEE", label = "Arms", source = "MoP Classic Baseline",
        max = { Strength = 1.0, CritRating = 0.66, HitRating = 0.85, ExpertiseRating = 0.82, MasteryRating = 0.56, HasteRating = 0.44, MeleeDps = 3.2, Stamina = 0.10, Armor = 0.01, Resilience = 0.08, PvpPower = 0.15, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "WARRIOR", classID = 1, key = "fury", specID = 72, role = "MELEE", label = "Fury", source = "MoP Classic Baseline",
        max = { Strength = 1.0, CritRating = 0.82, HitRating = 0.88, ExpertiseRating = 0.84, MasteryRating = 0.62, HasteRating = 0.46, MeleeDps = 2.8, Stamina = 0.10, Armor = 0.01, Resilience = 0.08, PvpPower = 0.15, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "WARRIOR", classID = 1, key = "protection", specID = 73, role = "TANK", label = "Protection", source = "MoP Classic Baseline",
        max = { Stamina = 0.90, Armor = 0.18, HitRating = 0.90, ExpertiseRating = 0.95, MasteryRating = 0.72, ParryRating = 0.68, DodgeRating = 0.62, Strength = 0.75, CritRating = 0.52, HasteRating = 0.48, MeleeDps = 1.1, Socket = 160, ProcDps = 1.0, ProcHps = 0.9 },
    },

    -- PALADIN (classID = 2)
    {
        class = "PALADIN", classID = 2, key = "holy", specID = 65, role = "HEALER", label = "Holy", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, Spirit = 0.88, MasteryRating = 0.72, HasteRating = 0.68, CritRating = 0.58, SpellDamage = 0.75, Healing = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 0.2, ProcHps = 1.6 },
    },
    {
        class = "PALADIN", classID = 2, key = "protection", specID = 66, role = "TANK", label = "Protection", source = "MoP Classic Baseline",
        max = { Stamina = 0.88, Armor = 0.18, HasteRating = 0.92, HitRating = 0.90, ExpertiseRating = 0.95, MasteryRating = 0.74, Strength = 0.72, ParryRating = 0.55, DodgeRating = 0.50, CritRating = 0.42, MeleeDps = 1.0, Socket = 160, ProcDps = 1.0, ProcHps = 0.9 },
    },
    {
        class = "PALADIN", classID = 2, key = "retribution", specID = 70, role = "MELEE", label = "Retribution", source = "MoP Classic Baseline",
        max = { Strength = 1.0, HitRating = 0.85, ExpertiseRating = 0.85, HasteRating = 0.68, MasteryRating = 0.62, CritRating = 0.54, MeleeDps = 3.0, Stamina = 0.10, Armor = 0.01, Resilience = 0.08, PvpPower = 0.15, Socket = 160, ProcDps = 1.8, ProcHps = 0.08 },
    },

    -- HUNTER (classID = 3)
    {
        class = "HUNTER", classID = 3, key = "beast_mastery", specID = 253, role = "RANGED", label = "Beast Mastery", source = "MoP Classic Baseline",
        max = { Agility = 1.0, HitRating = 0.85, ExpertiseRating = 0.82, CritRating = 0.68, MasteryRating = 0.64, HasteRating = 0.58, RangedDps = 3.2, Stamina = 0.10, Armor = 0.01, Resilience = 0.08, PvpPower = 0.15, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "HUNTER", classID = 3, key = "marksmanship", specID = 254, role = "RANGED", label = "Marksmanship", source = "MoP Classic Baseline",
        max = { Agility = 1.0, HitRating = 0.85, ExpertiseRating = 0.82, CritRating = 0.72, HasteRating = 0.62, MasteryRating = 0.54, RangedDps = 3.4, Stamina = 0.10, Armor = 0.01, Resilience = 0.08, PvpPower = 0.15, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "HUNTER", classID = 3, key = "survival", specID = 255, role = "RANGED", label = "Survival", source = "MoP Classic Baseline",
        max = { Agility = 1.0, HitRating = 0.85, ExpertiseRating = 0.82, CritRating = 0.70, HasteRating = 0.62, MasteryRating = 0.56, RangedDps = 3.1, Stamina = 0.10, Armor = 0.01, Resilience = 0.08, PvpPower = 0.15, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },

    -- ROGUE (classID = 4)
    {
        class = "ROGUE", classID = 4, key = "assassination", specID = 259, role = "MELEE", label = "Assassination", source = "MoP Classic Baseline",
        max = { Agility = 1.0, HitRating = 0.85, ExpertiseRating = 0.80, MasteryRating = 0.68, HasteRating = 0.60, CritRating = 0.54, MeleeDps = 2.6, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "ROGUE", classID = 4, key = "combat", specID = 260, role = "MELEE", label = "Combat", source = "MoP Classic Baseline",
        max = { Agility = 1.0, HitRating = 0.88, ExpertiseRating = 0.84, HasteRating = 0.72, MasteryRating = 0.58, CritRating = 0.54, MeleeDps = 2.8, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "ROGUE", classID = 4, key = "subtlety", specID = 261, role = "MELEE", label = "Subtlety", source = "MoP Classic Baseline",
        max = { Agility = 1.0, HitRating = 0.85, ExpertiseRating = 0.82, HasteRating = 0.64, CritRating = 0.60, MasteryRating = 0.58, MeleeDps = 2.7, Stamina = 0.10, Resilience = 0.10, PvpPower = 0.16, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },

    -- PRIEST (classID = 5)
    {
        class = "PRIEST", classID = 5, key = "discipline", specID = 256, role = "HEALER", label = "Discipline", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, Spirit = 0.82, CritRating = 0.74, MasteryRating = 0.68, HasteRating = 0.56, SpellDamage = 0.75, Healing = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 0.4, ProcHps = 1.6 },
    },
    {
        class = "PRIEST", classID = 5, key = "holy", specID = 257, role = "HEALER", label = "Holy", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, Spirit = 0.88, MasteryRating = 0.70, HasteRating = 0.66, CritRating = 0.56, SpellDamage = 0.75, Healing = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 0.2, ProcHps = 1.6 },
    },
    {
        class = "PRIEST", classID = 5, key = "shadow", specID = 258, role = "CASTER", label = "Shadow", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, Spirit = 0.84, HasteRating = 0.78, CritRating = 0.66, MasteryRating = 0.58, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.08 },
    },

    -- DEATHKNIGHT (classID = 6)
    {
        class = "DEATHKNIGHT", classID = 6, key = "blood", specID = 250, role = "TANK", label = "Blood", source = "MoP Classic Baseline",
        max = { Stamina = 0.92, Armor = 0.18, MasteryRating = 0.78, HitRating = 0.85, ExpertiseRating = 0.85, ParryRating = 0.65, DodgeRating = 0.58, Strength = 0.74, HasteRating = 0.52, CritRating = 0.44, MeleeDps = 1.1, Socket = 160, ProcDps = 1.0, ProcHps = 1.0 },
    },
    {
        class = "DEATHKNIGHT", classID = 6, key = "frost", specID = 251, role = "MELEE", label = "Frost", source = "MoP Classic Baseline",
        max = { Strength = 1.0, HitRating = 0.85, ExpertiseRating = 0.82, MasteryRating = 0.68, HasteRating = 0.64, CritRating = 0.54, MeleeDps = 2.9, Stamina = 0.10, Armor = 0.01, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "DEATHKNIGHT", classID = 6, key = "unholy", specID = 252, role = "MELEE", label = "Unholy", source = "MoP Classic Baseline",
        max = { Strength = 1.0, HitRating = 0.85, ExpertiseRating = 0.80, CritRating = 0.68, MasteryRating = 0.66, HasteRating = 0.60, MeleeDps = 2.8, Stamina = 0.10, Armor = 0.01, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },

    -- SHAMAN (classID = 7)
    {
        class = "SHAMAN", classID = 7, key = "elemental", specID = 262, role = "CASTER", label = "Elemental", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, Spirit = 0.84, MasteryRating = 0.72, HasteRating = 0.70, CritRating = 0.56, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "SHAMAN", classID = 7, key = "enhancement", specID = 263, role = "MELEE", label = "Enhancement", source = "MoP Classic Baseline",
        max = { Agility = 1.0, HitRating = 0.85, ExpertiseRating = 0.85, MasteryRating = 0.70, HasteRating = 0.62, CritRating = 0.56, MeleeDps = 2.7, Stamina = 0.10, Armor = 0.01, Socket = 160, ProcDps = 1.8, ProcHps = 0.08 },
    },
    {
        class = "SHAMAN", classID = 7, key = "restoration", specID = 264, role = "HEALER", label = "Restoration", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, Spirit = 0.86, CritRating = 0.70, HasteRating = 0.66, MasteryRating = 0.64, SpellDamage = 0.75, Healing = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 0.2, ProcHps = 1.6 },
    },

    -- MAGE (classID = 8)
    {
        class = "MAGE", classID = 8, key = "arcane", specID = 62, role = "CASTER", label = "Arcane", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, MasteryRating = 0.72, HasteRating = 0.66, CritRating = 0.58, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "MAGE", classID = 8, key = "fire", specID = 63, role = "CASTER", label = "Fire", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, CritRating = 0.80, HasteRating = 0.64, MasteryRating = 0.58, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "MAGE", classID = 8, key = "frost", specID = 64, role = "CASTER", label = "Frost", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, HasteRating = 0.72, CritRating = 0.66, MasteryRating = 0.62, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },

    -- WARLOCK (classID = 9)
    {
        class = "WARLOCK", classID = 9, key = "affliction", specID = 265, role = "CASTER", label = "Affliction", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, MasteryRating = 0.74, HasteRating = 0.70, CritRating = 0.56, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "WARLOCK", classID = 9, key = "demonology", specID = 266, role = "CASTER", label = "Demonology", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, MasteryRating = 0.72, HasteRating = 0.68, CritRating = 0.60, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "WARLOCK", classID = 9, key = "destruction", specID = 267, role = "CASTER", label = "Destruction", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, MasteryRating = 0.76, CritRating = 0.68, HasteRating = 0.60, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },

    -- MONK (classID = 10)
    {
        class = "MONK", classID = 10, key = "brewmaster", specID = 268, role = "TANK", label = "Brewmaster", source = "MoP Classic Baseline",
        max = { Stamina = 0.85, Armor = 0.18, Agility = 1.0, HitRating = 0.88, ExpertiseRating = 0.92, CritRating = 0.74, HasteRating = 0.66, MasteryRating = 0.58, MeleeDps = 1.1, Socket = 160, ProcDps = 1.0, ProcHps = 0.9 },
    },
    {
        class = "MONK", classID = 10, key = "mistweaver", specID = 270, role = "HEALER", label = "Mistweaver", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, Spirit = 0.82, HasteRating = 0.74, CritRating = 0.70, MasteryRating = 0.46, SpellDamage = 0.75, Healing = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 0.3, ProcHps = 1.6 },
    },
    {
        class = "MONK", classID = 10, key = "windwalker", specID = 269, role = "MELEE", label = "Windwalker", source = "MoP Classic Baseline",
        max = { Agility = 1.0, HitRating = 0.85, ExpertiseRating = 0.82, HasteRating = 0.70, CritRating = 0.68, MasteryRating = 0.52, MeleeDps = 2.6, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },

    -- DRUID (classID = 11)
    {
        class = "DRUID", classID = 11, key = "balance", specID = 102, role = "CASTER", label = "Balance", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, HitRating = 0.84, Spirit = 0.84, CritRating = 0.76, HasteRating = 0.68, MasteryRating = 0.56, SpellDamage = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "DRUID", classID = 11, key = "feral", specID = 103, role = "MELEE", label = "Feral", source = "MoP Classic Baseline",
        max = { Agility = 1.0, MasteryRating = 0.72, CritRating = 0.66, HasteRating = 0.58, HitRating = 0.74, ExpertiseRating = 0.72, MeleeDps = 2.6, Stamina = 0.10, Socket = 160, ProcDps = 1.8, ProcHps = 0.05 },
    },
    {
        class = "DRUID", classID = 11, key = "guardian", specID = 104, role = "TANK", label = "Guardian", source = "MoP Classic Baseline",
        max = { Stamina = 0.88, Armor = 0.20, Agility = 1.0, CritRating = 0.78, HitRating = 0.88, ExpertiseRating = 0.90, HasteRating = 0.58, MasteryRating = 0.56, DodgeRating = 0.52, MeleeDps = 1.1, Socket = 160, ProcDps = 1.0, ProcHps = 0.9 },
    },
    {
        class = "DRUID", classID = 11, key = "restoration", specID = 105, role = "HEALER", label = "Restoration", source = "MoP Classic Baseline",
        max = { Intellect = 1.0, Spirit = 0.86, HasteRating = 0.76, MasteryRating = 0.66, CritRating = 0.56, SpellDamage = 0.75, Healing = 0.75, Stamina = 0.10, Socket = 160, ProcDps = 0.2, ProcHps = 1.6 },
    },
}
