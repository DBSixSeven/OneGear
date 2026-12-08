-- Burning Crusade Anniversary / TBC Classic (2.5.x) Curated Item Overrides
-- Loaded only on TBC clients (Compat.IS_TBC == true).
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_TBC) then return end

OG.Data = OG.Data or {}
OG.Data.ItemEffects = OG.Data.ItemEffects or {}
OG.Data.Overrides = {
    [28830] = {
        name = "Dragonspine Trophy",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "haste rating by 325",
        perRole = {
            MELEE  = { bonusStats = { Ap = 40 }, bonusEP = 115.0, note = "Curated +40 AP & ~26% Haste Proc" },
            RANGED = { bonusStats = { Ap = 40, Rap = 40 }, bonusEP = 95.0, note = "Curated +40 AP & Haste Proc" },
        },
    },
    [29383] = {
        name = "Bloodlust Brooch",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "attack power by 278",
        perRole = {
            MELEE  = { bonusStats = { Ap = 72 }, bonusEP = 26.0, note = "Curated +72 AP +278 Use (20s/2m)" },
            RANGED = { bonusStats = { Ap = 72, Rap = 72 }, bonusEP = 24.0, note = "Curated +72 AP +278 Use (20s/2m)" },
        },
    },
    [28034] = {
        name = "Hourglass of the Unraveller",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "attack power by 300",
        perRole = {
            MELEE  = { bonusStats = { CritRating = 32 }, bonusEP = 36.0, note = "Curated +32 Crit & +300 AP Proc" },
            RANGED = { bonusStats = { CritRating = 32 }, bonusEP = 34.0, note = "Curated +32 Crit & +300 AP Proc" },
        },
    },
    [30627] = {
        name = "Tsunami Talisman",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "attack power by 340",
        perRole = {
            MELEE  = { bonusStats = { CritRating = 38, HitRating = 10 }, bonusEP = 38.0, note = "Curated +38 Crit, +10 Hit & +340 AP Proc" },
            RANGED = { bonusStats = { CritRating = 38, HitRating = 10 }, bonusEP = 36.0, note = "Curated +38 Crit, +10 Hit & +340 AP Proc" },
        },
    },
    [32505] = {
        name = "Madness of the Betrayer",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "ignore 300",
        perRole = {
            MELEE  = { bonusStats = { HitRating = 20, Ap = 84 }, bonusEP = 34.0, note = "Curated +20 Hit, +84 AP & ArPen Proc" },
            RANGED = { bonusStats = { HitRating = 20, Ap = 84, Rap = 84 }, bonusEP = 30.0, note = "Curated +20 Hit, +84 AP & ArPen Proc" },
        },
    },
    [34427] = {
        name = "Blackened Naaru Sliver",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "attack power by 44",
        perRole = {
            MELEE  = { bonusStats = { HasteRating = 54 }, bonusEP = 78.0, note = "Curated +54 Haste & Ramping AP Proc" },
            RANGED = { bonusStats = { HasteRating = 54 }, bonusEP = 70.0, note = "Curated +54 Haste & Ramping AP Proc" },
        },
    },
    [32483] = {
        name = "The Skull of Gul'dan",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "haste rating by 175",
        perRole = {
            CASTER = { bonusStats = { HitRating = 25, SpellDamage = 55 }, bonusEP = 42.0, note = "Curated +25 Hit, +55 SP & +175 Haste Use" },
            HEALER = { bonusStats = { SpellDamage = 55, Healing = 55 }, bonusEP = 22.0, note = "Curated +175 Haste Use (20s/2m)" },
        },
    },
    [29370] = {
        name = "Icon of the Silver Crescent",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 155",
        perRole = {
            CASTER = { bonusStats = { SpellDamage = 43 }, bonusEP = 32.0, note = "Curated +43 SP & +155 Use (20s/2m)" },
            HEALER = { bonusStats = { SpellDamage = 43, Healing = 43 }, bonusEP = 14.0, note = "Curated +43 SP & +155 Use" },
        },
    },
    [27683] = {
        name = "Quagmirran's Eye",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "haste rating by 320",
        perRole = {
            CASTER = { bonusStats = { SpellDamage = 37 }, bonusEP = 44.0, note = "Curated +37 SP & +320 Haste Proc" },
            HEALER = { bonusStats = { SpellDamage = 37, Healing = 37 }, bonusEP = 16.0, note = "Curated +37 SP & Harm-Haste Proc" },
        },
    },
    [34429] = {
        name = "Shifting Naaru Sliver",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 320",
        perRole = {
            CASTER = { bonusStats = { HasteRating = 54 }, bonusEP = 62.0, note = "Curated +54 Haste & +320 SP Use" },
            HEALER = { bonusStats = { HasteRating = 54 }, bonusEP = 24.0, note = "Curated +54 Haste & +320 SP Use" },
        },
    },
    [30626] = {
        name = "Sextant of Unstable Currents",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 190",
        perRole = {
            CASTER = { bonusStats = { CritRating = 40 }, bonusEP = 45.0, note = "Curated +40 Crit & +190 SP Proc" },
        },
    },
    [30629] = {
        name = "Scarab of Displacement",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "health by 1250",
        perRole = { TANK = { bonusStats = { DefenseRating = 33, DodgeRating = 25 }, bonusEP = 32.0, note = "Curated +33 Def, +25 Dodge & +1250 HP Use" } },
    },
    [28528] = {
        name = "Moroes' Lucky Pocket Watch",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "dodge rating by 300",
        perRole = { TANK = { bonusStats = { DodgeRating = 38 }, bonusEP = 48.0, note = "Curated +38 Dodge & +300 Dodge Use" } },
    },
    [28590] = {
        name = "Ribbon of Sacrifice",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 92",
        perRole = { HEALER = { bonusStats = { Healing = 92, SpellDamage = 31 }, bonusEP = 22.0, note = "Curated +92 Healing & +194 Heal Use" } },
    },
    [29376] = {
        name = "Essence of the Martyr",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 84",
        perRole = { HEALER = { bonusStats = { Healing = 84, SpellDamage = 28 }, bonusEP = 28.0, note = "Curated +84 Healing & +297 Heal Use" } },
    },
    [32496] = {
        name = "Memento of Tyrande",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 118",
        perRole = { HEALER = { bonusStats = { Healing = 118, SpellDamage = 40 }, bonusEP = 42.0, note = "Curated +118 Healing & +125 MP5 Proc" } },
    },
}
