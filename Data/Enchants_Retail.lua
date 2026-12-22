-- Retail (Midnight) Enchant Catalog
local _, OG = ...
if not (OG.Compat and OG.Compat.IS_RETAIL) then return end

OG.Data = OG.Data or {}
OG.Data.Enchants = {
    -- Helm (Midnight)
    { name = "Enchant Helm - Empowered Rune of Avoidance", slot = "HEAD", stats = { Avoidance = 120, Stamina = 80 } },
    { name = "Enchant Helm - Blessing of the Sunwell", slot = "HEAD", stats = { Intellect = 95, CritRating = 85 } },
    { name = "Enchant Helm - Quel'Thalas Vanguard", slot = "HEAD", stats = { Strength = 95, Agility = 95, MasteryRating = 85 } },

    -- Shoulders (Midnight)
    { name = "Enchant Shoulders - Silvermoon's Might", slot = "SHOULDER", stats = { Strength = 90, Agility = 90, HasteRating = 80 } },
    { name = "Enchant Shoulders - Arcane Inscription", slot = "SHOULDER", stats = { Intellect = 90, HasteRating = 80 } },
    { name = "Enchant Shoulders - Ward of the Bulwark", slot = "SHOULDER", stats = { Stamina = 110, Versatility = 80 } },

    -- Chest (Midnight)
    { name = "Enchant Chest - Mark of the Rootwarden", slot = "CHEST", stats = { Agility = 135, Speed = 90 } },
    { name = "Enchant Chest - Crystalline Radiance", slot = "CHEST", stats = { Strength = 135, Agility = 135, Intellect = 135 } },
    { name = "Enchant Chest - Council's Intellect", slot = "CHEST", stats = { Intellect = 120, Mana = 400 } },
    { name = "Enchant Chest - Oathsworn's Tenacity", slot = "CHEST", stats = { Stamina = 175 } },

    -- Legs (Midnight Spellthreads & Armor Kits)
    { name = "Sunfire Silk Spellthread", slot = "LEGS", stats = { Intellect = 140, Stamina = 115 } },
    { name = "Arcanoweave Spellthread", slot = "LEGS", stats = { Intellect = 140, MasteryRating = 90 } },
    { name = "Thalassian Scout Armor Kit", slot = "LEGS", stats = { Strength = 140, Agility = 140, Stamina = 115 } },
    { name = "Forest Hunter's Armor Kit", slot = "LEGS", stats = { Strength = 130, Agility = 130, CritRating = 95 } },

    -- Boots (Midnight)
    { name = "Enchant Boots - Lynx's Dexterity", slot = "FEET", stats = { Stamina = 95, Avoidance = 110 } },
    { name = "Enchant Boots - Farstrider's Hunt", slot = "FEET", stats = { Agility = 85, Strength = 85, Speed = 95 } },
    { name = "Enchant Boots - Defender's March", slot = "FEET", stats = { Stamina = 140 } },

    -- Rings (Midnight)
    { name = "Enchant Ring - Eyes of the Eagle", slot = "FINGER", stats = { CritRating = 115 } },
    { name = "Enchant Ring - Radiant Critical Strike", slot = "FINGER", stats = { CritRating = 110 } },
    { name = "Enchant Ring - Radiant Haste", slot = "FINGER", stats = { HasteRating = 110 } },
    { name = "Enchant Ring - Radiant Mastery", slot = "FINGER", stats = { MasteryRating = 110 } },
    { name = "Enchant Ring - Radiant Versatility", slot = "FINGER", stats = { Versatility = 110 } },

    -- Weapons (Midnight)
    { name = "Enchant Weapon - Berserker's Rage", slot = "WEAPON", stats = { CritRating = 130, HasteRating = 90 }, procDps = 45 },
    { name = "Enchant Weapon - Worldsoul Aegis", slot = "WEAPON", stats = { Stamina = 150, Versatility = 120 }, procHps = 25 },
    { name = "Enchant Weapon - Authority of Radiant Power", slot = "WEAPON", stats = { Strength = 110, Agility = 110, Intellect = 110 }, procDps = 55 },
    { name = "Enchant Weapon - Authority of the Depths", slot = "WEAPON", stats = {}, procDps = 85 },
    { name = "Enchant Weapon - Authority of Fiery Resolve", slot = "WEAPON", stats = { Intellect = 95 }, procHps = 75 },
}
