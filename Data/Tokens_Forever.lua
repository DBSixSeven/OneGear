-- Forever Tier 1 Corrupted Token -> Class & Spec Reward Item IDs
-- Harbinger: Warrior, Shaman, Warlock
-- Sentinel:  Paladin, Rogue, Priest
-- Warden:    Hunter, Mage, Druid
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_FOREVER) then return end

OG.Data = OG.Data or {}

local function makeHarbinger(warDps, warTank, shaResto, shaEnh, shaEle, lock)
    return {
        WARRIOR = { default = warDps, arms = warDps, fury = warDps, protection = warTank, _byRole = { MELEE = warDps, TANK = warTank } },
        SHAMAN  = { default = shaEle, restoration = shaResto, enhancement = shaEnh, enhancement_tank = shaEnh, elemental = shaEle, _byRole = { HEALER = shaResto, MELEE = shaEnh, TANK = shaEnh, CASTER = shaEle } },
        WARLOCK = lock,
    }
end

local function makeSentinel(palRet, palHoly, palProt, rogue, priHeal, priShadow)
    return {
        PALADIN = { default = palRet, retribution = palRet, shockadin = palHoly, holy = palHoly, protection = palProt, _byRole = { MELEE = palRet, HEALER = palHoly, CASTER = palHoly, TANK = palProt } },
        ROGUE   = rogue,
        PRIEST  = { default = priShadow, holy = priHeal, discipline = priHeal, shadow = priShadow, _byRole = { HEALER = priHeal, CASTER = priShadow } },
    }
end

local function makeWarden(hunter, mage, druResto, druBear, druFeral, druBal)
    return {
        HUNTER = hunter,
        MAGE   = mage,
        DRUID  = { default = druFeral, restoration = druResto, bear = druBear, feral = druFeral, balance = druBal, _byRole = { HEALER = druResto, TANK = druBear, MELEE = druFeral, CASTER = druBal } },
    }
end

OG.Data.Tokens = {
    -- Chestguard (ilvl 72)
    [279024] = { slot = "CHEST",    classes = makeWarden(280896, 280450, 280974, 280988, 280994, 281000) },
    [279025] = { slot = "CHEST",    classes = makeSentinel(280928, 280934, 280941, 280879, 280912, 280919) },
    [279026] = { slot = "CHEST",    classes = makeHarbinger(280902, 280908, 280950, 280955, 280961, 280883) },

    -- Pauldrons (ilvl 70)
    [279028] = { slot = "SHOULDER", classes = makeWarden(280897, 280454, 280976, 280987, 280993, 280999) },
    [279029] = { slot = "SHOULDER", classes = makeSentinel(280929, 280935, 280942, 280876, 280917, 280923) },
    [279030] = { slot = "SHOULDER", classes = makeHarbinger(280903, 280909, 280944, 280956, 280962, 280882) },

    -- Helm (ilvl 68 / 70)
    [279031] = { slot = "HEAD",     classes = makeWarden(280898, 280455, 280977, 280986, 280992, 280998) },
    [279032] = { slot = "HEAD",     classes = makeSentinel(280930, 280936, 280937, 280877, 280918, 280924) },
    [279033] = { slot = "HEAD",     classes = makeHarbinger(280904, 280910, 280951, 280957, 280963, 280887) },

    -- Gloves (ilvl 70)
    [279034] = { slot = "HAND",     classes = makeWarden(280893, 280451, 280965, 280991, 280997, 281003) },
    [279035] = { slot = "HAND",     classes = makeSentinel(280925, 280931, 280938, 280875, 280913, 280920) },
    [279036] = { slot = "HAND",     classes = makeHarbinger(280899, 280905, 280949, 280952, 280958, 280888) },

    -- Leggings (ilvl 72)
    [279037] = { slot = "LEGS",     classes = makeWarden(280895, 280453, 280971, 280989, 280995, 281001) },
    [279038] = { slot = "LEGS",     classes = makeSentinel(280927, 280933, 280940, 280872, 280915, 280922) },
    [279039] = { slot = "LEGS",     classes = makeHarbinger(280901, 280907, 280947, 280954, 280960, 280886) },

    -- Boots (ilvl 70)
    [279040] = { slot = "FEET",     classes = makeWarden(280894, 280452, 280967, 280990, 280996, 281002) },
    [279041] = { slot = "FEET",     classes = makeSentinel(280926, 280932, 280939, 280878, 280914, 280921) },
    [279042] = { slot = "FEET",     classes = makeHarbinger(280900, 280906, 280945, 280953, 280959, 280889) },
}

