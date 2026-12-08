-- Retail / Mainline Baseline Stat Weights (13 Classes)
-- Loaded only on Retail clients (Compat.IS_RETAIL == true).
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_RETAIL) then return end

OG.Data = OG.Data or {}
OG.Data.Weights = {
    -- WARRIOR (classID = 1)
    {
        class = "WARRIOR", classID = 1, key = "arms", specID = 71, role = "MELEE", label = "Arms", source = "Retail Baseline",
        max = { Strength = 1.0, CritRating = 0.78, HasteRating = 0.62, MasteryRating = 0.72, Versatility = 0.56, MeleeDps = 3.2, Stamina = 0.08, Armor = 0.01, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "WARRIOR", classID = 1, key = "fury", specID = 72, role = "MELEE", label = "Fury", source = "Retail Baseline",
        max = { Strength = 1.0, CritRating = 0.70, HasteRating = 0.80, MasteryRating = 0.74, Versatility = 0.56, MeleeDps = 2.8, Stamina = 0.08, Armor = 0.01, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "WARRIOR", classID = 1, key = "protection", specID = 73, role = "TANK", label = "Protection", source = "Retail Baseline",
        max = { Stamina = 0.85, Armor = 0.65, Strength = 1.0, HasteRating = 0.82, Versatility = 0.75, MasteryRating = 0.68, CritRating = 0.58, BlockValue = 0.25, MeleeDps = 1.1, Leech = 0.22, Avoidance = 0.18, Speed = 0.10, Socket = 65, ProcDps = 0.9, ProcHps = 0.8 },
    },

    -- PALADIN (classID = 2)
    {
        class = "PALADIN", classID = 2, key = "retribution", specID = 70, role = "MELEE", label = "Retribution", source = "Retail Baseline",
        max = { Strength = 1.0, MasteryRating = 0.78, CritRating = 0.74, HasteRating = 0.68, Versatility = 0.58, MeleeDps = 3.0, Stamina = 0.08, Armor = 0.01, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.08 },
    },
    {
        class = "PALADIN", classID = 2, key = "protection", specID = 66, role = "TANK", label = "Protection", source = "Retail Baseline",
        max = { Stamina = 0.85, Armor = 0.65, Strength = 1.0, HasteRating = 0.84, MasteryRating = 0.74, Versatility = 0.72, CritRating = 0.56, MeleeDps = 1.0, Leech = 0.22, Avoidance = 0.18, Speed = 0.10, Socket = 65, ProcDps = 0.9, ProcHps = 0.9 },
    },
    {
        class = "PALADIN", classID = 2, key = "holy", specID = 65, role = "HEALER", label = "Holy", source = "Retail Baseline",
        max = { Intellect = 1.0, CritRating = 0.78, HasteRating = 0.74, MasteryRating = 0.66, Versatility = 0.60, Stamina = 0.10, Leech = 0.20, Avoidance = 0.14, Speed = 0.10, Socket = 65, ProcDps = 0.2, ProcHps = 1.6 },
    },

    -- HUNTER (classID = 3)
    {
        class = "HUNTER", classID = 3, key = "beast_mastery", specID = 253, role = "RANGED", label = "Beast Mastery", source = "Retail Baseline",
        max = { Agility = 1.0, HasteRating = 0.80, CritRating = 0.74, MasteryRating = 0.70, Versatility = 0.56, RangedDps = 3.2, Stamina = 0.08, Armor = 0.008, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "HUNTER", classID = 3, key = "marksmanship", specID = 254, role = "RANGED", label = "Marksmanship", source = "Retail Baseline",
        max = { Agility = 1.0, CritRating = 0.80, MasteryRating = 0.76, HasteRating = 0.62, Versatility = 0.58, RangedDps = 3.4, Stamina = 0.08, Armor = 0.008, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "HUNTER", classID = 3, key = "survival", specID = 255, role = "MELEE", label = "Survival", source = "Retail Baseline",
        max = { Agility = 1.0, HasteRating = 0.76, CritRating = 0.74, MasteryRating = 0.70, Versatility = 0.58, MeleeDps = 3.1, Stamina = 0.08, Armor = 0.008, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },

    -- ROGUE (classID = 4)
    {
        class = "ROGUE", classID = 4, key = "assassination", specID = 259, role = "MELEE", label = "Assassination", source = "Retail Baseline",
        max = { Agility = 1.0, MasteryRating = 0.80, CritRating = 0.74, HasteRating = 0.66, Versatility = 0.56, MeleeDps = 2.6, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "ROGUE", classID = 4, key = "outlaw", specID = 260, role = "MELEE", label = "Outlaw", source = "Retail Baseline",
        max = { Agility = 1.0, HasteRating = 0.78, CritRating = 0.74, Versatility = 0.70, MasteryRating = 0.56, MeleeDps = 2.8, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "ROGUE", classID = 4, key = "subtlety", specID = 261, role = "MELEE", label = "Subtlety", source = "Retail Baseline",
        max = { Agility = 1.0, MasteryRating = 0.80, CritRating = 0.72, Versatility = 0.64, HasteRating = 0.58, MeleeDps = 2.7, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },

    -- PRIEST (classID = 5)
    {
        class = "PRIEST", classID = 5, key = "discipline", specID = 256, role = "HEALER", label = "Discipline", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.80, CritRating = 0.72, MasteryRating = 0.66, Versatility = 0.60, Stamina = 0.10, Leech = 0.20, Avoidance = 0.14, Speed = 0.10, Socket = 65, ProcDps = 0.5, ProcHps = 1.5 },
    },
    {
        class = "PRIEST", classID = 5, key = "holy", specID = 257, role = "HEALER", label = "Holy", source = "Retail Baseline",
        max = { Intellect = 1.0, MasteryRating = 0.76, CritRating = 0.74, HasteRating = 0.64, Versatility = 0.62, Stamina = 0.10, Leech = 0.20, Avoidance = 0.14, Speed = 0.10, Socket = 65, ProcDps = 0.2, ProcHps = 1.6 },
    },
    {
        class = "PRIEST", classID = 5, key = "shadow", specID = 258, role = "CASTER", label = "Shadow", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.82, MasteryRating = 0.76, CritRating = 0.68, Versatility = 0.56, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.08 },
    },

    -- DEATHKNIGHT (classID = 6)
    {
        class = "DEATHKNIGHT", classID = 6, key = "blood", specID = 250, role = "TANK", label = "Blood", source = "Retail Baseline",
        max = { Stamina = 0.85, Armor = 0.65, Strength = 1.0, HasteRating = 0.80, Versatility = 0.76, CritRating = 0.68, MasteryRating = 0.64, MeleeDps = 1.2, Leech = 0.22, Avoidance = 0.18, Speed = 0.10, Socket = 65, ProcDps = 0.9, ProcHps = 0.9 },
    },
    {
        class = "DEATHKNIGHT", classID = 6, key = "frost", specID = 251, role = "MELEE", label = "Frost", source = "Retail Baseline",
        max = { Strength = 1.0, MasteryRating = 0.78, CritRating = 0.74, HasteRating = 0.68, Versatility = 0.58, MeleeDps = 2.9, Stamina = 0.08, Armor = 0.01, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "DEATHKNIGHT", classID = 6, key = "unholy", specID = 252, role = "MELEE", label = "Unholy", source = "Retail Baseline",
        max = { Strength = 1.0, MasteryRating = 0.80, HasteRating = 0.74, CritRating = 0.68, Versatility = 0.56, MeleeDps = 2.8, Stamina = 0.08, Armor = 0.01, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },

    -- SHAMAN (classID = 7)
    {
        class = "SHAMAN", classID = 7, key = "elemental", specID = 262, role = "CASTER", label = "Elemental", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.78, MasteryRating = 0.74, CritRating = 0.72, Versatility = 0.56, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "SHAMAN", classID = 7, key = "enhancement", specID = 263, role = "MELEE", label = "Enhancement", source = "Retail Baseline",
        max = { Agility = 1.0, HasteRating = 0.80, MasteryRating = 0.78, CritRating = 0.66, Versatility = 0.56, MeleeDps = 2.7, Stamina = 0.08, Armor = 0.008, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "SHAMAN", classID = 7, key = "restoration", specID = 264, role = "HEALER", label = "Restoration", source = "Retail Baseline",
        max = { Intellect = 1.0, CritRating = 0.78, Versatility = 0.72, HasteRating = 0.66, MasteryRating = 0.62, Stamina = 0.10, Leech = 0.20, Avoidance = 0.14, Speed = 0.10, Socket = 65, ProcDps = 0.2, ProcHps = 1.6 },
    },

    -- MAGE (classID = 8)
    {
        class = "MAGE", classID = 8, key = "arcane", specID = 62, role = "CASTER", label = "Arcane", source = "Retail Baseline",
        max = { Intellect = 1.0, MasteryRating = 0.78, HasteRating = 0.74, CritRating = 0.70, Versatility = 0.58, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "MAGE", classID = 8, key = "fire", specID = 63, role = "CASTER", label = "Fire", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.82, MasteryRating = 0.72, Versatility = 0.62, CritRating = 0.58, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "MAGE", classID = 8, key = "frost", specID = 64, role = "CASTER", label = "Frost", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.78, CritRating = 0.76, MasteryRating = 0.68, Versatility = 0.58, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },

    -- WARLOCK (classID = 9)
    {
        class = "WARLOCK", classID = 9, key = "affliction", specID = 265, role = "CASTER", label = "Affliction", source = "Retail Baseline",
        max = { Intellect = 1.0, MasteryRating = 0.80, HasteRating = 0.76, CritRating = 0.68, Versatility = 0.54, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "WARLOCK", classID = 9, key = "demonology", specID = 266, role = "CASTER", label = "Demonology", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.82, CritRating = 0.74, MasteryRating = 0.70, Versatility = 0.54, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "WARLOCK", classID = 9, key = "destruction", specID = 267, role = "CASTER", label = "Destruction", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.78, MasteryRating = 0.76, CritRating = 0.72, Versatility = 0.56, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },

    -- MONK (classID = 10)
    {
        class = "MONK", classID = 10, key = "brewmaster", specID = 268, role = "TANK", label = "Brewmaster", source = "Retail Baseline",
        max = { Stamina = 0.85, Armor = 0.65, Agility = 1.0, Versatility = 0.78, CritRating = 0.74, MasteryRating = 0.70, HasteRating = 0.55, MeleeDps = 1.1, Leech = 0.22, Avoidance = 0.18, Speed = 0.10, Socket = 65, ProcDps = 0.9, ProcHps = 0.8 },
    },
    {
        class = "MONK", classID = 10, key = "mistweaver", specID = 270, role = "HEALER", label = "Mistweaver", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.78, CritRating = 0.74, MasteryRating = 0.68, Versatility = 0.62, Stamina = 0.10, Leech = 0.20, Avoidance = 0.14, Speed = 0.10, Socket = 65, ProcDps = 0.3, ProcHps = 1.6 },
    },
    {
        class = "MONK", classID = 10, key = "windwalker", specID = 269, role = "MELEE", label = "Windwalker", source = "Retail Baseline",
        max = { Agility = 1.0, Versatility = 0.76, MasteryRating = 0.74, CritRating = 0.72, HasteRating = 0.64, MeleeDps = 2.6, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },

    -- DRUID (classID = 11)
    {
        class = "DRUID", classID = 11, key = "balance", specID = 102, role = "CASTER", label = "Balance", source = "Retail Baseline",
        max = { Intellect = 1.0, MasteryRating = 0.78, HasteRating = 0.76, CritRating = 0.68, Versatility = 0.56, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "DRUID", classID = 11, key = "feral", specID = 103, role = "MELEE", label = "Feral", source = "Retail Baseline",
        max = { Agility = 1.0, MasteryRating = 0.78, CritRating = 0.76, HasteRating = 0.66, Versatility = 0.58, MeleeDps = 2.6, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "DRUID", classID = 11, key = "guardian", specID = 104, role = "TANK", label = "Guardian", source = "Retail Baseline",
        max = { Stamina = 0.85, Armor = 0.65, Agility = 1.0, HasteRating = 0.78, Versatility = 0.76, MasteryRating = 0.72, CritRating = 0.60, MeleeDps = 1.1, Leech = 0.22, Avoidance = 0.18, Speed = 0.10, Socket = 65, ProcDps = 0.9, ProcHps = 0.8 },
    },
    {
        class = "DRUID", classID = 11, key = "restoration", specID = 105, role = "HEALER", label = "Restoration", source = "Retail Baseline",
        max = { Intellect = 1.0, HasteRating = 0.80, MasteryRating = 0.74, CritRating = 0.68, Versatility = 0.62, Stamina = 0.10, Leech = 0.20, Avoidance = 0.14, Speed = 0.10, Socket = 65, ProcDps = 0.2, ProcHps = 1.6 },
    },

    -- DEMONHUNTER (classID = 12)
    {
        class = "DEMONHUNTER", classID = 12, key = "havoc", specID = 577, role = "MELEE", label = "Havoc", source = "Retail Baseline",
        max = { Agility = 1.0, CritRating = 0.78, MasteryRating = 0.74, HasteRating = 0.68, Versatility = 0.58, MeleeDps = 2.7, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "DEMONHUNTER", classID = 12, key = "vengeance", specID = 581, role = "TANK", label = "Vengeance", source = "Retail Baseline",
        max = { Stamina = 0.85, Armor = 0.65, Agility = 1.0, HasteRating = 0.80, Versatility = 0.74, CritRating = 0.68, MasteryRating = 0.64, MeleeDps = 1.1, Leech = 0.22, Avoidance = 0.18, Speed = 0.10, Socket = 65, ProcDps = 0.9, ProcHps = 0.8 },
    },
    {
        class = "DEMONHUNTER", classID = 12, key = "devourer", specID = 1480, role = "CASTER", label = "Devourer", source = "Retail Baseline",
        max = { Intellect = 1.0, Agility = 1.0, HasteRating = 0.78, CritRating = 0.74, MasteryRating = 0.72, Versatility = 0.58, MeleeDps = 2.4, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },

    -- EVOKER (classID = 13)
    {
        class = "EVOKER", classID = 13, key = "devastation", specID = 1467, role = "CASTER", label = "Devastation", source = "Retail Baseline",
        max = { Intellect = 1.0, CritRating = 0.78, MasteryRating = 0.76, HasteRating = 0.68, Versatility = 0.58, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
    {
        class = "EVOKER", classID = 13, key = "preservation", specID = 1468, role = "HEALER", label = "Preservation", source = "Retail Baseline",
        max = { Intellect = 1.0, MasteryRating = 0.78, CritRating = 0.74, HasteRating = 0.66, Versatility = 0.62, Stamina = 0.10, Leech = 0.20, Avoidance = 0.14, Speed = 0.10, Socket = 65, ProcDps = 0.2, ProcHps = 1.6 },
    },
    {
        class = "EVOKER", classID = 13, key = "augmentation", specID = 1473, role = "CASTER", label = "Augmentation", source = "Retail Baseline",
        max = { Intellect = 1.0, MasteryRating = 0.80, HasteRating = 0.76, CritRating = 0.68, Versatility = 0.58, Stamina = 0.08, Leech = 0.12, Avoidance = 0.10, Speed = 0.08, Socket = 65, ProcDps = 1.5, ProcHps = 0.05 },
    },
}
