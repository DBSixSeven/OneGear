-- Classic Era (Vanilla 1.15.x) Stat Weights (9 Classes, 28 Specs)
-- Loaded only on Classic Era clients (Compat.IS_CLASSIC_ERA == true).
-- Rating weights (CritRating, HitRating, DodgeRating, ParryRating, BlockRating) are per 1% as in Vanilla.
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_CLASSIC_ERA) then return end

OG.Data = OG.Data or {}
OG.Data.Weights = {
    -- WARRIOR (classID = 1)
    {
        class = "WARRIOR", classID = 1, key = "arms", specID = 1, role = "MELEE", label = "Arms", source = "Classic Era Baseline",
        leveling = { Strength = 1.0, Agility = 0.78, Ap = 0.45, CritRating = 15.0, HitRating = 20.0, MeleeDps = 7.4, Stamina = 0.75, Armor = 0.04, Health = 0.06, Hp5 = 0.12, AllResist = 0.15, ProcDps = 2.8, ProcHps = 0.12 },
        max      = { Strength = 1.0, Agility = 0.78, Ap = 0.45, CritRating = 15.5, HitRating = 22.0, MeleeDps = 7.6, Stamina = 0.25, Armor = 0.02, Health = 0.02, Hp5 = 0.04, AllResist = 0.15, ProcDps = 3.0, ProcHps = 0.12 },
    },
    {
        class = "WARRIOR", classID = 1, key = "fury", specID = 2, role = "MELEE", label = "Fury", source = "Classic Era Baseline",
        leveling = { Strength = 1.0, Agility = 0.76, Ap = 0.45, CritRating = 15.0, HitRating = 18.0, MeleeDps = 5.6, Stamina = 0.75, Armor = 0.04, Health = 0.06, Hp5 = 0.12, AllResist = 0.15, ProcDps = 2.8, ProcHps = 0.12 },
        max      = { Strength = 1.0, Agility = 0.76, Ap = 0.45, CritRating = 15.5, HitRating = 18.0, MeleeDps = 5.8, Stamina = 0.25, Armor = 0.02, Health = 0.02, Hp5 = 0.04, AllResist = 0.15, ProcDps = 3.0, ProcHps = 0.12 },
    },
    {
        class = "WARRIOR", classID = 1, key = "protection", specID = 3, role = "TANK", label = "Protection", source = "Classic Era Baseline",
        leveling = { Stamina = 3.0, Armor = 0.25, Strength = 0.55, Agility = 0.65, Ap = 0.24, DefenseRating = 0.85, DodgeRating = 9.5, ParryRating = 10.0, BlockRating = 4.5, BlockValue = 0.65, HitRating = 9.0, CritRating = 5.0, MeleeDps = 1.4, Health = 0.16, Hp5 = 0.20, AllResist = 0.20, ProcDps = 1.8, ProcHps = 1.2 },
        max      = { Stamina = 1.2, Armor = 0.14, Strength = 0.55, Agility = 0.65, Ap = 0.24, DefenseRating = 0.85, DodgeRating = 9.5, ParryRating = 10.0, BlockRating = 4.5, BlockValue = 0.65, HitRating = 10.0, CritRating = 5.2, MeleeDps = 1.4, Health = 0.06, Hp5 = 0.06, AllResist = 0.20, ProcDps = 1.8, ProcHps = 1.2 },
    },

    -- PALADIN (classID = 2)
    {
        class = "PALADIN", classID = 2, key = "holy", specID = 1, role = "HEALER", label = "Holy", source = "Classic Era Baseline",
        leveling = { Healing = 1.0, SpellDamage = 0.45, Intellect = 1.4, CritRating = 12.0, Mp5 = 2.4, Spirit = 0.35, Stamina = 0.65, Mana = 0.06, Armor = 0.008, AllResist = 0.10, ProcDps = 0.2, ProcHps = 2.5 },
        max      = { Healing = 1.0, SpellDamage = 0.45, Intellect = 1.0, CritRating = 13.0, Mp5 = 2.0, Spirit = 0.20, Stamina = 0.25, Mana = 0.03, Armor = 0.004, AllResist = 0.10, ProcDps = 0.2, ProcHps = 2.5 },
    },
    {
        class = "PALADIN", classID = 2, key = "protection", specID = 2, role = "TANK", label = "Protection", source = "Classic Era Baseline",
        leveling = { Stamina = 3.0, Armor = 0.35, SpellDamage = 0.80, HolySpellDamage = 0.80, Strength = 0.35, Agility = 0.45, Intellect = 0.45, DefenseRating = 0.85, DodgeRating = 7.8, ParryRating = 8.5, BlockRating = 4.0, BlockValue = 0.45, HitRating = 5.0, CritRating = 4.0, MeleeDps = 0.8, Mp5 = 0.5, AllResist = 0.25, ProcDps = 1.6, ProcHps = 1.2 },
        max      = { Stamina = 1.1, Armor = 0.18, SpellDamage = 0.85, HolySpellDamage = 0.85, Strength = 0.35, Agility = 0.45, Intellect = 0.25, DefenseRating = 0.85, DodgeRating = 7.8, ParryRating = 8.5, BlockRating = 4.0, BlockValue = 0.45, HitRating = 5.0, CritRating = 4.0, MeleeDps = 0.8, Mp5 = 0.3, AllResist = 0.25, ProcDps = 1.6, ProcHps = 1.2 },
    },
    {
        class = "PALADIN", classID = 2, key = "retribution", specID = 3, role = "MELEE", label = "Retribution", source = "Classic Era Baseline",
        leveling = { Strength = 1.0, Agility = 0.72, Ap = 0.42, CritRating = 15.0, HitRating = 18.0, SpellDamage = 0.65, HolySpellDamage = 0.55, MeleeDps = 5.8, Intellect = 0.50, Mp5 = 0.35, Stamina = 0.75, Armor = 0.03, AllResist = 0.10, ProcDps = 2.8, ProcHps = 0.15 },
        max      = { Strength = 1.0, Agility = 0.72, Ap = 0.42, CritRating = 15.5, HitRating = 20.0, SpellDamage = 0.65, HolySpellDamage = 0.55, MeleeDps = 6.0, Intellect = 0.25, Mp5 = 0.18, Stamina = 0.25, Armor = 0.015, AllResist = 0.10, ProcDps = 3.0, ProcHps = 0.15 },
    },

    -- HUNTER (classID = 3)
    {
        class = "HUNTER", classID = 3, key = "beast_mastery", specID = 1, role = "RANGED", label = "Beast Mastery", source = "Classic Era Baseline",
        leveling = { Agility = 1.0, Rap = 0.40, Ap = 0.35, CritRating = 14.0, HitRating = 16.0, RangedDps = 3.2, MeleeDps = 0.30, Intellect = 0.55, Mp5 = 0.45, Stamina = 0.35, Armor = 0.01, AllResist = 0.10, ProcDps = 2.5, ProcHps = 0.1 },
        max      = { Agility = 1.0, Rap = 0.40, Ap = 0.35, CritRating = 14.5, HitRating = 18.0, RangedDps = 3.5, MeleeDps = 0.30, Intellect = 0.25, Mp5 = 0.20, Stamina = 0.12, Armor = 0.005, AllResist = 0.10, ProcDps = 2.6, ProcHps = 0.1 },
    },
    {
        class = "HUNTER", classID = 3, key = "marksmanship", specID = 2, role = "RANGED", label = "Marksmanship", source = "Classic Era Baseline",
        leveling = { Agility = 1.0, Rap = 0.42, Ap = 0.38, CritRating = 14.5, HitRating = 17.0, RangedDps = 3.4, MeleeDps = 0.30, Intellect = 0.55, Mp5 = 0.45, Stamina = 0.35, Armor = 0.01, AllResist = 0.10, ProcDps = 2.5, ProcHps = 0.1 },
        max      = { Agility = 1.0, Rap = 0.42, Ap = 0.38, CritRating = 15.0, HitRating = 18.5, RangedDps = 3.6, MeleeDps = 0.30, Intellect = 0.25, Mp5 = 0.20, Stamina = 0.12, Armor = 0.005, AllResist = 0.10, ProcDps = 2.6, ProcHps = 0.1 },
    },
    {
        class = "HUNTER", classID = 3, key = "survival", specID = 3, role = "RANGED", label = "Survival", source = "Classic Era Baseline",
        leveling = { Agility = 1.0, Rap = 0.38, Ap = 0.34, CritRating = 13.5, HitRating = 16.0, RangedDps = 3.2, MeleeDps = 0.50, Intellect = 0.50, Mp5 = 0.40, Stamina = 0.35, Armor = 0.01, AllResist = 0.10, ProcDps = 2.5, ProcHps = 0.1 },
        max      = { Agility = 1.0, Rap = 0.38, Ap = 0.34, CritRating = 14.0, HitRating = 17.5, RangedDps = 3.4, MeleeDps = 0.50, Intellect = 0.25, Mp5 = 0.20, Stamina = 0.12, Armor = 0.005, AllResist = 0.10, ProcDps = 2.6, ProcHps = 0.1 },
    },

    -- ROGUE (classID = 4)
    {
        class = "ROGUE", classID = 4, key = "combat", specID = 2, role = "MELEE", label = "Combat", source = "Classic Era Baseline",
        leveling = { Agility = 1.0, Strength = 0.55, Ap = 0.50, CritRating = 12.5, HitRating = 14.0, MeleeDps = 5.4, Stamina = 0.30, Armor = 0.01, DodgeRating = 1.0, AllResist = 0.10, ProcDps = 2.8, ProcHps = 0.1 },
        max      = { Agility = 1.0, Strength = 0.55, Ap = 0.50, CritRating = 13.0, HitRating = 15.0, MeleeDps = 5.6, Stamina = 0.08, Armor = 0.005, DodgeRating = 1.0, AllResist = 0.10, ProcDps = 3.0, ProcHps = 0.1 },
    },
    {
        class = "ROGUE", classID = 4, key = "assassination", specID = 1, role = "MELEE", label = "Assassination", source = "Classic Era Baseline",
        leveling = { Agility = 1.0, Strength = 0.52, Ap = 0.48, CritRating = 13.5, HitRating = 14.5, MeleeDps = 4.6, Stamina = 0.30, Armor = 0.01, AllResist = 0.10, ProcDps = 2.8, ProcHps = 0.1 },
        max      = { Agility = 1.0, Strength = 0.52, Ap = 0.48, CritRating = 14.0, HitRating = 15.5, MeleeDps = 4.8, Stamina = 0.08, Armor = 0.005, AllResist = 0.10, ProcDps = 3.0, ProcHps = 0.1 },
    },
    {
        class = "ROGUE", classID = 4, key = "subtlety", specID = 3, role = "MELEE", label = "Subtlety", source = "Classic Era Baseline",
        leveling = { Agility = 1.0, Strength = 0.52, Ap = 0.48, CritRating = 12.0, HitRating = 13.0, MeleeDps = 5.0, Stamina = 0.35, Armor = 0.01, AllResist = 0.10, ProcDps = 2.8, ProcHps = 0.1 },
        max      = { Agility = 1.0, Strength = 0.52, Ap = 0.48, CritRating = 12.5, HitRating = 14.0, MeleeDps = 5.2, Stamina = 0.10, Armor = 0.005, AllResist = 0.10, ProcDps = 3.0, ProcHps = 0.1 },
    },

    -- PRIEST (classID = 5)
    {
        class = "PRIEST", classID = 5, key = "discipline", specID = 1, role = "HEALER", label = "Discipline", source = "Classic Era Baseline",
        leveling = { Healing = 1.0, SpellDamage = 0.30, Intellect = 0.55, Spirit = 0.55, Mp5 = 1.6, CritRating = 7.5, RangedDps = 5.5, Stamina = 0.30, Mana = 0.04, Armor = 0.008, AllResist = 0.12, ProcDps = 0.2, ProcHps = 2.5 },
        max      = { Healing = 1.0, SpellDamage = 0.30, Intellect = 0.35, Spirit = 0.45, Mp5 = 1.4, CritRating = 8.0, RangedDps = 4.0, Stamina = 0.10, Mana = 0.02, Armor = 0.004, AllResist = 0.12, ProcDps = 0.2, ProcHps = 2.5 },
    },
    {
        class = "PRIEST", classID = 5, key = "holy", specID = 2, role = "HEALER", label = "Holy", source = "Classic Era Baseline",
        leveling = { Healing = 1.0, SpellDamage = 0.30, Intellect = 0.65, Spirit = 0.65, Mp5 = 1.8, CritRating = 7.0, RangedDps = 5.5, Stamina = 0.30, Mana = 0.04, Armor = 0.008, AllResist = 0.12, ProcDps = 0.2, ProcHps = 2.5 },
        max      = { Healing = 1.0, SpellDamage = 0.30, Intellect = 0.40, Spirit = 0.55, Mp5 = 1.6, CritRating = 7.5, RangedDps = 4.0, Stamina = 0.10, Mana = 0.02, Armor = 0.004, AllResist = 0.12, ProcDps = 0.2, ProcHps = 2.5 },
    },
    {
        class = "PRIEST", classID = 5, key = "shadow", specID = 3, role = "CASTER", label = "Shadow", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, ShadowSpellDamage = 1.0, CritRating = 10.5, HitRating = 12.5, Intellect = 0.55, Spirit = 0.45, Mp5 = 0.45, SpellPenetration = 0.70, RangedDps = 6.5, Stamina = 0.30, Mana = 0.04, Armor = 0.008, AllResist = 0.12, ProcDps = 2.2, ProcHps = 0.2 },
        max      = { SpellDamage = 1.0, ShadowSpellDamage = 1.0, CritRating = 11.5, HitRating = 13.5, Intellect = 0.30, Spirit = 0.25, Mp5 = 0.25, SpellPenetration = 0.75, RangedDps = 5.0, Stamina = 0.10, Mana = 0.02, Armor = 0.004, AllResist = 0.12, ProcDps = 2.2, ProcHps = 0.2 },
    },

    -- SHAMAN (classID = 7)
    {
        class = "SHAMAN", classID = 7, key = "elemental", specID = 1, role = "CASTER", label = "Elemental", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, NatureSpellDamage = 0.72, FireSpellDamage = 0.28, CritRating = 12.0, HitRating = 12.5, Intellect = 0.55, Mp5 = 0.55, Spirit = 0.20, SpellPenetration = 0.65, Stamina = 0.30, Armor = 0.008, AllResist = 0.10, ProcDps = 2.2, ProcHps = 0.2 },
        max      = { SpellDamage = 1.0, NatureSpellDamage = 0.72, FireSpellDamage = 0.28, CritRating = 12.5, HitRating = 13.5, Intellect = 0.32, Mp5 = 0.30, Spirit = 0.10, SpellPenetration = 0.70, Stamina = 0.10, Armor = 0.004, AllResist = 0.10, ProcDps = 2.2, ProcHps = 0.2 },
    },
    {
        class = "SHAMAN", classID = 7, key = "enhancement", specID = 2, role = "MELEE", label = "Enhancement", source = "Classic Era Baseline",
        leveling = { Strength = 1.0, Agility = 0.70, Ap = 0.45, CritRating = 15.0, HitRating = 18.0, MeleeDps = 6.2, SpellDamage = 0.45, Intellect = 0.60, Mp5 = 0.40, Stamina = 0.45, Armor = 0.01, AllResist = 0.10, ProcDps = 2.8, ProcHps = 0.2 },
        max      = { Strength = 1.0, Agility = 0.70, Ap = 0.45, CritRating = 15.5, HitRating = 20.0, MeleeDps = 6.5, SpellDamage = 0.45, Intellect = 0.30, Mp5 = 0.20, Stamina = 0.15, Armor = 0.005, AllResist = 0.10, ProcDps = 3.0, ProcHps = 0.2 },
    },
    {
        class = "SHAMAN", classID = 7, key = "restoration", specID = 3, role = "HEALER", label = "Restoration", source = "Classic Era Baseline",
        leveling = { Healing = 1.0, SpellDamage = 0.30, Intellect = 0.90, Mp5 = 3.2, CritRating = 7.5, Spirit = 0.35, Stamina = 0.30, Mana = 0.04, Armor = 0.008, AllResist = 0.10, ProcDps = 0.2, ProcHps = 2.5 },
        max      = { Healing = 1.0, SpellDamage = 0.30, Intellect = 0.55, Mp5 = 2.4, CritRating = 8.0, Spirit = 0.20, Stamina = 0.10, Mana = 0.02, Armor = 0.004, AllResist = 0.10, ProcDps = 0.2, ProcHps = 2.5 },
    },

    -- MAGE (classID = 8)
    {
        class = "MAGE", classID = 8, key = "frost", specID = 3, role = "CASTER", label = "Frost", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, FrostSpellDamage = 0.92, ArcaneSpellDamage = 0.05, FireSpellDamage = 0.05, CritRating = 10.0, HitRating = 12.5, Intellect = 0.75, Mp5 = 0.55, Spirit = 0.20, SpellPenetration = 0.60, RangedDps = 6.5, Stamina = 0.30, Mana = 0.05, Armor = 0.008, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.1 },
        max      = { SpellDamage = 1.0, FrostSpellDamage = 0.92, ArcaneSpellDamage = 0.05, FireSpellDamage = 0.05, CritRating = 10.5, HitRating = 13.5, Intellect = 0.45, Mp5 = 0.30, Spirit = 0.10, SpellPenetration = 0.65, RangedDps = 5.0, Stamina = 0.10, Mana = 0.025, Armor = 0.004, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.1 },
    },
    {
        class = "MAGE", classID = 8, key = "fire", specID = 2, role = "CASTER", label = "Fire", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, FireSpellDamage = 0.92, ArcaneSpellDamage = 0.05, FrostSpellDamage = 0.05, CritRating = 12.5, HitRating = 12.5, Intellect = 0.75, Mp5 = 0.55, Spirit = 0.20, SpellPenetration = 0.60, RangedDps = 6.5, Stamina = 0.30, Mana = 0.05, Armor = 0.008, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.1 },
        max      = { SpellDamage = 1.0, FireSpellDamage = 0.92, ArcaneSpellDamage = 0.05, FrostSpellDamage = 0.05, CritRating = 13.0, HitRating = 13.5, Intellect = 0.45, Mp5 = 0.30, Spirit = 0.10, SpellPenetration = 0.65, RangedDps = 5.0, Stamina = 0.10, Mana = 0.025, Armor = 0.004, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.1 },
    },
    {
        class = "MAGE", classID = 8, key = "arcane", specID = 1, role = "CASTER", label = "Arcane", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, ArcaneSpellDamage = 0.55, FrostSpellDamage = 0.35, FireSpellDamage = 0.10, CritRating = 10.5, HitRating = 12.5, Intellect = 0.85, Mp5 = 0.55, Spirit = 0.20, SpellPenetration = 0.60, RangedDps = 6.5, Stamina = 0.30, Mana = 0.05, Armor = 0.008, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.1 },
        max      = { SpellDamage = 1.0, ArcaneSpellDamage = 0.55, FrostSpellDamage = 0.35, FireSpellDamage = 0.10, CritRating = 11.0, HitRating = 13.5, Intellect = 0.50, Mp5 = 0.30, Spirit = 0.10, SpellPenetration = 0.65, RangedDps = 5.0, Stamina = 0.10, Mana = 0.025, Armor = 0.004, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.1 },
    },

    -- WARLOCK (classID = 9)
    {
        class = "WARLOCK", classID = 9, key = "affliction", specID = 1, role = "CASTER", label = "Affliction", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, ShadowSpellDamage = 0.85, FireSpellDamage = 0.15, CritRating = 9.5, HitRating = 13.0, Intellect = 0.45, Spirit = 0.20, Stamina = 0.45, SpellPenetration = 0.60, RangedDps = 6.5, Mana = 0.03, Armor = 0.008, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.15 },
        max      = { SpellDamage = 1.0, ShadowSpellDamage = 0.85, FireSpellDamage = 0.15, CritRating = 10.0, HitRating = 14.0, Intellect = 0.25, Spirit = 0.10, Stamina = 0.18, SpellPenetration = 0.65, RangedDps = 5.0, Mana = 0.015, Armor = 0.004, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.15 },
    },
    {
        class = "WARLOCK", classID = 9, key = "demonology", specID = 2, role = "CASTER", label = "Demonology", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, ShadowSpellDamage = 0.72, FireSpellDamage = 0.28, CritRating = 10.5, HitRating = 13.0, Intellect = 0.50, Spirit = 0.20, Stamina = 0.45, SpellPenetration = 0.60, RangedDps = 6.5, Mana = 0.03, Armor = 0.008, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.15 },
        max      = { SpellDamage = 1.0, ShadowSpellDamage = 0.72, FireSpellDamage = 0.28, CritRating = 11.0, HitRating = 14.0, Intellect = 0.28, Spirit = 0.10, Stamina = 0.18, SpellPenetration = 0.65, RangedDps = 5.0, Mana = 0.015, Armor = 0.004, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.15 },
    },
    {
        class = "WARLOCK", classID = 9, key = "destruction", specID = 3, role = "CASTER", label = "Destruction", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, ShadowSpellDamage = 0.55, FireSpellDamage = 0.45, CritRating = 12.0, HitRating = 13.5, Intellect = 0.45, Spirit = 0.20, Stamina = 0.45, SpellPenetration = 0.65, RangedDps = 6.5, Mana = 0.03, Armor = 0.008, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.15 },
        max      = { SpellDamage = 1.0, ShadowSpellDamage = 0.55, FireSpellDamage = 0.45, CritRating = 12.5, HitRating = 14.5, Intellect = 0.25, Spirit = 0.10, Stamina = 0.18, SpellPenetration = 0.70, RangedDps = 5.0, Mana = 0.015, Armor = 0.004, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.15 },
    },

    -- DRUID (classID = 11)
    {
        class = "DRUID", classID = 11, key = "feral", specID = 2, role = "MELEE", label = "Feral Cat", source = "Classic Era Baseline",
        leveling = { Agility = 0.90, Strength = 1.0, Ap = 0.42, FeralAp = 0.42, CritRating = 12.5, HitRating = 14.0, MeleeDps = 0.80, Stamina = 0.36, Armor = 0.012, DodgeRating = 1.2, AllResist = 0.15, ProcDps = 2.8, ProcHps = 0.15 },
        max      = { Agility = 0.90, Strength = 1.0, Ap = 0.42, FeralAp = 0.42, CritRating = 13.0, HitRating = 15.0, MeleeDps = 0.80, Stamina = 0.12, Armor = 0.006, DodgeRating = 1.2, AllResist = 0.15, ProcDps = 3.0, ProcHps = 0.15 },
    },
    {
        class = "DRUID", classID = 11, key = "bear", specID = nil, role = "TANK", label = "Bear Tank", source = "Classic Era Baseline",
        leveling = { Stamina = 3.0, Armor = 0.75, Agility = 0.85, Strength = 0.45, Ap = 0.22, FeralAp = 0.22, DodgeRating = 9.0, DefenseRating = 0.70, HitRating = 9.0, CritRating = 5.0, Health = 0.20, AllResist = 0.15, ProcDps = 1.8, ProcHps = 1.2 },
        max      = { Stamina = 1.2, Armor = 0.42, Agility = 0.85, Strength = 0.45, Ap = 0.22, FeralAp = 0.22, DodgeRating = 9.0, DefenseRating = 0.70, HitRating = 10.0, CritRating = 5.2, Health = 0.07, AllResist = 0.15, ProcDps = 1.8, ProcHps = 1.2 },
    },
    {
        class = "DRUID", classID = 11, key = "balance", specID = 1, role = "CASTER", label = "Balance", source = "Classic Era Baseline",
        leveling = { SpellDamage = 1.0, ArcaneSpellDamage = 0.62, NatureSpellDamage = 0.38, CritRating = 10.5, HitRating = 12.0, Intellect = 0.55, Mp5 = 0.45, Spirit = 0.20, SpellPenetration = 0.60, Stamina = 0.30, Armor = 0.008, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.2 },
        max      = { SpellDamage = 1.0, ArcaneSpellDamage = 0.62, NatureSpellDamage = 0.38, CritRating = 11.0, HitRating = 13.0, Intellect = 0.30, Mp5 = 0.25, Spirit = 0.10, SpellPenetration = 0.65, Stamina = 0.10, Armor = 0.004, AllResist = 0.15, ProcDps = 2.2, ProcHps = 0.2 },
    },
    {
        class = "DRUID", classID = 11, key = "restoration", specID = 3, role = "HEALER", label = "Restoration", source = "Classic Era Baseline",
        leveling = { Healing = 1.0, SpellDamage = 0.30, Intellect = 0.85, Mp5 = 2.8, Spirit = 0.65, CritRating = 7.0, Stamina = 0.30, Mana = 0.04, Armor = 0.008, AllResist = 0.15, ProcDps = 0.2, ProcHps = 2.5 },
        max      = { Healing = 1.0, SpellDamage = 0.30, Intellect = 0.50, Mp5 = 2.2, Spirit = 0.45, CritRating = 7.5, Stamina = 0.10, Mana = 0.02, Armor = 0.004, AllResist = 0.15, ProcDps = 0.2, ProcHps = 2.5 },
    },
}

