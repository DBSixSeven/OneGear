-- Classic Era (Vanilla 1.15.x) Curated Item Overrides
-- Loaded only on Classic Era clients (Compat.IS_CLASSIC_ERA == true).
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_CLASSIC_ERA) then return end

OG.Data = OG.Data or {}
OG.Data.ItemEffects = OG.Data.ItemEffects or {}
OG.Data.Overrides = {
    [11815] = {
        name = "Hand of Justice",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "extra attack",
        perRole = {
            MELEE = { bonusStats = { Ap = 20 }, extraAttackPct = 0.02, note = "Curated 2% Extra Swing +20 AP" },
            TANK  = { bonusStats = { Ap = 20 }, extraAttackPct = 0.02, note = "Curated 2% Extra Swing +20 AP" },
        },
    },
    [13965] = {
        name = "Blackhand's Breadth",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "critical strike by 2%",
        perRole = { DEFAULT = { bonusStats = { CritRating = 2 }, note = "Curated +2% Crit" } },
    },
    [12930] = {
        name = "Briarwood Reed",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 29",
        perRole = { DEFAULT = { bonusStats = { SpellDamage = 29, Healing = 29 }, note = "Curated +29 Spell Power" } },
    },
    [20130] = {
        name = "Diamond Flask",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "Strength by 75",
        perRole = {
            MELEE = { bonusEP = 22.0, note = "Curated +75 Str (60s/6m)" },
            TANK  = { bonusEP = 18.0, note = "Curated +75 Str + Regen" },
        },
    },
    [19379] = {
        name = "Neltharion's Tear",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 44",
        perRole = { CASTER = { bonusStats = { HitRating = 2, SpellDamage = 44 }, note = "Curated +2% Spell Hit, +44 Spell Dmg" } },
    },
    [19406] = {
        name = "Drake Fang Talisman",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "Attack Power by 56",
        perRole = {
            MELEE = { bonusStats = { HitRating = 2, Ap = 56, DodgeRating = 1 }, note = "Curated +2% Hit, +56 AP, +1% Dodge" },
            TANK  = { bonusStats = { HitRating = 2, Ap = 56, DodgeRating = 1 }, note = "Curated +2% Hit, +56 AP, +1% Dodge" },
        },
    },
    [19339] = {
        name = "Mind Quickening Gem",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "casting speed by 33%",
        perRole = {
            CASTER = { bonusEP = 36.0, note = "Curated +33% Haste (20s/5m)" },
            HEALER = { bonusEP = 26.0, note = "Curated +33% Haste (20s/5m)" },
        },
    },
    [18820] = {
        name = "Talisman of Ephemeral Power",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 175",
        perRole = {
            CASTER = { bonusEP = 32.0, note = "Curated +175 SP (15s/90s)" },
            HEALER = { bonusEP = 22.0, note = "Curated +175 Heal (15s/90s)" },
        },
    },
    [19950] = {
        name = "Zandalarian Hero Charm",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 204",
        perRole = {
            CASTER = { bonusEP = 34.0, note = "Curated +204 SP ramping (20s/2m)" },
            HEALER = { bonusEP = 24.0, note = "Curated +408 Heal ramping (20s/2m)" },
        },
    },
    [22954] = {
        name = "Kiss of the Spider",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "attack speed by 20%",
        perRole = {
            MELEE = { bonusStats = { CritRating = 1, HitRating = 1 }, bonusEP = 32.0, note = "Curated +20% Haste +1% Crit +1% Hit" },
            TANK  = { bonusStats = { CritRating = 1, HitRating = 1 }, bonusEP = 20.0, note = "Curated +20% Haste Threat" },
        },
    },
    [23041] = {
        name = "Slayer's Crest",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "Attack Power by 64",
        perRole = {
            MELEE  = { bonusStats = { Ap = 64 }, bonusEP = 26.0, note = "Curated +64 AP +260 Use (20s/2m)" },
            RANGED = { bonusStats = { Rap = 64, Ap = 64 }, bonusEP = 22.0, note = "Curated +64 AP +260 Use (20s/2m)" },
        },
    },
    [23206] = {
        name = "Mark of the Champion",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "undead and demons by 150",
        perRole = {
            MELEE  = { bonusEP = 28.0, note = "Curated +150 AP vs Undead/Demon" },
            RANGED = { bonusEP = 24.0, note = "Curated +150 AP vs Undead/Demon" },
        },
    },
    [23207] = {
        name = "Mark of the Champion",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "undead and demons by up to 85",
        perRole = {
            CASTER = { bonusEP = 30.0, note = "Curated +85 SP vs Undead/Demon" },
            HEALER = { bonusEP = 8.0, note = "Curated Caster Offensive Trinket" },
        },
    },
    [19395] = {
        name = "Rejuvenating Gem",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "up to 66",
        perRole = { HEALER = { bonusStats = { Healing = 66, Mp5 = 9 }, note = "Curated +66 Healing, +9 MP5" } },
    },
    [19431] = {
        name = "Styleen's Impeding Scarab",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "Defense +13",
        perRole = { TANK = { bonusStats = { DefenseRating = 13, BlockRating = 5, BlockValue = 24 }, note = "Curated +13 Def, +5% Block, +24 BV" } },
    },
    [11684] = {
        name = "Ironfoe",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "2 extra attacks",
        perRole = {
            MELEE = { extraAttackPct = 0.045, note = "Curated Dual Extra Swing Proc (~4.5%)" },
            TANK  = { extraAttackPct = 0.045, note = "Curated Dual Extra Swing Proc (~4.5%)" },
        },
    },
    [17705] = {
        name = "Thrash Blade",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "extra attack",
        perRole = {
            MELEE = { extraAttackPct = 0.035, note = "Curated Extra Swing Proc (~3.5%)" },
            TANK  = { extraAttackPct = 0.035, note = "Curated Extra Swing Proc (~3.5%)" },
        },
    },
    [871] = {
        name = "Flurry Axe",
        source = "Curated",
        replaceHeuristics = true,
        fingerprint = "extra attack",
        perRole = {
            MELEE = { extraAttackPct = 0.04, note = "Curated Extra Swing Proc (~4%)" },
            TANK  = { extraAttackPct = 0.04, note = "Curated Extra Swing Proc (~4%)" },
        },
    },
}