OG.Data.TokenRewardStats = {
    [280450] = { name = "Manaflare Robes", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 23, Intellect = 16, Healing = 21, SpellDamage = 21, HitRating = 12, CritRating = 15, Armor = 110 } },
    [280451] = { name = "Manaflare Gloves", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 14, Intellect = 16, Healing = 15, SpellDamage = 15, Spirit = 12, HitRating = 11, Armor = 67 } },
    [280452] = { name = "Manaflare Boots", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 16, Intellect = 13, Healing = 28, SpellDamage = 28, Armor = 74 } },
    [280453] = { name = "Manaflare Pants", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 18, Intellect = 22, Healing = 23, SpellDamage = 23, SpellPenetration = 5, Spirit = 11, Armor = 97 } },
    [280454] = { name = "Manaflare Mantle", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 16, Intellect = 14, Healing = 16, SpellDamage = 16, SpellPenetration = 4, HitRating = 10, Armor = 80 } },
    [280455] = { name = "Manaflare Crown", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 19, Intellect = 22, Healing = 28, SpellDamage = 28, CritRating = 15, Armor = 87 } },
    [280872] = { name = "Grimstitch Pants", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Strength = 19, Agility = 22, Stamina = 23, HitRating = 17, Armor = 188 } },
    [280875] = { name = "Grimstitch Gloves", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Strength = 14, Agility = 16, Stamina = 17, CritRating = 14, Armor = 131 } },
    [280876] = { name = "Grimstitch Spaulders", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Strength = 13, Agility = 19, Stamina = 18, CritRating = 14, Armor = 157 } },
    [280877] = { name = "Grimstitch Mask", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Strength = 18, Agility = 21, Stamina = 22, HitRating = 17, Armor = 171 } },
    [280878] = { name = "Grimstitch Boots", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Agility = 24, Stamina = 16, HitRating = 13, Armor = 144 } },
    [280879] = { name = "Grimstitch Chestpiece", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Agility = 29, Stamina = 22, HitRating = 16, CritRating = 14, Armor = 215 } },
    [280882] = { name = "Demonheart Spaulders", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 15, Intellect = 14, Healing = 16, SpellDamage = 16, HitRating = 10, CritRating = 14, Armor = 80 } },
    [280883] = { name = "Demonheart Robes", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 23, Intellect = 17, Healing = 21, SpellDamage = 21, HitRating = 21, Armor = 110 } },
    [280886] = { name = "Demonheart Leggings", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 18, Intellect = 21, Healing = 22, SpellDamage = 22, Spirit = 12, HitRating = 13, Armor = 97 } },
    [280887] = { name = "Demonheart Skullcap", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 21, Intellect = 18, Healing = 22, SpellDamage = 22, SpellPenetration = 4, HitRating = 11, Armor = 87 } },
    [280888] = { name = "Demonheart Gloves", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 17, Intellect = 16, Healing = 16, SpellDamage = 16, CritRating = 14, Armor = 67 } },
    [280889] = { name = "Demonheart Boots", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 22, Intellect = 17, Healing = 19, SpellDamage = 19, Armor = 74 } },
    [280893] = { name = "Wildstalker's Gauntlets", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Agility = 16, Stamina = 12, Intellect = 15, Spirit = 8, CritRating = 14, Armor = 279 } },
    [280894] = { name = "Wildstalker's Greaves", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Agility = 17, Stamina = 13, Intellect = 12, HitRating = 11, CritRating = 14, Armor = 307 } },
    [280895] = { name = "Wildstalker's Legguards", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Agility = 23, Stamina = 21, Intellect = 22, CritRating = 14, Armor = 401 } },
    [280896] = { name = "Wildstalker's Breastplate", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Agility = 29, Stamina = 21, Intellect = 17, CritRating = 14, Armor = 458 } },
    [280897] = { name = "Wildstalker's Spaulders", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Agility = 25, Stamina = 12, Intellect = 11, CritRating = 14, Armor = 335 } },
    [280898] = { name = "Wildstalker's Helm", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Agility = 22, Stamina = 21, Intellect = 20, CritRating = 15, Armor = 362 } },
    [280899] = { name = "Gauntlets of Glory", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Strength = 17, Agility = 14, Stamina = 16, ExpertiseRating = 12, Armor = 495 } },
    [280900] = { name = "Greaves of Glory", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Strength = 24, Stamina = 17, CritRating = 14, Armor = 544 } },
    [280901] = { name = "Legplates of Glory", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Strength = 26, Agility = 17, Stamina = 27, HitRating = 11, Armor = 712 } },
    [280902] = { name = "Breastplate of Glory", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Strength = 22, Stamina = 23, HitRating = 19, ExpertiseRating = 17, Armor = 814 } },
    [280903] = { name = "Shoulders of Glory", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Strength = 19, Agility = 13, Stamina = 19, ExpertiseRating = 10, Armor = 594 } },
    [280904] = { name = "Helm of Glory", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Strength = 30, Stamina = 21, CritRating = 15, HasteRating = 10, Armor = 643 } },
    [280905] = { name = "Handguards of Glory", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Strength = 16, Agility = 7, Stamina = 23, DefenseRating = 10, Armor = 495 } },
    [280906] = { name = "Sabatons of Glory", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Strength = 15, Stamina = 23, ExpertiseRating = 8, DefenseRating = 10, Armor = 544 } },
    [280907] = { name = "Legguards of Glory", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Strength = 23, Stamina = 24, DefenseRating = 12, ParryRating = 16, Armor = 712 } },
    [280908] = { name = "Chestguard of Glory", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Strength = 20, Agility = 7, Stamina = 31, HitRating = 11, DefenseRating = 10, Armor = 814 } },
    [280909] = { name = "Pauldrons of Glory", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Strength = 15, Stamina = 24, ExpertiseRating = 12, DefenseRating = 8, Armor = 594 } },
    [280910] = { name = "Greathelm of Glory", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Strength = 17, Stamina = 32, ExpertiseRating = 13, DefenseRating = 11, Armor = 643 } },
    [280912] = { name = "Robes of Conviction", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 22, Intellect = 16, Healing = 39, SpellDamage = 13, Spirit = 16, CritRating = 15, Armor = 110 } },
    [280913] = { name = "Handguards of Conviction", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 16, Intellect = 14, Healing = 26, SpellDamage = 9, Spirit = 13, Armor = 67, Mp5 = 5 } },
    [280914] = { name = "Boots of Conviction", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 16, Intellect = 24, Healing = 29, SpellDamage = 10, Armor = 74 } },
    [280915] = { name = "Leggings of Conviction", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 21, Intellect = 18, Healing = 37, SpellDamage = 12, Spirit = 22, Armor = 97 } },
    [280917] = { name = "Pauldrons of Conviction", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 17, Intellect = 13, Healing = 37, SpellDamage = 12, Spirit = 15, Armor = 80 } },
    [280918] = { name = "Halo of Conviction", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 22, Intellect = 21, Healing = 41, SpellDamage = 14, Spirit = 15, Armor = 87 } },
    [280919] = { name = "Garb of Conviction", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 23, Intellect = 17, Healing = 24, SpellDamage = 24, HitRating = 19, Armor = 110 } },
    [280920] = { name = "Gloves of Conviction", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 17, Intellect = 13, Healing = 15, SpellDamage = 15, SpellPenetration = 6, Armor = 67 } },
    [280921] = { name = "Treads of Conviction", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 16, Intellect = 14, Healing = 15, SpellDamage = 15, Spirit = 13, HitRating = 10, Armor = 74 } },
    [280922] = { name = "Pants of Conviction", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 23, Intellect = 22, Healing = 19, SpellDamage = 19, Spirit = 12, CritRating = 14, Armor = 97 } },
    [280923] = { name = "Mantle of Conviction", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 16, Intellect = 19, Healing = 15, SpellDamage = 15, HitRating = 11, Armor = 80 } },
    [280924] = { name = "Crown of Conviction", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 21, Intellect = 18, Healing = 28, SpellDamage = 28, HitRating = 13, Armor = 87 } },
    [280925] = { name = "Justice Gauntlets", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Strength = 14, Stamina = 16, Intellect = 13, Healing = 15, SpellDamage = 15, HitRating = 11, Armor = 495 } },
    [280926] = { name = "Justice Greaves", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Strength = 16, Stamina = 12, Intellect = 11, Healing = 16, SpellDamage = 16, CritRating = 14, Armor = 544 } },
    [280927] = { name = "Justice Leggings", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Strength = 20, Stamina = 21, Intellect = 20, Healing = 13, SpellDamage = 13, CritRating = 14, Armor = 712 } },
    [280928] = { name = "Justice Breastplate", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Strength = 19, Stamina = 22, Intellect = 17, Healing = 15, SpellDamage = 15, ExpertiseRating = 16, Armor = 814 } },
    [280929] = { name = "Justice Spaulders", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Strength = 17, Stamina = 13, Intellect = 13, Healing = 12, SpellDamage = 12, HitRating = 11, Armor = 594 } },
    [280930] = { name = "Justice Crown", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Strength = 22, Stamina = 18, Intellect = 21, Healing = 20, SpellDamage = 20, Armor = 643 } },
    [280931] = { name = "Justice Gloves", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 16, Intellect = 24, Healing = 29, SpellDamage = 10, Armor = 495 } },
    [280932] = { name = "Justice Treads", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 16, Intellect = 13, Healing = 29, SpellDamage = 10, CritRating = 14, Armor = 544, Mp5 = 5 } },
    [280933] = { name = "Justice Legplates", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 22, Intellect = 19, Healing = 37, SpellDamage = 12, Spirit = 16, CritRating = 14, Armor = 712 } },
    [280934] = { name = "Justice Tunic", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 21, Intellect = 22, Healing = 37, SpellDamage = 12, CritRating = 15, Armor = 814 } },
    [280935] = { name = "Justice Epaulets", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 17, Intellect = 12, Healing = 29, SpellDamage = 10, Spirit = 11, CritRating = 14, Armor = 594 } },
    [280936] = { name = "Justice Headpiece", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 22, Intellect = 21, Healing = 41, SpellDamage = 14, Spirit = 15, Armor = 643 } },
    [280937] = { name = "Justice Greathelm", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 28, Intellect = 21, Healing = 21, SpellDamage = 21, DefenseRating = 7, BlockRating = 10, Armor = 643 } },
    [280938] = { name = "Justice Handguards", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 20, Intellect = 15, Healing = 21, SpellDamage = 21, DefenseRating = 6, Armor = 495 } },
    [280939] = { name = "Justice Sabatons", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 22, Intellect = 15, Healing = 12, SpellDamage = 12, ExpertiseRating = 8, DefenseRating = 5, Armor = 544 } },
    [280940] = { name = "Justice Legguards", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 27, Intellect = 23, Healing = 13, SpellDamage = 13, HitRating = 14, DefenseRating = 8, Armor = 712 } },
    [280941] = { name = "Justice Chestguard", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 29, Intellect = 20, Healing = 16, SpellDamage = 16, DefenseRating = 8, BlockRating = 11, Armor = 814 } },
    [280942] = { name = "Justice Pauldrons", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 22, Intellect = 15, Healing = 12, SpellDamage = 12, DefenseRating = 6, BlockValue = 12, Armor = 594 } },
    [280944] = { name = "Spiritcaller Epaulets", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 17, Intellect = 16, Healing = 29, SpellDamage = 10, Spirit = 14, Armor = 335 } },
    [280945] = { name = "Spiritcaller Greaves", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 16, Intellect = 14, Healing = 40, SpellDamage = 13, Spirit = 13, Armor = 307 } },
    [280947] = { name = "Spiritcaller Pants", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 23, Intellect = 22, Healing = 29, SpellDamage = 10, Spirit = 15, CritRating = 14, Armor = 401 } },
    [280949] = { name = "Spiritcaller Gauntlets", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 16, Intellect = 24, Healing = 29, SpellDamage = 10, Armor = 279 } },
    [280950] = { name = "Spiritcaller Breastplate", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 23, Intellect = 22, Healing = 37, SpellDamage = 12, Spirit = 19, Armor = 458 } },
    [280951] = { name = "Spiritcaller Helmet", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 21, Intellect = 18, Healing = 34, SpellDamage = 11, Spirit = 17, Armor = 362, Mp5 = 5 } },
    [280952] = { name = "Spiritcaller Grips", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Strength = 16, Stamina = 15, Intellect = 12, Healing = 14, SpellDamage = 14, HitRating = 10, Armor = 279 } },
    [280953] = { name = "Spiritcaller Treads", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Strength = 17, Stamina = 11, Intellect = 10, Healing = 15, SpellDamage = 15, CritRating = 14, Armor = 307 } },
    [280954] = { name = "Spiritcaller Leggings", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Strength = 20, Stamina = 21, Intellect = 17, Healing = 13, SpellDamage = 13, CritRating = 14, Armor = 401 } },
    [280955] = { name = "Spiritcaller Armor", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Strength = 22, Stamina = 21, Intellect = 20, Healing = 13, SpellDamage = 13, CritRating = 14, Armor = 458 } },
    [280956] = { name = "Spiritcaller Spaulders", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Strength = 16, Stamina = 17, Intellect = 12, Healing = 14, SpellDamage = 14, ExpertiseRating = 11, Armor = 335 } },
    [280957] = { name = "Spiritcaller Crown", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Strength = 21, Stamina = 22, Intellect = 13, Healing = 21, SpellDamage = 21, ExpertiseRating = 8, Armor = 362 } },
    [280958] = { name = "Spiritcaller Gloves", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 16, Intellect = 14, Healing = 15, SpellDamage = 15, Spirit = 13, HitRating = 10, Armor = 279 } },
    [280959] = { name = "Spiritcaller Boots", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 16, Intellect = 13, Healing = 28, SpellDamage = 28, Armor = 307 } },
    [280960] = { name = "Spiritcaller Kilt", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 23, Intellect = 22, Healing = 32, SpellDamage = 32, Armor = 401 } },
    [280961] = { name = "Spiritcaller Embrace", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 22, Intellect = 19, Healing = 23, SpellDamage = 23, Spirit = 10, CritRating = 14, Armor = 458 } },
    [280962] = { name = "Spiritcaller Mantle", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 17, Intellect = 16, Healing = 16, SpellDamage = 16, CritRating = 14, Armor = 335 } },
    [280963] = { name = "Spiritcaller Headdress", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 22, Intellect = 13, Healing = 24, SpellDamage = 24, SpellPenetration = 5, HitRating = 10, Armor = 362 } },
    [280965] = { name = "Grovekeeper Handguards", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 17, Intellect = 16, Healing = 20, SpellDamage = 7, Spirit = 8, CritRating = 14, Armor = 131 } },
    [280967] = { name = "Grovekeeper Boots", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 16, Intellect = 24, Healing = 29, SpellDamage = 10, Armor = 144 } },
    [280971] = { name = "Grovekeeper Legguards", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 23, Intellect = 22, Healing = 37, SpellDamage = 13, Spirit = 19, Armor = 188 } },
    [280974] = { name = "Grovekeeper Chestguard", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 23, Intellect = 22, Healing = 37, SpellDamage = 12, Spirit = 19, Armor = 215 } },
    [280976] = { name = "Grovekeeper Pauldrons", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 16, Intellect = 14, Healing = 29, SpellDamage = 10, Spirit = 13, Armor = 157, Mp5 = 4 } },
    [280977] = { name = "Grovekeeper Cover", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 21, Intellect = 18, Healing = 34, SpellDamage = 11, Spirit = 17, Armor = 171, Mp5 = 5 } },
    [280986] = { name = "Grovekeeper Headdress", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Strength = 19, Stamina = 25, DefenseRating = 11, DodgeRating = 13, Armor = 171 } },
    [280987] = { name = "Grovekeeper Spaulders", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Strength = 15, Agility = 11, Stamina = 25, DefenseRating = 8, Armor = 157 } },
    [280988] = { name = "Grovekeeper Armor", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Strength = 18, Agility = 13, Stamina = 29, DefenseRating = 8, Armor = 215 } },
    [280989] = { name = "Grovekeeper Leggings", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Strength = 22, Agility = 18, Stamina = 26, DefenseRating = 8, Armor = 188 } },
    [280990] = { name = "Grovekeeper Treads", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Strength = 17, Stamina = 21, HitRating = 8, DefenseRating = 8, Armor = 144 } },
    [280991] = { name = "Grovekeeper Gauntlets", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Strength = 17, Stamina = 21, ExpertiseRating = 11, DefenseRating = 9, Armor = 131 } },
    [280992] = { name = "Grovekeeper Antlers", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Strength = 22, Agility = 15, Stamina = 21, Intellect = 20, Armor = 171 } },
    [280993] = { name = "Grovekeeper Mantle", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Strength = 17, Agility = 10, Stamina = 21, Intellect = 14, Armor = 157 } },
    [280994] = { name = "Grovekeeper Leathers", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Strength = 20, Agility = 22, Stamina = 23, Intellect = 15, Armor = 215 } },
    [280995] = { name = "Grovekeeper Kilt", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Strength = 21, Agility = 16, Stamina = 23, Intellect = 18, Armor = 188 } },
    [280996] = { name = "Grovekeeper Sandals", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Strength = 13, Agility = 21, Stamina = 16, Intellect = 8, Armor = 144 } },
    [280997] = { name = "Grovekeeper Mitts", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Strength = 14, Agility = 16, Stamina = 17, Intellect = 13, Armor = 131 } },
    [280998] = { name = "Grovekeeper Cowl", ilvl = 70, equipLoc = "INVTYPE_HEAD", stats = { Stamina = 24, Intellect = 21, Healing = 19, SpellDamage = 19, Spirit = 14, HitRating = 10, Armor = 171 } },
    [280999] = { name = "Grovekeeper Shoulderpads", ilvl = 70, equipLoc = "INVTYPE_SHOULDER", stats = { Stamina = 16, Intellect = 18, Healing = 16, SpellDamage = 16, SpellPenetration = 5, Armor = 157 } },
    [281000] = { name = "Grovekeeper Vest", ilvl = 72, equipLoc = "INVTYPE_CHEST", stats = { Stamina = 22, Intellect = 19, Healing = 19, SpellDamage = 19, Spirit = 17, HitRating = 13, Armor = 215 } },
    [281001] = { name = "Grovekeeper Trousers", ilvl = 72, equipLoc = "INVTYPE_LEGS", stats = { Stamina = 23, Intellect = 22, Healing = 23, SpellDamage = 23, Spirit = 15, Armor = 188 } },
    [281002] = { name = "Grovekeeper Stompers", ilvl = 70, equipLoc = "INVTYPE_FEET", stats = { Stamina = 16, Intellect = 14, Healing = 15, SpellDamage = 15, Spirit = 13, HitRating = 10, Armor = 144 } },
    [281003] = { name = "Grovekeeper Grips", ilvl = 70, equipLoc = "INVTYPE_HAND", stats = { Stamina = 17, Intellect = 16, Healing = 23, SpellDamage = 23, Armor = 131 } },
}