-- Season of Discovery rune roles (loaded only when Compat.IS_SOD == true)
if OG.Compat.IS_SOD then
    local sodSpecs = {
        {
            class = "MAGE", classID = 8, key = "arcane_healer", specID = nil, role = "HEALER", label = "Arcane Healer", source = "Season of Discovery",
            max = { SpellDamage = 1.0, Healing = 1.0, ArcaneSpellDamage = 0.75, CritRating = 10.5, HitRating = 6.0, Intellect = 0.85, Mp5 = 1.8, Spirit = 0.35, Stamina = 0.30, Armor = 0.004, AllResist = 0.15, ProcDps = 1.2, ProcHps = 2.4 },
        },
        {
            class = "ROGUE", classID = 4, key = "tank", specID = nil, role = "TANK", label = "Tank", source = "Season of Discovery",
            max = { Stamina = 1.4, Agility = 1.0, Armor = 0.16, DefenseRating = 0.80, DodgeRating = 10.5, ParryRating = 9.5, HitRating = 12.0, CritRating = 7.5, Strength = 0.45, Ap = 0.38, MeleeDps = 3.2, Health = 0.08, AllResist = 0.20, ProcDps = 2.0, ProcHps = 1.0 },
        },
        {
            class = "WARLOCK", classID = 9, key = "tank", specID = nil, role = "TANK", label = "Metamorphosis Tank", source = "Season of Discovery",
            max = { Stamina = 1.5, Armor = 0.30, SpellDamage = 1.0, FireSpellDamage = 0.55, ShadowSpellDamage = 0.45, DefenseRating = 0.85, DodgeRating = 8.0, HitRating = 11.0, CritRating = 8.0, Intellect = 0.45, Health = 0.08, AllResist = 0.20, ProcDps = 1.8, ProcHps = 1.0 },
        },
        {
            class = "SHAMAN", classID = 7, key = "enhancement_tank", specID = nil, role = "TANK", label = "Enhancement Tank", source = "Season of Discovery",
            max = { Stamina = 1.4, Armor = 0.20, Strength = 0.65, Agility = 0.70, Ap = 0.30, DefenseRating = 0.85, DodgeRating = 8.5, ParryRating = 8.5, BlockRating = 4.5, BlockValue = 0.55, HitRating = 10.0, CritRating = 6.5, SpellDamage = 0.50, MeleeDps = 3.2, Intellect = 0.40, Mp5 = 0.45, AllResist = 0.20, ProcDps = 1.8, ProcHps = 1.1 },
        },
        {
            class = "HUNTER", classID = 3, key = "melee", specID = nil, role = "MELEE", label = "Melee Survival", source = "Season of Discovery",
            max = { Agility = 1.0, Strength = 0.72, Ap = 0.44, CritRating = 14.5, HitRating = 17.5, MeleeDps = 5.4, RangedDps = 0.50, Intellect = 0.35, Stamina = 0.20, Armor = 0.005, AllResist = 0.10, ProcDps = 2.8, ProcHps = 0.1 },
        },
    }
    for _, s in ipairs(sodSpecs) do
        table.insert(OG.Data.Weights, s)
    end
end
