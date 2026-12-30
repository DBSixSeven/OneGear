---@type string, OneGearAddon
local _, OG = ...
local Compat = OG.Compat

local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local tostring = tostring
local type = type
local math_max = math.max
local math_floor = math.floor
local table_insert = table.insert
local table_concat = table.concat
local rawget = rawget
local wipe = _G.wipe or function(t)
    for k in pairs(t) do
        t[k] = nil
    end
end

local Parser = {}
OG.Parser = Parser

local apiStatScratch = {}

local PHYSICAL_CRIT_CLASSES = { WARRIOR = true, ROGUE = true, HUNTER = true, PALADIN = true, DRUID = true, SHAMAN = true }
local SPELL_CRIT_CLASSES    = { MAGE = true, PRIEST = true, WARLOCK = true, PALADIN = true, DRUID = true, SHAMAN = true }

local function cleanText(str)
    if not str then return "" end
    str = str:gsub("|c%x%x%x%x%x%x%x%x", "")
    str = str:gsub("|r", "")
    str = str:gsub("|T.-|t", "")
    str = str:gsub("|4([^:;]+):([^:;]+)[^;]*;", "%2")
    str = str:gsub("\194\160", " ")
    str = str:gsub("^%s+", ""):gsub("%s+$", "")
    return str
end

local function parseNumber(numStr)
    if not numStr then return nil end
    local s = tostring(numStr):gsub("\194\160", ""):gsub("%s+", "")
    if s == "" then return nil end
    local lastDot = s:match("^.*()%.")
    local lastComma = s:match("^.*(),")
    if lastDot and lastComma then
        if lastComma > lastDot then
            s = s:gsub("%.", ""):gsub(",", ".")
        else
            s = s:gsub(",", "")
        end
    elseif lastComma then
        if s:match("^%d+,%d%d%d$") then
            s = s:gsub(",", "")
        else
            s = s:gsub(",", ".")
        end
    end
    return tonumber(s)
end

-- Convert a localized Blizzard format string (e.g. WEAPON_SPEED, DPS_TEMPLATE) into a Lua 5.1 pattern.
local function formatToPattern(fmt, anchored)
    if type(fmt) ~= "string" or fmt == "" then return nil end
    local pat = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    pat = pat:gsub("%%%%%d*%$?%.?%d*[df]", "([%%d%%.,%%s]-)")
    pat = pat:gsub("%%%%%d*%$?s", "(.+)")
    if anchored then
        pat = "^" .. pat .. "$"
    end
    return pat
end

local function addStat(stats, key, amount)
    if not key or not amount or amount == 0 then return end
    stats[key] = (stats[key] or 0) + amount
end

-- Map plain/short stat names (case-insensitive) to canonical OneGear stat keys.
local STAT_NAME_MAP = {
    ["strength"]              = "Strength",
    ["agility"]               = "Agility",
    ["stamina"]               = "Stamina",
    ["intellect"]             = "Intellect",
    ["spirit"]                = "Spirit",
    ["armor"]                 = "Armor",
    ["health"]                = "Health",
    ["mana"]                  = "Mana",
    ["attack power"]          = "Ap",
    ["ranged attack power"]   = "Rap",
    ["feral attack power"]    = "FeralAp",
    ["spell power"]           = "SpellDamage",
    ["spell damage"]          = "SpellDamage",
    ["healing"]               = "Healing",
    ["healing power"]         = "Healing",
    ["spell damage and healing"] = "SpellDamage",
    ["damage and healing"]    = "SpellDamage",
    ["block value"]           = "BlockValue",
    ["shield block value"]    = "BlockValue",
    ["block"]                 = "BlockRating",
    ["block rating"]          = "BlockRating",
    ["defense"]               = "DefenseRating",
    ["defense rating"]        = "DefenseRating",
    ["dodge"]                 = "DodgeRating",
    ["dodge rating"]          = "DodgeRating",
    ["parry"]                 = "ParryRating",
    ["parry rating"]          = "ParryRating",
    ["critical strike"]       = "CritRating",
    ["critical strike rating"] = "CritRating",
    ["critical strike chance"] = "CritRating",
    ["crit"]                  = "CritRating",
    ["spell critical strike"] = "CritRating",
    ["hit"]                   = "HitRating",
    ["hit rating"]            = "HitRating",
    ["hit chance"]            = "HitRating",
    ["spell hit"]             = "HitRating",
    ["haste"]                 = "HasteRating",
    ["haste rating"]          = "HasteRating",
    ["spell haste"]           = "HasteRating",
    ["attack speed"]          = "HasteRating",
    ["casting speed"]         = "HasteRating",
    ["attack and casting speed"] = "HasteRating",
    ["melee and ranged attack speed"] = "HasteRating",
    ["expertise"]             = "ExpertiseRating",
    ["expertise rating"]      = "ExpertiseRating",
    ["armor penetration"]     = "ArmorPenetration",
    ["spell penetration"]     = "SpellPenetration",
    ["spell piercing"]        = "SpellPenetration",
    ["fire resistance"]       = "FireResist",
    ["frost resistance"]      = "FrostResist",
    ["nature resistance"]     = "NatureResist",
    ["shadow resistance"]     = "ShadowResist",
    ["arcane resistance"]     = "ArcaneResist",
    ["all resistances"]       = "AllResist",
    ["to all resistances"]    = "AllResist",
    ["fire spell damage"]     = "FireSpellDamage",
    ["frost spell damage"]    = "FrostSpellDamage",
    ["arcane spell damage"]   = "ArcaneSpellDamage",
    ["shadow spell damage"]   = "ShadowSpellDamage",
    ["nature spell damage"]   = "NatureSpellDamage",
    ["holy spell damage"]     = "HolySpellDamage",
    ["mastery"]               = "MasteryRating",
    ["mastery rating"]        = "MasteryRating",
    ["versatility"]           = "Versatility",
    ["leech"]                 = "Leech",
    ["avoidance"]             = "Avoidance",
    ["speed"]                 = "Speed",
    ["movement speed"]        = "Speed",
    ["resilience"]            = "Resilience",
    ["resilience rating"]     = "Resilience",
    ["pvp resilience"]        = "Resilience",
    ["pvp power"]             = "PvpPower",
    ["spell crit rating"]     = "CritRating",
    ["spell critical strike rating"] = "CritRating",
    ["spell hit rating"]      = "HitRating",
    ["spell haste rating"]    = "HasteRating",
    ["shield block rating"]   = "BlockRating",
}

local GLOBAL_STAT_NAMES = {
    { "ITEM_MOD_STRENGTH_SHORT",                 "Strength" },
    { "ITEM_MOD_AGILITY_SHORT",                  "Agility" },
    { "ITEM_MOD_STAMINA_SHORT",                  "Stamina" },
    { "ITEM_MOD_INTELLECT_SHORT",                "Intellect" },
    { "ITEM_MOD_SPIRIT_SHORT",                   "Spirit" },
    { "ITEM_MOD_HEALTH_SHORT",                   "Health" },
    { "ITEM_MOD_MANA_SHORT",                     "Mana" },
    { "ITEM_MOD_ATTACK_POWER_SHORT",             "Ap" },
    { "ITEM_MOD_RANGED_ATTACK_POWER_SHORT",      "Rap" },
    { "ITEM_MOD_FERAL_ATTACK_POWER_SHORT",       "FeralAp" },
    { "ITEM_MOD_SPELL_POWER_SHORT",              "SpellDamage" },
    { "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT",        "SpellDamage" },
    { "ITEM_MOD_SPELL_HEALING_DONE_SHORT",       "Healing" },
    { "ITEM_MOD_MANA_REGENERATION_SHORT",        "Mp5" },
    { "ITEM_MOD_POWER_REGEN0_SHORT",             "Mp5" },
    { "ITEM_MOD_HEALTH_REGENERATION_SHORT",      "Hp5" },
    { "ITEM_MOD_CRIT_RATING_SHORT",              "CritRating" },
    { "ITEM_MOD_CRIT_MELEE_RATING_SHORT",        "CritRating" },
    { "ITEM_MOD_CRIT_RANGED_RATING_SHORT",       "CritRating" },
    { "ITEM_MOD_CRIT_SPELL_RATING_SHORT",        "CritRating" },
    { "ITEM_MOD_HIT_RATING_SHORT",               "HitRating" },
    { "ITEM_MOD_HIT_MELEE_RATING_SHORT",         "HitRating" },
    { "ITEM_MOD_HIT_RANGED_RATING_SHORT",        "HitRating" },
    { "ITEM_MOD_HIT_SPELL_RATING_SHORT",         "HitRating" },
    { "ITEM_MOD_HASTE_RATING_SHORT",             "HasteRating" },
    { "ITEM_MOD_HASTE_MELEE_RATING_SHORT",       "HasteRating" },
    { "ITEM_MOD_HASTE_RANGED_RATING_SHORT",      "HasteRating" },
    { "ITEM_MOD_HASTE_SPELL_RATING_SHORT",       "HasteRating" },
    { "ITEM_MOD_EXPERTISE_RATING_SHORT",         "ExpertiseRating" },
    { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT",     "DefenseRating" },
    { "ITEM_MOD_DODGE_RATING_SHORT",             "DodgeRating" },
    { "ITEM_MOD_PARRY_RATING_SHORT",             "ParryRating" },
    { "ITEM_MOD_BLOCK_RATING_SHORT",             "BlockRating" },
    { "ITEM_MOD_BLOCK_VALUE_SHORT",              "BlockValue" },
    { "ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT", "ArmorPenetration" },
    { "ITEM_MOD_SPELL_PENETRATION_SHORT",        "SpellPenetration" },
    { "ITEM_MOD_MASTERY_RATING_SHORT",           "MasteryRating" },
    { "STAT_MASTERY",                            "MasteryRating" },
    { "ITEM_MOD_VERSATILITY",                    "Versatility" },
    { "STAT_VERSATILITY",                        "Versatility" },
    { "ITEM_MOD_CR_LIFESTEAL_SHORT",             "Leech" },
    { "STAT_LIFESTEAL",                          "Leech" },
    { "ITEM_MOD_CR_AVOIDANCE_SHORT",             "Avoidance" },
    { "STAT_AVOIDANCE",                          "Avoidance" },
    { "ITEM_MOD_CR_SPEED_SHORT",                 "Speed" },
    { "STAT_SPEED",                              "Speed" },
    { "ITEM_MOD_RESILIENCE_RATING_SHORT",        "Resilience" },
    { "ITEM_MOD_PVP_POWER_SHORT",                "PvpPower" },
    { "STAT_STRENGTH",                           "Strength" },
    { "STAT_AGILITY",                            "Agility" },
    { "STAT_STAMINA",                            "Stamina" },
    { "STAT_INTELLECT",                          "Intellect" },
    { "STAT_SPIRIT",                             "Spirit" },
    { "ARMOR",                                   "Armor" },
    { "HEALTH",                                  "Health" },
    { "MANA",                                    "Mana" },
    { "RESISTANCE0_NAME",                        "Armor" },
    { "RESISTANCE1_NAME",                        "HolyResist" },
    { "RESISTANCE2_NAME",                        "FireResist" },
    { "RESISTANCE3_NAME",                        "NatureResist" },
    { "RESISTANCE4_NAME",                        "FrostResist" },
    { "RESISTANCE5_NAME",                        "ShadowResist" },
    { "RESISTANCE6_NAME",                        "ArcaneResist" },
    { "ITEM_RESIST_ALL",                         "AllResist" },
}
for _, pair in ipairs(GLOBAL_STAT_NAMES) do
    local g = _G[pair[1]]
    if type(g) == "string" and g ~= "" then
        local low = g:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if not STAT_NAME_MAP[low] then
            STAT_NAME_MAP[low] = pair[2]
        end
    end
end

local PAT_SPEED = formatToPattern(rawget(_G, "WEAPON_SPEED"), false)
    or (rawget(_G, "SPEED") and formatToPattern(rawget(_G, "SPEED") .. " %.2f", false))
local PAT_DPS = formatToPattern(rawget(_G, "DPS_TEMPLATE"), true)
local PAT_ARMOR = formatToPattern(rawget(_G, "ARMOR_TEMPLATE"), true)
local PAT_BLOCK = formatToPattern(rawget(_G, "SHIELD_BLOCK_TEMPLATE"), true)
local PAT_SET_BONUS = formatToPattern(rawget(_G, "ITEM_SET_BONUS_GRAY"), true)
local PAT_CD_HOUR = formatToPattern(rawget(_G, "ITEM_COOLDOWN_TIME_HOUR"), false)
local PAT_CD_MIN = formatToPattern(rawget(_G, "ITEM_COOLDOWN_TIME_MIN"), false)
local PAT_CD_SEC = formatToPattern(rawget(_G, "ITEM_COOLDOWN_TIME_SEC"), false)

local function buildTriggerList(globalVal, englishFallback)
    local out = {}
    local seen = {}
    local function add(s)
        if type(s) ~= "string" or s == "" then return end
        local clean = s:gsub("%s+$", ""):gsub("[:：]$", ""):gsub("%s+$", "")
        if clean ~= "" and not seen[clean] then
            seen[clean] = true
            local low = clean:lower()
            table_insert(out, { lower = low, len = #low })
        end
    end
    add(globalVal)
    add(englishFallback)
    return out
end

local TRIGGERS_USE = buildTriggerList(rawget(_G, "ITEM_SPELL_TRIGGER_ONUSE"), "Use")
local TRIGGERS_EQUIP = buildTriggerList(rawget(_G, "ITEM_SPELL_TRIGGER_ONEQUIP"), "Equip")
local TRIGGERS_COH = buildTriggerList(rawget(_G, "ITEM_SPELL_TRIGGER_ONPROC"), "Chance on hit")

local function matchTriggerPrefix(line, triggers)
    if type(line) ~= "string" or line == "" then return nil end
    local low = line:lower()
    for i = 1, #triggers do
        local trig = triggers[i]
        local n = trig.len
        if low:sub(1, n) == trig.lower then
            local rest = line:sub(n + 1)
            local colonBody = rest:match("^%s*:%s*(.+)$") or rest:match("^%s*：%s*(.+)$")
            if colonBody then
                return colonBody
            end
        end
    end
    return nil
end

local function lookupStatName(raw)
    if not raw then return nil end
    local k = raw:lower():gsub("^your%s+", ""):gsub("^to%s+", ""):gsub("%.$", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return STAT_NAME_MAP[k]
end

local function parseDurationSeconds(text)
    if not text then return nil end
    local minVal = text:match("for (%d+%.?%d*) [Mm]in")
    if minVal then return tonumber(minVal) * 60 end
    local secVal = text:match("for (%d+%.?%d*) [Ss]ec")
    if secVal then return tonumber(secVal) end
    local overMin = text:match("over (%d+%.?%d*) [Mm]in")
    if overMin then return tonumber(overMin) * 60 end
    local overSec = text:match("over (%d+%.?%d*) [Ss]ec")
    if overSec then return tonumber(overSec) end
    return nil
end

local function parseCooldownSeconds(text)
    if not text then return nil end
    if PAT_CD_HOUR then
        local gh = text:match(PAT_CD_HOUR)
        if gh then
            local n = parseNumber(gh)
            if n then return n * 3600 end
        end
    end
    if PAT_CD_MIN then
        local gm = text:match(PAT_CD_MIN)
        if gm then
            local n = parseNumber(gm)
            if n then return n * 60 end
        end
    end
    if PAT_CD_SEC then
        local gs = text:match(PAT_CD_SEC)
        if gs then
            local n = parseNumber(gs)
            if n then return n end
        end
    end
    local cdClause = text:match("(%d+%.?%d*%s*[%a]+%s*[Cc]ooldown)")
    local target = cdClause or text
    if not cdClause and (text:find("for%s+%d") or text:find("every%s+%d") or text:find("over%s+%d")) then
        return nil
    end
    local h = target:match("(%d+%.?%d*)%s*[Hh]r") or target:match("(%d+%.?%d*)%s*[Hh]our")
    if h then return tonumber(h) * 3600 end
    local m = target:match("(%d+%.?%d*)%s*[Mm]in")
    if m then return tonumber(m) * 60 end
    local s = target:match("(%d+%.?%d*)%s*[Ss]ec")
    if s then return tonumber(s) end
    return nil
end

-- Extract stat pairs inside buff text, e.g. "Attack Power by 200" or "75 Strength and 9 health per 5 sec."
local function extractStatsFromPhrase(phrase)
    local stats = {}
    local found = false
    if not phrase then return stats, false end

    -- Strip trailing duration/cooldown clauses before splitting
    local body = phrase:gsub("[\r\n]+", ", ")
    body = body:gsub("%s*[%(%[]?%d+%s*[MmSs][ie][nc]%s*[Cc]ooldown[%)]?", "")
    body = body:gsub("%s*for%s+%d+%.?%d*%s*[SsMm][ei][cn][^%.]*%.?$", "")
    body = body:gsub("%s*lasting%s+%d+%.?%d*%s*[SsMm][ei][cn][^%.]*%.?$", "")
    body = body:gsub("%.$", "")

    -- Special multi-stat wording: "spell damage and healing by up to 175" / "damage and healing done by magical spells and effects by up to 175"
    local spHeal = body:match("damage and healing[^%d]*(%d[%d,%.]*)")
        or body:match("spell damage and healing[^%d]*(%d[%d,%.]*)")
    if spHeal then
        local v = parseNumber(spHeal)
        if v then
            addStat(stats, "SpellDamage", v)
            addStat(stats, "Healing", v)
            return stats, true
        end
    end

    local healOnly = body:match("healing done[^%d]*(%d[%d,%.]*)")
    if healOnly then
        local v = parseNumber(healOnly)
        if v then
            addStat(stats, "Healing", v)
            return stats, true
        end
    end

    -- Split compound clauses by " and " or ", "
    local parts = {}
    for seg in (body .. ","):gmatch("([^,]+),") do
        for sub in (seg .. " and "):gmatch("(.-)%s+and%s+") do
            sub = cleanText(sub):gsub("%.$", "")
            if sub ~= "" then table.insert(parts, sub) end
        end
    end

    for _, part in ipairs(parts) do
        -- e.g. "Restores 9 health per 5 sec" / "9 health per 5 sec"
        local hp5 = part:match("(%d[%d,%.]*)%s+[Hh]ealth%s+per%s+5") or part:match("(%d[%d,%.]*)%s+[Hh]ealth%s+every%s+5")
        if hp5 then
            addStat(stats, "Hp5", parseNumber(hp5))
            found = true
        else
            local mp5 = part:match("(%d[%d,%.]*)%s+[Mm]ana%s+per%s+5") or part:match("(%d[%d,%.]*)%s+[Mm]ana%s+every%s+5")
            if mp5 then
                addStat(stats, "Mp5", parseNumber(mp5))
                found = true
            else
                -- Pattern A: "<stat> by [up to ]<num>[%]"
                local nameA, numA = part:match("([%a%s]+)%s+by%s+up%s+to%s+(%d[%d,%.]*)%%?")
                if not nameA then
                    nameA, numA = part:match("([%a%s]+)%s+by%s+(%d[%d,%.]*)%%?")
                end
                if nameA and numA then
                    local key = lookupStatName(nameA)
                    -- Handle "Increases <something> Attack Power by 200" -> trailing words
                    if not key then
                        local tail = nameA:match("(%a+%s+%a+%s*%a*)$")
                        key = lookupStatName(tail) or lookupStatName(nameA:match("(%a+%s+%a+)$")) or lookupStatName(nameA:match("(%a+)$"))
                    end
                    if key then
                        addStat(stats, key, parseNumber(numA))
                        found = true
                    end
                end

                if not found or not (nameA and numA) then
                    -- Pattern B: "[+<num>[%]] <stat>" (e.g. "75 Strength", "+200 Attack Power")
                    local numB, nameB = part:match("%+?(%d[%d,%.]*)%%?%s+([%a%s]+)$")
                    if numB and nameB then
                        local key = lookupStatName(nameB)
                        if key then
                            addStat(stats, key, parseNumber(numB))
                            found = true
                        end
                    else
                        -- Pattern C: "<stat> +<num>[%]" (e.g. "Defense +48")
                        local nameC, numC = part:match("^([%a%s]+)%s+%+(%d[%d,%.]*)%%?$")
                        if nameC and numC then
                            local key = lookupStatName(nameC)
                            if key then
                                addStat(stats, key, parseNumber(numC))
                                found = true
                            end
                        end
                    end
                end
            end
        end
    end

    return stats, found
end

local NON_COMBAT_PROFESSIONS = {
    fishing = true,
    herbalism = true,
    mining = true,
    skinning = true,
    alchemy = true,
    blacksmithing = true,
    enchanting = true,
    engineering = true,
    leatherworking = true,
    tailoring = true,
    cooking = true,
    ["first aid"] = true,
    lockpicking = true,
    jewelcrafting = true,
    inscription = true,
    archaeology = true,
}

local function isIgnoredNonCombatEquip(body)
    if not body then return false end
    local low = body:lower():gsub("%.$", "")
    if low:find("reputation gains") or low:find("champion the causes of") then
        return true
    end
    local prof = low:match("^increased%s+([%a%s]-)%s*%+%d+$")
        or low:match("^([%a%s]-)%s*%+%d+$")
        or low:match("^%+%d+%s+([%a%s]-)%s*skill$")
        or low:match("^%+%d+%s+([%a%s]-)$")
        or low:match("^increases%s+your%s+([%a%s]-)%s+skill%s+by%s+%d+$")
        or low:match("^increases%s+([%a%s]-)%s+skill%s+by%s+%d+$")
        or low:match("^increases%s+([%a%s]-)%s+by%s+%d+$")
    if prof then
        prof = prof:gsub("^%s+", ""):gsub("%s+$", "")
        if NON_COMBAT_PROFESSIONS[prof] then
            return true
        end
    end
    return false
end

-- Utility / non-gear-value effects (stealth, teleports, utility casts): recognized but intentionally not scored.
local UTILITY_EFFECT_KEYWORDS = {
    "stealth", "sneak", "invisib", "teleport", "water breathing", "underwater", "swim",
    "feign", "protective enchantments", "cast instantly", "disguise", "transform",
    "can only be used", "summons", "unlock", "teaches",
    "deceive", "look-alike", "alternates your attack speed", "static electricity",
    "silences", "disarm", "stuns target", "punctures target's armor",
    "reduces the hit chance of", "reduces the duration of all poison",
    "spell damage received is reduced", "threat generated by", "movement speed",
    "dispels a magic effect", "reduces an enemy's armor", "when you kill a",
    "call forth", "open a difficult lock", "negates the next knockback",
    "lowers the attack power of the target",
}

local function isUtilityEffectText(body)
    if not body then return false end
    local low = body:lower()
    for i = 1, #UTILITY_EFFECT_KEYWORDS do
        if low:find(UTILITY_EFFECT_KEYWORDS[i], 1, true) then
            return true
        end
    end
    return false
end

-- Static "chance to ..." stat lines (hit/crit/dodge/parry/block) are NOT procs.
local STATIC_CHANCE_PHRASES = {
    "chance to hit", "chance to get a critical", "chance to dodge", "chance to parry",
    "chance to block", "chance to resist", "critical strike chance", "spell critical chance",
}

local function looksLikeProcText(low)
    if low:find("chance") then
        local isStatic = false
        for i = 1, #STATIC_CHANCE_PHRASES do
            if low:find(STATIC_CHANCE_PHRASES[i], 1, true) then
                isStatic = true
                break
            end
        end
        if not isStatic or low:find("%d%%%s+chance") then
            return true
        end
    end
    return low:find("when struck") or low:find("extra attack")
        or low:find("additional attack") or low:find("steals? %d") or low:find("striking")
        or (low:find("damage") and (low:find("inflicts") or low:find("inflicting") or low:find("causing") or low:find("causes") or low:find("deals") or low:find("dealing"))
            and not low:find("by up to") and not low:find("melee attacks") and not low:find("weapon attack"))
end

-- Parse a plain non-Equip/Use stat line, e.g. "+15 Strength", "+12 Fire Resistance", "Restores 4 mana per 5 sec."
local function parsePlainStatLine(line, stats)
    -- "Stamina +16 and Armor +100"
    local s1, a1 = line:match("^Stamina %+(%d[%d,]*) and Armor %+(%d[%d,]*)$")
    if s1 and a1 then
        addStat(stats, "Stamina", parseNumber(s1))
        addStat(stats, "Armor", parseNumber(a1))
        return true
    end

    -- "Restores +4 mana per 5 sec." / "Restores 4 mana per 5 sec."
    local mp5 = line:match("^[Rr]estores %+?(%d[%d,%.]*) [Mm]ana per 5 sec")
    if mp5 then
        addStat(stats, "Mp5", parseNumber(mp5))
        return true
    end
    local hp5 = line:match("^[Rr]estores %+?(%d[%d,%.]*) [Hh]ealth per 5 sec")
    if hp5 then
        addStat(stats, "Hp5", parseNumber(hp5))
        return true
    end

    -- "+X <Stat>" or "-X <Stat>"
    local sign, num, rest = line:match("^([%+%-]?)(%d[%d,%.]*)%%?%s+(.+)$")
    if num and rest then
        local v = parseNumber(num)
        if v then
            if sign == "-" then v = -v end
            local cleaned = rest:gsub("%.$", "")
            local key = lookupStatName(cleaned)
            if key then
                addStat(stats, key, v)
                return true
            end
        end
    end

    -- "<Stat> +X" or "<Stat> -X" (used in koKR, zhCN, etc.)
    local rest2, sign2, num2 = line:match("^(.-)%s*([%+%-])(%d[%d,%.]*)%%?$")
    if num2 and rest2 and rest2 ~= "" and not rest2:find("%d") then
        local v = parseNumber(num2)
        if v then
            if sign2 == "-" then v = -v end
            local key = lookupStatName(rest2)
            if key then
                addStat(stats, key, v)
                return true
            end
        end
    end

    if isIgnoredNonCombatEquip(line) then
        return true
    end

    return false
end

local function parseSpellSpecificEquip(body, effects)
    if not body or not effects then return false end
    local low = body:lower():gsub("%.$", "")

    -- 1. Cost reduction: "Reduces the [base] mana/energy/rage cost of <spell> by X[%]"
    local resource, spell, amt = low:match("reduces?%s+the%s+base%s+(%a+)%s+cost%s+of%s+(.-)%s+by%s+(%d[%d,%.]*)")
    if not amt then
        resource, spell, amt = low:match("reduces?%s+the%s+(%a+)%s+cost%s+of%s+(.-)%s+by%s+(%d[%d,%.]*)")
    end
    if not amt then
        spell, amt = low:match("reduces?%s+the%s+cost%s+of%s+(.-)%s+by%s+(%d[%d,%.]*)")
        if amt then resource = "mana" end
    end
    if amt and (resource == "mana" or resource == "energy" or resource == "rage") then
        local isPct = low:find("by%s+%d[%d,%.]*%%") ~= nil
        table.insert(effects, {
            kind = "equip_cost_reduction",
            resource = resource,
            spell = spell,
            amount = parseNumber(amt) or 0,
            isPercent = isPct,
            rawText = "Equip: " .. body,
        })
        return true
    end

    -- 2. Spell-specific crit chance bonus
    local cSpell, cAmt = low:match("increases?%s+the%s+critical%s+strike%s+chance%s+of%s+(.-)%s+by%s+(%d[%d,%.]*)%%")
    if cSpell and cAmt then
        table.insert(effects, {
            kind = "equip_spell_bonus",
            subkind = "crit",
            spell = cSpell,
            amount = parseNumber(cAmt) or 0,
            isPercent = true,
            rawText = "Equip: " .. body,
        })
        return true
    end

    -- 3. Spell-specific Attack Power bonus
    local apSpell, apAmt = low:match("increases?%s+the%s+attack%s+power%s+bonus%s+of%s+(.-)%s+by%s+(%d[%d,%.]*)")
    if apSpell and apAmt then
        table.insert(effects, {
            kind = "equip_spell_bonus",
            subkind = "ap",
            spell = apSpell,
            amount = parseNumber(apAmt) or 0,
            isPercent = false,
            rawText = "Equip: " .. body,
        })
        return true
    end

    -- 4. Spell-specific healing bonus
    local hSpell, hAmt = low:match("increases?%s+the%s+healing%s+done%s+by%s+(.-)%s+by%s+up%s+to%s+(%d[%d,%.]*)")
    if not hSpell then hSpell, hAmt = low:match("increases?%s+the%s+healing%s+done%s+by%s+(.-)%s+by%s+(%d[%d,%.]*)") end
    if not hSpell then hSpell, hAmt = low:match("increases?%s+healing%s+done%s+by%s+(.-)%s+by%s+up%s+to%s+(%d[%d,%.]*)") end
    if not hSpell then hSpell, hAmt = low:match("increases?%s+healing%s+done%s+by%s+(.-)%s+by%s+(%d[%d,%.]*)") end
    if hSpell and hAmt then
        local isPct = low:find("by%s+up%s+to%s+%d[%d,%.]*%%") ~= nil or low:find("by%s+%d[%d,%.]*%%") ~= nil
        table.insert(effects, {
            kind = "equip_spell_bonus",
            subkind = "healing",
            spell = hSpell,
            amount = parseNumber(hAmt) or 0,
            isPercent = isPct,
            rawText = "Equip: " .. body,
        })
        return true
    end

    -- 5. Spell-specific damage bonus
    local dSpell, dAmt = low:match("increases?%s+the%s+damage%s+dealt%s+by%s+(.-)%s+by%s+up%s+to%s+(%d[%d,%.]*)")
    if not dSpell then dSpell, dAmt = low:match("increases?%s+the%s+damage%s+dealt%s+by%s+(.-)%s+by%s+(%d[%d,%.]*)") end
    if not dSpell then dSpell, dAmt = low:match("increases?%s+the%s+damage%s+of%s+(.-)%s+by%s+up%s+to%s+(%d[%d,%.]*)") end
    if not dSpell then dSpell, dAmt = low:match("increases?%s+the%s+damage%s+of%s+(.-)%s+by%s+(%d[%d,%.]*)") end
    if not dSpell then dSpell, dAmt = low:match("increases?%s+damage%s+dealt%s+by%s+(.-)%s+by%s+up%s+to%s+(%d[%d,%.]*)") end
    if not dSpell then dSpell, dAmt = low:match("increases?%s+damage%s+dealt%s+by%s+(.-)%s+by%s+(%d[%d,%.]*)") end
    if dSpell and dAmt then
        local isPct = low:find("by%s+up%s+to%s+%d[%d,%.]*%%") ~= nil or low:find("by%s+%d[%d,%.]*%%") ~= nil
        table.insert(effects, {
            kind = "equip_spell_bonus",
            subkind = "damage",
            spell = dSpell,
            amount = parseNumber(dAmt) or 0,
            isPercent = isPct,
            rawText = "Equip: " .. body,
        })
        return true
    end

    -- 6. Spell duration bonus ("Increases the duration of <spell> by X sec")
    local durSpell, durAmt = low:match("increases?%s+the%s+duration%s+of%s+(.-)%s+by%s+(%d+%.?%d*)%s*sec")
    if durSpell and durAmt then
        table.insert(effects, {
            kind = "equip_spell_bonus",
            subkind = "duration",
            spell = durSpell,
            amount = tonumber(durAmt) or 0,
            isPercent = false,
            rawText = "Equip: " .. body,
        })
        return true
    end

    return false
end

-- Parse static "Equip: ..." stat lines (including Forever custom formats)
local function parseEquipStatLine(body, stats, effects, classFile)
    local text = body
    local conditionalMult = nil
    local conditionalExtra = nil
    local conditionalStat = nil

    -- Handle Forever zone / creature modifiers while preserving base stat scoring
    local basePart, extraPart = text:match("^(.-)%s+This effect is (%a+) in [^%.]- areas%.$")
    if basePart then
        text = basePart
        if extraPart == "tripled" then
            conditionalMult = 3
        elseif extraPart == "doubled" then
            conditionalMult = 2
        end
    end

    local b1, addVal, addDesc = text:match("^(.-)%s+Gain an additional (%d[%d,%.]*) ([^%.]+)%.$")
    if b1 then
        text = b1
        conditionalExtra = parseNumber(addVal)
        conditionalStat = addDesc
    end

    local b2, addVal2 = text:match("^(.-)%s+Grants an additional (%d[%d,%.]*) spell damage[^%.]*%.$")
    if b2 then
        text = b2
        conditionalExtra = parseNumber(addVal2)
        conditionalStat = "SpellDamage"
    end

    local b3 = text:match("^(.-),%s*doubled against [^%.]+%.$")
    if b3 then
        text = b3 .. "."
        conditionalMult = 2
    end

    local parsedAny = false
    local matchedStats = {}

    -- 1. Forever "+X Weapon Damage." on armor -> 0.33 MeleeDps + 0.33 RangedDps
    local wDmg = text:match("^%+(%d[%d,%.]*) Weapon Damage%.?$")
    if wDmg then
        local v = parseNumber(wDmg)
        addStat(matchedStats, "MeleeDps", v * 0.33)
        addStat(matchedStats, "RangedDps", v * 0.33)
        parsedAny = true
    end

    -- 2. Forever elemental melee damage: "Adds X fire damage to your melee attacks."
    if not parsedAny then
        local elemDmg = text:match("^[Aa]dds (%d[%d,%.]*) %a+ damage to your melee attacks%.?$")
            or text:match("^[Aa]dds (%d[%d,%.]*) %a+ damage to your weapon attack%.?$")
        if elemDmg then
            addStat(matchedStats, "MeleeDps", parseNumber(elemDmg) * 0.33)
            parsedAny = true
        end
    end

    -- 3. TBC dual healing + spell damage ("Increases healing done by up to X and damage done by up to Y ...")
    if not parsedAny then
        local hDual, dDual = text:match("^[Ii]ncreases healing done by up to (%d[%d,%.]*) and damage done by up to (%d[%d,%.]*)")
        if hDual and dDual then
            addStat(matchedStats, "Healing", parseNumber(hDual))
            addStat(matchedStats, "SpellDamage", parseNumber(dDual))
            parsedAny = true
        end
    end

    -- 3b. Unified WotLK/MoP+ Spell Power ("Increases [your] spell power by X.")
    if not parsedAny then
        local spPow = text:match("^[Ii]ncreases your spell power by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases spell power by (%d[%d,%.]*)%.?$")
        if spPow then
            local v = parseNumber(spPow)
            addStat(matchedStats, "SpellDamage", v)
            addStat(matchedStats, "Healing", v)
            parsedAny = true
        end
    end

    -- 3c. Spell damage & healing (including party-wide Forever auras)
    if not parsedAny then
        local spBoth = text:match("^[Ii]ncreases damage and healing done by magical spells and effects.- by up to (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases spell damage and healing by up to (%d[%d,%.]*)%.?$")
        if spBoth then
            local v = parseNumber(spBoth)
            addStat(matchedStats, "SpellDamage", v)
            addStat(matchedStats, "Healing", v)
            parsedAny = true
        end
    end

    -- 4. Healing only
    if not parsedAny then
        local heal = text:match("^[Ii]ncreases healing done by magical spells and effects.- by up to (%d[%d,%.]*)%.?$")
        if heal then
            addStat(matchedStats, "Healing", parseNumber(heal))
            parsedAny = true
        end
    end

    -- 5. School spell damage
    if not parsedAny then
        local school, dmg = text:match("^[Ii]ncreases damage done by (%a+) spells and effects by up to (%d[%d,%.]*)%.?$")
        if school and dmg then
            local key = school:sub(1, 1):upper() .. school:sub(2):lower() .. "SpellDamage"
            addStat(matchedStats, key, parseNumber(dmg))
            parsedAny = true
        end
    end

    -- 6. MP5 / HP5 (standard + Forever party auras)
    if not parsedAny then
        local mp5 = text:match("^[Rr]estores (%d[%d,%.]*) [Mm]ana per 5 sec")
            or text:match("^[Rr]estores (%d[%d,%.]*) [Mm]ana every 5 sec")
        if mp5 then
            addStat(matchedStats, "Mp5", parseNumber(mp5))
            parsedAny = true
        end
    end
    if not parsedAny then
        local hp5 = text:match("^[Rr]estores (%d[%d,%.]*) [Hh]ealth per 5 sec")
            or text:match("^[Cc]ause party members within %d+ yds? to regenerate (%d[%d,%.]*) [Hh]ealth every 5 sec")
        if hp5 then
            addStat(matchedStats, "Hp5", parseNumber(hp5))
            parsedAny = true
        end
    end

    -- 7. Split crit, TBC ratings & generic crit
    if not parsedAny then
        local physCrit = text:match("^[Ii]mproves your chance to get a [Cc]ritical [Ss]trike with [Mm]elee and [Rr]anged attacks by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]mproves your chance to get a [Cc]ritical [Ss]trike with melee attacks by (%d[%d,%.]*)%%%.?$")
        if physCrit then
            if not classFile or PHYSICAL_CRIT_CLASSES[classFile] then
                addStat(matchedStats, "CritRating", parseNumber(physCrit))
            end
            parsedAny = true
        end
    end
    if not parsedAny then
        local spellCrit = text:match("^[Ii]mproves your chance to get a [Cc]ritical [Ss]trike with [Ss]pells by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]ncreases the spell critical chance of all party members within %d+ yards? by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]mproves [Ss]pell critical strike rating by (%d[%d,%.]*)%.?$")
        if spellCrit then
            if not classFile or SPELL_CRIT_CLASSES[classFile] then
                addStat(matchedStats, "CritRating", parseNumber(spellCrit))
            end
            parsedAny = true
        end
    end
    if not parsedAny then
        local genCrit = text:match("^[Ii]mproves your chance to get a [Cc]ritical [Ss]trike by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]ncreases your critical strike rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]mproves critical strike rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]mproves your critical strike rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases critical strike chance by (%d[%d,%.]*)%%%.?$")
        if genCrit then
            addStat(matchedStats, "CritRating", parseNumber(genCrit))
            parsedAny = true
        end
    end

    -- 8. Hit (generic, spell, ranged, TBC ratings)
    if not parsedAny then
        local rangedHit = text:match("^[Ii]mproves your chance to hit with ranged weapons by (%d[%d,%.]*)%%%.?$")
        if rangedHit then
            if not classFile or classFile == "HUNTER" then
                addStat(matchedStats, "HitRating", parseNumber(rangedHit))
            end
            parsedAny = true
        end
    end
    if not parsedAny then
        local spellHit = text:match("^[Ii]mproves your chance to hit with spells by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]mproves [Ss]pell hit rating by (%d[%d,%.]*)%.?$")
        if spellHit then
            if not classFile or SPELL_CRIT_CLASSES[classFile] then
                addStat(matchedStats, "HitRating", parseNumber(spellHit))
            end
            parsedAny = true
        end
    end
    if not parsedAny then
        local genHit = text:match("^[Ii]mproves your chance to hit by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]ncreases your hit rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]mproves hit rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]mproves your hit rating by (%d[%d,%.]*)%.?$")
        if genHit then
            addStat(matchedStats, "HitRating", parseNumber(genHit))
            parsedAny = true
        end
    end

    -- 9. Haste / Expertise / ArmorPen / SpellPen
    if not parsedAny then
        local haste = text:match("^[Ii]ncreases your attack and casting speed by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]ncreases your? [Aa]ttack [Ss]peed by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]ncreases your haste rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]mproves haste rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]mproves your haste rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]mproves [Ss]pell haste rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases haste by (%d[%d,%.]*)%%%.?$")
        if haste then
            addStat(matchedStats, "HasteRating", parseNumber(haste))
            parsedAny = true
        end
    end
    if not parsedAny then
        local exp = text:match("^[Ii]ncreases expertise rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases your expertise rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]mproves your? expertise rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases your expertise by (%d[%d,%.]*)%%?%.?$")
            or text:match("^[Rr]educes chance to be [Dd]odged or [Pp]arried by (%d[%d,%.]*)%%%.?$")
        if exp then
            addStat(matchedStats, "ExpertiseRating", parseNumber(exp))
            parsedAny = true
        end
    end
    if not parsedAny then
        local apen = text:match("^[Yy]our attacks ignore (%d[%d,%.]*) of your opponent's armor%.?$")
            or text:match("^[Ii]ncreases armor penetration rating by (%d[%d,%.]*)%.?$")
            or text:match("^%+(%d[%d,%.]*) Armor Penetration%.?$")
        if apen then
            addStat(matchedStats, "ArmorPenetration", parseNumber(apen))
            parsedAny = true
        end
    end
    if not parsedAny then
        local spen = text:match("^[Yy]our spells pierce (%d[%d,%.]*) Magical Resistances?%.?$")
            or text:match("^[Dd]ecreases the magical resistances of your spell targets by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases spell penetration by (%d[%d,%.]*)%.?$")
        if spen then
            addStat(matchedStats, "SpellPenetration", parseNumber(spen))
            parsedAny = true
        end
    end

    -- 10. AP / RAP / Feral AP / Block Value / Defense / Dodge / Parry / Block / Resilience / All Resistances
    if not parsedAny then
        local feralAp = text:match("^%+(%d[%d,%.]*) Attack Power in Cat, Bear")
            or text:match("^[Ii]ncreases attack power by (%d[%d,%.]*) in Cat, Bear")
        if feralAp then
            addStat(matchedStats, "FeralAp", parseNumber(feralAp))
            parsedAny = true
        end
    end
    if not parsedAny then
        local rap = text:match("^%+(%d[%d,%.]*) [Rr]anged Attack Power%.?$")
            or text:match("^[Ii]ncreases ranged attack power by (%d[%d,%.]*)%.?$")
        if rap then
            addStat(matchedStats, "Rap", parseNumber(rap))
            parsedAny = true
        end
    end
    if not parsedAny then
        local ap = text:match("^%+(%d[%d,%.]*) [Aa]ttack [Pp]ower%.?$")
            or text:match("^[Ii]ncreases [Aa]ttack [Pp]ower by (%d[%d,%.]*)%.?$")
        if ap then
            addStat(matchedStats, "Ap", parseNumber(ap))
            parsedAny = true
        end
    end
    if not parsedAny then
        local bv = text:match("^[Ii]ncreases the [Bb]lock [Vv]alue of your shield by (%d[%d,%.]*)%.?$")
            or text:match("^%+(%d[%d,%.]*) [Bb]lock [Vv]alue%.?$")
        if bv then
            addStat(matchedStats, "BlockValue", parseNumber(bv))
            parsedAny = true
        end
    end
    if not parsedAny then
        local blk = text:match("^[Ii]ncreases your chance to [Bb]lock attacks with a shield by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]ncreases your shield [Bb]lock [Rr]ating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases your? [Bb]lock [Rr]ating by (%d[%d,%.]*)%.?$")
        if blk then
            addStat(matchedStats, "BlockRating", parseNumber(blk))
            parsedAny = true
        end
    end
    if not parsedAny then
        local dodge = text:match("^[Ii]ncreases your chance to [Dd]odge an attack by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]ncreases your? [Dd]odge [Rr]ating by (%d[%d,%.]*)%.?$")
        if dodge then
            addStat(matchedStats, "DodgeRating", parseNumber(dodge))
            parsedAny = true
        end
    end
    if not parsedAny then
        local parry = text:match("^[Ii]ncreases your chance to [Pp]arry an attack by (%d[%d,%.]*)%%%.?$")
            or text:match("^[Ii]ncreases your? [Pp]arry [Rr]ating by (%d[%d,%.]*)%.?$")
        if parry then
            addStat(matchedStats, "ParryRating", parseNumber(parry))
            parsedAny = true
        end
    end
    if not parsedAny then
        local def = text:match("^[Ii]ncreases [Dd]efense [Rr]ating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases your [Dd]efense [Rr]ating by (%d[%d,%.]*)%.?$")
            or text:match("^[Dd]efense %+(%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases [Dd]efense by (%d[%d,%.]*)%.?$")
        if def then
            addStat(matchedStats, "DefenseRating", parseNumber(def))
            parsedAny = true
        end
    end
    if not parsedAny then
        local res = text:match("^[Ii]mproves your? resilience rating by (%d[%d,%.]*)%.?$")
            or text:match("^[Ii]ncreases your? resilience rating by (%d[%d,%.]*)%.?$")
        if res then
            addStat(matchedStats, "Resilience", parseNumber(res))
            parsedAny = true
        end
    end
    if not parsedAny then
        local allRes = text:match("^[Ii]ncreases all [Rr]esistances by (%d[%d,%.]*)%.?$")
        if allRes then
            addStat(matchedStats, "AllResist", parseNumber(allRes))
            parsedAny = true
        end
    end

    -- 10b. Conditional bonuses: "+9 Attack Power against Beasts." / "Increases damage done to <Creature> by magical spells and effects by up to X."
    if not parsedAny and effects then
        local cAmt, cStatName = text:match("^%+(%d[%d,%.]*) ([%a%s]-) against [%a%s,]+%.?$")
        if cAmt then
            local cKey = lookupStatName(cStatName)
            if cKey then
                table.insert(effects, {
                    kind = "conditional_stat",
                    rawText = body,
                    stats = { [cKey] = parseNumber(cAmt) },
                    isConditional = true,
                })
                return true
            end
        end
        local cSpell = text:match("^[Ii]ncreases damage done to [%a%s,]+ by magical spells and effects by up to (%d[%d,%.]*)%.?$")
        if cSpell then
            table.insert(effects, {
                kind = "conditional_stat",
                rawText = body,
                stats = { SpellDamage = parseNumber(cSpell) },
                isConditional = true,
            })
            return true
        end
    end

    -- 10c. "Increased Defense +1." and "Increased <Weapon Skill> +1." style lines
    if not parsedAny then
        local incName, incAmt = text:match("^[Ii]ncreased%s+([%a%s%-]-)%s*%+(%d[%d,%.]*)%.?$")
        if incName then
            local incKey = lookupStatName(incName)
            if incKey then
                addStat(matchedStats, incKey, parseNumber(incAmt))
                parsedAny = true
            else
                local lowSkill = incName:lower():gsub("^%s+", ""):gsub("%s+$", "")
                if lowSkill == "daggers" or lowSkill == "swords" or lowSkill == "two-handed swords"
                    or lowSkill == "axes" or lowSkill == "two-handed axes"
                    or lowSkill == "maces" or lowSkill == "two-handed maces"
                    or lowSkill == "polearms" or lowSkill == "staves" or lowSkill == "fist weapons"
                    or lowSkill == "bows" or lowSkill == "guns" or lowSkill == "crossbows"
                    or lowSkill == "thrown" or lowSkill == "feral combat" then
                    addStat(matchedStats, "ExpertiseRating", (parseNumber(incAmt) or 0) * 0.4)
                    parsedAny = true
                end
            end
        end
    end

    -- 11. Generic fallback for "Equip: +X Stat" or "Equip: Increases <Stat> by X"
    if not parsedAny then
        local exStats, exOk = extractStatsFromPhrase(text)
        if exOk then
            for k, v in pairs(exStats) do
                addStat(matchedStats, k, v)
            end
            parsedAny = true
        end
    end

    if not parsedAny then
        if isIgnoredNonCombatEquip(body) or isUtilityEffectText(body) then
            return true
        end
        if parseSpellSpecificEquip(body, effects) then
            return true
        end
        return false
    end

    for k, v in pairs(matchedStats) do
        addStat(stats, k, v)
    end

    -- Record conditional zone/creature bonus as a heuristic effect so users can tune conditionalUptime
    if conditionalMult and conditionalMult > 1 then
        local extraStats = {}
        for k, v in pairs(matchedStats) do
            extraStats[k] = v * (conditionalMult - 1)
        end
        table.insert(effects, {
            kind = "conditional_stat",
            rawText = body,
            stats = extraStats,
            isConditional = true,
            conditionalMult = conditionalMult,
        })
    elseif conditionalExtra and conditionalExtra > 0 then
        local condKey = lookupStatName(conditionalStat) or "SpellDamage"
        if conditionalStat and conditionalStat:lower():find("all resist") then condKey = "AllResist" end
        table.insert(effects, {
            kind = "conditional_stat",
            rawText = body,
            stats = { [condKey] = conditionalExtra },
            isConditional = true,
        })
    end

    return true
end

local function matchRestoreAmount(body, duration)
    local low = body:lower()
    local rMin, rMax, rType = low:match("restores%s+(%d[%d,]*)%s+to%s+(%d[%d,]*)%s+(%a+)")
    if rMin and (rType == "mana" or rType == "health") then
        rMin, rMax = parseNumber(rMin), parseNumber(rMax)
    else
        rMin, rType = low:match("restores%s+(%d[%d,]*)%s+(%a+)")
        if rMin and (rType == "mana" or rType == "health") then
            rMin = parseNumber(rMin)
            rMax = rMin
        else
            return nil, nil, nil
        end
    end

    local everySec = low:match("every%s+(%d+%.?%d*)%s*sec")
    if everySec and duration then
        local interval = tonumber(everySec)
        if interval and interval > 0 and duration >= interval then
            local ticks = math_max(1, math_floor((duration / interval) + 0.0001))
            rMin = rMin * ticks
            rMax = rMax * ticks
        end
    end

    return rMin, rMax, rType
end

-- Parse a Use: effect body + optional cooldown
local function parseUseEffect(body, cooldownSec, effects)
    local duration = parseDurationSeconds(body)
    local cd = cooldownSec or parseCooldownSeconds(body) or 120

    -- 1. Use stat buff (must have duration or stat boost wording)
    if duration or body:find("[Ii]ncreases") or body:find("[Gg]rants") or body:find("^%+") then
        local buffStats, ok = extractStatsFromPhrase(body)
        if ok then
            table.insert(effects, {
                kind = "use_stat",
                rawText = "Use: " .. body,
                stats = buffStats,
                duration = duration or 15,
                cooldown = cd,
            })
            return true
        end
    end

    -- 2. Use direct damage / DoT
    local dMin, dMax = body:match("(%d[%d,]*)%s+to%s+(%d[%d,]*)%s+[%a%s]*damage")
    if not dMin then
        dMin = body:match("[Ii]nflicts%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Dd]eals%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Tt]akes?%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Ss]uffers?%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Ii]nflicting%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Cc]ausing%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("for%s+(%d[%d,]*)%s+[%a%s]*damage")
        dMax = dMin
    end
    if dMin then
        table.insert(effects, {
            kind = "use_damage",
            rawText = "Use: " .. body,
            damageMin = parseNumber(dMin),
            damageMax = parseNumber(dMax or dMin),
            duration = duration,
            cooldown = cd,
        })
        return true
    end

    -- 3. Use absorb shield
    local abs = body:match("[Aa]bsorb[sing]*%s+up%s+to%s+(%d[%d,]*)%s+[%a%s]*damage")
        or body:match("[Aa]bsorb[sing]*%s+(%d[%d,]*)%s+[%a%s]*damage")
    if abs then
        table.insert(effects, {
            kind = "use_absorb",
            rawText = "Use: " .. body,
            absorb = parseNumber(abs),
            duration = duration or 20,
            cooldown = cd,
        })
        return true
    end

    -- 4. Use mana / health restore (instant or periodic "every X sec for Y sec")
    local rMin, rMax, rType = matchRestoreAmount(body, duration)
    if rMin and rType then
        local eff = {
            kind = (rType == "mana") and "use_mana" or "use_heal",
            rawText = "Use: " .. body,
            cooldown = cd,
        }
        if rType == "mana" then
            eff.manaMin = rMin
            eff.manaMax = rMax or rMin
        else
            eff.healMin = rMin
            eff.healMax = rMax or rMin
        end
        table.insert(effects, eff)
        return true
    end

    if isUtilityEffectText(body) then
        return true
    end

    return false
end

-- Parse a Chance on hit: or proc/reactive Equip: line
local function parseProcEffect(prefix, body, effects)
    local low = body:lower()
    local chancePct = body:match("(%d+%.?%d*)%%%s+[Cc]hance")
    local procChance = chancePct and (tonumber(chancePct) / 100) or nil
    local duration = parseDurationSeconds(body)
    local stacks = tonumber(body:match("stacking up to (%d+)") or body:match("stacks up to (%d+)"))

    -- 1. Extra attack proc ("gain 1 extra attack" / "additional attack")
    if low:find("extra attack") or low:find("additional attack") then
        local count = tonumber(body:match("(%d+)%s+extra") or body:match("(%d+)%s+additional")) or 1
        table_insert(effects, {
            kind = "proc_extra_attack",
            rawText = prefix .. body,
            extraAttack = count,
            procChance = procChance,
        })
        return true
    end

    -- 2. Reactive thorns ("When struck ... inflicts/deals X damage")
    if low:find("when struck") or low:find("strikes you") or low:find("hits you") then
        local tMin, tMax = body:match("(%d[%d,]*)%s+to%s+(%d[%d,]*)%s+[%a%s]*damage")
        if not tMin then
            tMin = body:match("(%d[%d,]*)%s+[%a%s]*damage")
            tMax = tMin
        end
        if tMin then
            table_insert(effects, {
                kind = "proc_thorns",
                rawText = prefix .. body,
                thornsDmg = (parseNumber(tMin) + parseNumber(tMax or tMin)) / 2,
                procChance = procChance or 1.0,
            })
            return true
        end
    end

    -- 3. Stat proc (with or without explicit duration)
    if duration or body:find("[Ii]ncreases") or body:find("[Gg]rants") or body:find("[Gg]ain") or body:find("%+") then
        local procStats, ok = extractStatsFromPhrase(body)
        if ok then
            table_insert(effects, {
                kind = "proc_stat",
                rawText = prefix .. body,
                stats = procStats,
                duration = duration or 12,
                procChance = procChance,
                stacks = stacks,
            })
            return true
        end
    end

    -- 4. Direct damage / DoT / Absorb / Lifesteal proc
    local lifeSteal = body:match("[Ss]teals?%s+(%d[%d,]*)%s+life")
    if lifeSteal then
        local v = parseNumber(lifeSteal)
        table_insert(effects, {
            kind = "proc_lifesteal",
            rawText = prefix .. body,
            damageMin = v, damageMax = v,
            healMin = v, healMax = v,
            procChance = procChance,
        })
        return true
    end

    local matchedAny = false
    local dMin, dMax = body:match("(%d[%d,]*)%s+to%s+(%d[%d,]*)%s+[%a%s]*damage")
    if not dMin then
        dMin = body:match("for%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Ii]nflicts%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Dd]eals%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Dd]ealing%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Tt]akes?%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Ss]uffers?%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Ii]nflicting%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Cc]ausing%s+(%d[%d,]*)%s+[%a%s]*damage")
            or body:match("[Cc]auses%s+(%d[%d,]*)%s+[%a%s]*damage")
        dMax = dMin
        if dMin then
            local dotDmg = body:match("and an additional%s+(%d[%d,]*)%s+[%a%s]*damage")
            if dotDmg then
                local total = (parseNumber(dMin) or 0) + (parseNumber(dotDmg) or 0)
                dMin = tostring(total)
                dMax = dMin
            end
        end
    end
    if dMin then
        table_insert(effects, {
            kind = "proc_damage",
            rawText = prefix .. body,
            damageMin = parseNumber(dMin),
            damageMax = parseNumber(dMax or dMin),
            duration = duration,
            procChance = procChance,
        })
        matchedAny = true
    end

    local pAbs = body:match("[Aa]bsorb[sing]*%s+up%s+to%s+(%d[%d,]*)%s+[%a%s]*damage")
        or body:match("[Aa]bsorb[sing]*%s+(%d[%d,]*)%s+[%a%s]*damage")
    if pAbs then
        table_insert(effects, {
            kind = "proc_absorb",
            rawText = prefix .. body,
            absorb = parseNumber(pAbs),
            duration = duration,
            procChance = procChance,
        })
        matchedAny = true
    end
    if matchedAny then
        return true
    end

    -- 5. Heal / Mana proc
    local rMin, rMax, rType = matchRestoreAmount(body, duration)
    if not rMin then
        local hMin, hMax = body:match("[Hh]eals[^%d]*(%d[%d,]*)%s+to%s+(%d[%d,]*)")
        if not hMin then hMin = body:match("[Hh]eals[^%d]*(%d[%d,]*)"); hMax = hMin end
        if hMin then
            rMin, rMax, rType = parseNumber(hMin), parseNumber(hMax or hMin), "health"
        end
    end
    if rMin and rType then
        local eff = {
            kind = (rType == "mana") and "proc_mana" or "proc_heal",
            rawText = prefix .. body,
            procChance = procChance,
        }
        if rType == "mana" then
            eff.manaMin = rMin
            eff.manaMax = rMax or rMin
        else
            eff.healMin = rMin
            eff.healMax = rMax or rMin
        end
        table_insert(effects, eff)
        return true
    end

    -- 6. Unnumbered variable combat buff proc (e.g. Retail random-spirit / combat-capabilities procs)
    if low:find("combat capabilities")
        or (low:find("random") and (low:find("spirit") or low:find("blessing") or low:find("boon") or low:find("power"))) then
        table_insert(effects, {
            kind = "proc_generic_stat",
            rawText = prefix .. body,
            duration = duration or 20,
            procChance = procChance,
            lowChance = low:find("low chance") ~= nil,
        })
        return true
    end

    if isUtilityEffectText(body) then
        return true
    end

    return false
end

---Classify a single effect or stat string (reused for set bonus text).
---@param text string
---@param outStats table<string, number>
---@param outEffects OneGearEffect[]
---@param outUnparsed string[]
---@param classFile? string
function Parser.ParseEffectText(text, outStats, outEffects, outUnparsed, classFile)
    text = cleanText(text)
    if text == "" then return end

    local useBody = text:match("^Use:%s*(.+)$")
    if useBody then
        if not parseUseEffect(useBody, nil, outEffects) then
            table.insert(outUnparsed, text)
        end
        return
    end

    local cohBody = text:match("^Chance on hit:%s*(.+)$")
    if cohBody then
        if not parseProcEffect("Chance on hit: ", cohBody, outEffects) then
            table.insert(outUnparsed, text)
        end
        return
    end

    local equipBody = text:match("^Equip:%s*(.+)$") or text
    local low = equipBody:lower()
    local looksLikeProc = looksLikeProcText(low)

    if looksLikeProc then
        if not parseProcEffect("Equip: ", equipBody, outEffects) then
            table.insert(outUnparsed, text)
        end
        return
    end

    if not parseEquipStatLine(equipBody, outStats, outEffects, classFile) then
        if not parsePlainStatLine(equipBody, outStats) then
            table.insert(outUnparsed, text)
        end
    end
end

-- Extract clean left/right lines from either C_TooltipInfo data or a GameTooltip frame
local function collectLines(tooltipData, tooltipFrame)
    local out = {}
    if tooltipData and type(tooltipData.lines) == "table" then
        for _, line in ipairs(tooltipData.lines) do
            local lt = Compat.SafeText(line.leftText)
            local rt = Compat.SafeText(line.rightText)
            if lt or rt then
                table.insert(out, {
                    left = lt and cleanText(lt) or nil,
                    right = rt and cleanText(rt) or nil,
                })
            end
        end
        return out
    end

    if tooltipFrame and tooltipFrame.NumLines and tooltipFrame.GetName then
        local tName = tooltipFrame:GetName()
        local n = Compat.SafeNumber(tooltipFrame:NumLines()) or 0
        for i = 1, n do
            local lfs = _G[tName .. "TextLeft" .. i]
            local rfs = _G[tName .. "TextRight" .. i]
            local lt = lfs and Compat.SafeText(lfs:GetText())
            local rt = rfs and Compat.SafeText(rfs:GetText())
            if lt or rt then
                table.insert(out, {
                    left = lt and cleanText(lt) or nil,
                    right = rt and cleanText(rt) or nil,
                })
            end
        end
    end
    return out
end

local FOREVER_RATING_DIVISOR = {
    HitRating       = 10,
    CritRating      = 14,
    HasteRating     = 10,
    ExpertiseRating = 8,
    DodgeRating     = 12,
    ParryRating     = 14,
    BlockRating     = 5,
    DefenseRating   = 1.5,
}

-- Map C_Item.GetItemStats keys to canonical OneGear stat keys (fallback only)
local API_STAT_MAP = {
    ITEM_MOD_STRENGTH_SHORT               = "Strength",
    ITEM_MOD_AGILITY_SHORT                = "Agility",
    ITEM_MOD_STAMINA_SHORT                = "Stamina",
    ITEM_MOD_INTELLECT_SHORT              = "Intellect",
    ITEM_MOD_SPIRIT_SHORT                 = "Spirit",
    ITEM_MOD_HEALTH_SHORT                 = "Health",
    ITEM_MOD_MANA_SHORT                   = "Mana",
    ITEM_MOD_ATTACK_POWER_SHORT           = "Ap",
    ITEM_MOD_RANGED_ATTACK_POWER_SHORT    = "Rap",
    ITEM_MOD_FERAL_ATTACK_POWER_SHORT     = "FeralAp",
    ITEM_MOD_SPELL_POWER_SHORT              = "SpellDamage",
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT        = "SpellDamage",
    ITEM_MOD_SPELL_HEALING_DONE_SHORT       = "Healing",
    ITEM_MOD_MANA_REGENERATION_SHORT        = "Mp5",
    ITEM_MOD_POWER_REGEN0_SHORT             = "Mp5",
    ITEM_MOD_HEALTH_REGENERATION_SHORT      = "Hp5",
    ITEM_MOD_CRIT_RATING_SHORT              = "CritRating",
    ITEM_MOD_CRIT_MELEE_RATING_SHORT        = "CritRating",
    ITEM_MOD_CRIT_RANGED_RATING_SHORT       = "CritRating",
    ITEM_MOD_CRIT_SPELL_RATING_SHORT        = "CritRating",
    ITEM_MOD_HIT_RATING_SHORT               = "HitRating",
    ITEM_MOD_HIT_MELEE_RATING_SHORT         = "HitRating",
    ITEM_MOD_HIT_RANGED_RATING_SHORT        = "HitRating",
    ITEM_MOD_HIT_SPELL_RATING_SHORT         = "HitRating",
    ITEM_MOD_HASTE_RATING_SHORT             = "HasteRating",
    ITEM_MOD_HASTE_MELEE_RATING_SHORT       = "HasteRating",
    ITEM_MOD_HASTE_RANGED_RATING_SHORT      = "HasteRating",
    ITEM_MOD_HASTE_SPELL_RATING_SHORT       = "HasteRating",
    ITEM_MOD_EXPERTISE_RATING_SHORT       = "ExpertiseRating",
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT   = "DefenseRating",
    ITEM_MOD_DODGE_RATING_SHORT           = "DodgeRating",
    ITEM_MOD_PARRY_RATING_SHORT           = "ParryRating",
    ITEM_MOD_BLOCK_RATING_SHORT           = "BlockRating",
    ITEM_MOD_BLOCK_VALUE_SHORT            = "BlockValue",
    ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = "ArmorPenetration",
    ITEM_MOD_SPELL_PENETRATION_SHORT      = "SpellPenetration",
    ITEM_MOD_MASTERY_RATING_SHORT         = "MasteryRating",
    ITEM_MOD_VERSATILITY                  = "Versatility",
    ITEM_MOD_CR_LIFESTEAL_SHORT           = "Leech",
    ITEM_MOD_CR_AVOIDANCE_SHORT           = "Avoidance",
    ITEM_MOD_CR_SPEED_SHORT               = "Speed",
    ITEM_MOD_RESILIENCE_RATING_SHORT      = "Resilience",
    ITEM_MOD_PVP_POWER_SHORT              = "PvpPower",
    EMPTY_SOCKET_PRISMATIC                = "Socket",
    EMPTY_SOCKET_RED                      = "Socket",
    EMPTY_SOCKET_YELLOW                   = "Socket",
    EMPTY_SOCKET_BLUE                     = "Socket",
    EMPTY_SOCKET_META                     = "Socket",
    EMPTY_SOCKET_COGWHEEL                 = "Socket",
    EMPTY_SOCKET_HYDRAULIC                = "Socket",
    EMPTY_SOCKET_DOMINATION               = "Socket",
    RESISTANCE0_NAME                      = "Armor",
    RESISTANCE1_NAME                      = "HolyResist",
    RESISTANCE2_NAME                      = "FireResist",
    RESISTANCE3_NAME                      = "NatureResist",
    RESISTANCE4_NAME                      = "FrostResist",
    RESISTANCE5_NAME                      = "ShadowResist",
    RESISTANCE6_NAME                      = "ArcaneResist",
}

local RANGED_EQUIP_LOCS = {
    INVTYPE_RANGED = true,
    INVTYPE_RANGEDRIGHT = true,
    INVTYPE_THROWN = true,
}

---@param itemLink string
---@param tooltipData? table
---@param classFile? string
---@param tooltipFrame? table
---@return OneGearParsedItem?
function Parser.ParseItem(itemLink, tooltipData, classFile, tooltipFrame)
    if not itemLink then return nil end
    local itemID, _, _, invType, _, classID, subClassID = Compat.GetItemInfoInstant(itemLink)
    local name, _, quality, baseIlvl, reqLevel, _, _, _, equipLoc, _, _, _, _, _, _, setID = Compat.GetItemInfo(itemLink)
    equipLoc = equipLoc or invType or ""
    local detailedIlvl = Compat.GetDetailedItemLevelInfo(itemLink) or baseIlvl or 0

    if not tooltipData and not tooltipFrame then
        tooltipData = Compat.GetHyperlinkTooltipData(itemLink)
    end

    local lines = collectLines(tooltipData, tooltipFrame)
    local parsed = {
        itemID           = itemID,
        itemLink         = itemLink,
        name             = name,
        quality          = quality,
        itemLevel        = detailedIlvl,
        reqLevel         = reqLevel or 0,
        equipLoc         = equipLoc,
        classID          = classID,
        subClassID       = subClassID,
        setID            = setID,
        setName          = nil,
        setEquippedCount = 0,
        setTotalCount    = 0,
        baseStats        = {},
        weaponSpeed      = nil,
        minDmg           = nil,
        maxDmg           = nil,
        effects          = {},
        setBonuses       = {},
        unparsedEffects  = {},
        lineCount        = #lines,
        rawTextLower     = "",
    }

    local rawLowerParts = {}
    for _, l in ipairs(lines) do
        if l.left and l.left ~= "" then
            table_insert(rawLowerParts, l.left:lower())
        end
    end
    parsed.rawTextLower = table_concat(rawLowerParts, "\n")

    local isRanged = RANGED_EQUIP_LOCS[equipLoc] == true
    local skipNextCooldownLine = false

    for i = 1, #lines do
        if skipNextCooldownLine then
            skipNextCooldownLine = false
        else
            local line = lines[i]
            local left = line.left or ""
            local right = line.right or ""

            -- Right-column weapon speed
            local spd = (PAT_SPEED and right:match(PAT_SPEED)) or right:match("Speed (%d+[%.,]?%d*)")
            if spd then
                parsed.weaponSpeed = parseNumber(spd)
            end

            local handled = false

            -- 1. Weapon damage / DPS / Armor / Block
            if left ~= "" then
                local d1, d2 = left:match("^(%d[%d,%s]*)%s*%-%s*(%d[%d,%s]*)%s+.*Damage$")
                if not (d1 and d2) then
                    d1, d2 = left:match("^(%d[%d,%s]*)%s*%-%s*(%d[%d,%s]*)%s+[^%d]+$")
                end
                if d1 and d2 and not left:find("%(") and not left:find("/") then
                    parsed.minDmg = parseNumber(d1)
                    parsed.maxDmg = parseNumber(d2)
                    handled = true
                end

                if not handled then
                    local dps = (PAT_DPS and left:match(PAT_DPS)) or left:match("^%(([%d%,%.]+) damage per second%)$")
                    if dps then
                        local v = parseNumber(dps)
                        if v then
                            addStat(parsed.baseStats, isRanged and "RangedDps" or "MeleeDps", v)
                        end
                        handled = true
                    end
                end

                if not handled then
                    local armor = (PAT_ARMOR and left:match(PAT_ARMOR)) or left:match("^(%d[%d,%s]*) Armor$")
                    if armor then
                        addStat(parsed.baseStats, "Armor", parseNumber(armor))
                        handled = true
                    end
                end

                if not handled then
                    local blkVal = (PAT_BLOCK and left:match(PAT_BLOCK)) or left:match("^(%d[%d,%s]*) Block$")
                    if blkVal then
                        addStat(parsed.baseStats, "BlockValue", parseNumber(blkVal))
                        handled = true
                    end
                end
            end

            -- 2. Set header and set bonuses
            if not handled and left ~= "" then
                local sName, sCur, sTot = left:match("^(.-)%s*[%(（](%d+)/(%d+)[%)）]$")
                if sName and sCur and sTot and not left:match("^[%(（]") then
                    parsed.setName = sName
                    parsed.setEquippedCount = tonumber(sCur) or 0
                    parsed.setTotalCount = tonumber(sTot) or 0
                    handled = true
                end
            end

            if not handled and left ~= "" then
                local reqPieces, bonusText
                if PAT_SET_BONUS then
                    reqPieces, bonusText = left:match(PAT_SET_BONUS)
                end
                if not (reqPieces and bonusText) then
                    reqPieces, bonusText = left:match("^%((%d+)%) Set: (.+)$")
                end
                if reqPieces and bonusText then
                    local thr = parseNumber(reqPieces) or 0
                    local bStats, bEffects, bUnparsed = {}, {}, {}
                    Parser.ParseEffectText(bonusText, bStats, bEffects, bUnparsed, classFile)
                    table.insert(parsed.setBonuses, {
                        threshold = thr,
                        active = (parsed.setEquippedCount >= thr),
                        rawText = bonusText,
                        parsedStats = bStats,
                        parsedEffects = bEffects,
                        unparsed = bUnparsed,
                    })
                    handled = true
                end
            end

            -- 3. Plain stats ("+15 Strength", "Restores 4 mana per 5 sec.", etc.)
            if not handled and left ~= "" then
                if parsePlainStatLine(left, parsed.baseStats) then
                    handled = true
                end
            end

            -- 4. Use: lines (checking rightText and next line for cooldown)
            if not handled and left ~= "" then
                local useBody = matchTriggerPrefix(left, TRIGGERS_USE)
                if useBody then
                    local cd = parseCooldownSeconds(right) or parseCooldownSeconds(useBody)
                    if not cd and lines[i + 1] and lines[i + 1].left then
                        local nextL = lines[i + 1].left
                        cd = parseCooldownSeconds(nextL)
                        if cd then skipNextCooldownLine = true end
                    end
                    if not parseUseEffect(useBody, cd, parsed.effects) then
                        table.insert(parsed.unparsedEffects, left)
                    end
                    handled = true
                end
            end

            -- 5. Chance on hit: and Equip: procs/stats
            if not handled and left ~= "" then
                local cohBody = matchTriggerPrefix(left, TRIGGERS_COH)
                if cohBody then
                    if not parseProcEffect("Chance on hit: ", cohBody, parsed.effects) then
                        table.insert(parsed.unparsedEffects, left)
                    end
                    handled = true
                end
            end

            if not handled and left ~= "" then
                local eqBody = matchTriggerPrefix(left, TRIGGERS_EQUIP)
                if eqBody then
                    local low = eqBody:lower()
                    local looksLikeProc = looksLikeProcText(low)

                    if looksLikeProc then
                        if not parseProcEffect("Equip: ", eqBody, parsed.effects) then
                            table.insert(parsed.unparsedEffects, left)
                        end
                    else
                        if not parseEquipStatLine(eqBody, parsed.baseStats, parsed.effects, classFile) then
                            table.insert(parsed.unparsedEffects, left)
                        end
                    end
                    handled = true
                end
            end
        end
    end

    -- Fallback: compute weapon DPS from min/max/speed if tooltip omitted "(X damage per second)"
    local dpsKey = isRanged and "RangedDps" or "MeleeDps"
    if not parsed.baseStats[dpsKey] and parsed.minDmg and parsed.maxDmg and parsed.weaponSpeed and parsed.weaponSpeed > 0 then
        parsed.baseStats[dpsKey] = ((parsed.minDmg + parsed.maxDmg) / 2) / parsed.weaponSpeed
    end

    -- Supplement only missing stats from C_Item.GetItemStats (never overwrite parsed tooltip values)
    wipe(apiStatScratch)
    local apiStats = Compat.GetItemStats(itemLink, apiStatScratch)
    local hadApiStats = false
    if type(apiStats) == "table" then
        for apiKey, val in pairs(apiStats) do
            if type(val) == "number" and val ~= 0 then
                hadApiStats = true
                local canonical = API_STAT_MAP[apiKey]
                if canonical == "Socket" then
                    addStat(parsed.baseStats, "Socket", val)
                elseif canonical and not parsed.baseStats[canonical] then
                    if Compat.IS_FOREVER and FOREVER_RATING_DIVISOR[canonical] then
                        parsed.baseStats[canonical] = val / FOREVER_RATING_DIVISOR[canonical]
                    else
                        parsed.baseStats[canonical] = val
                    end
                end
                if apiKey == "ITEM_MOD_SPELL_POWER_SHORT" and not parsed.baseStats.Healing then
                    parsed.baseStats.Healing = val
                elseif apiKey == "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" and not parsed.baseStats[dpsKey] then
                    parsed.baseStats[dpsKey] = val
                end
            end
        end
    end

    -- Language-independent structured effects fallback from ItemEffects_Forever.lua
    if #parsed.effects == 0 and itemID and OG.Data and OG.Data.ItemEffects and OG.Data.ItemEffects[itemID] then
        for _, eff in ipairs(OG.Data.ItemEffects[itemID]) do
            table.insert(parsed.effects, eff)
        end
        parsed.effectsFromDB = true
    end

    -- Non-English clients rely on GetItemStats + ItemEffects + Overrides rather than English green-text regexes,
    -- so suppress spurious unparsed effect warnings when the item is already covered by API stats or DB tables.
    if not Compat.IS_ENGLISH and #parsed.unparsedEffects > 0 then
        local hasOverride = itemID and OG.Data and OG.Data.Overrides and OG.Data.Overrides[itemID] ~= nil
        if hadApiStats or parsed.effectsFromDB or hasOverride then
            parsed.unparsedEffects = {}
        end
    end

    -- Record unrecognized effect lines (deduped, capped) so /og unparsed can report them
    if #parsed.unparsedEffects > 0 then
        local db = _G.OneGearDB
        if db then
            db.unparsedSeen = db.unparsedSeen or {}
            local seen = db.unparsedSeen
            local count = 0
            for _ in pairs(seen) do count = count + 1 end
            for _, line in ipairs(parsed.unparsedEffects) do
                if count >= 500 then break end
                if not seen[line] then
                    seen[line] = { itemID = itemID, name = name }
                    count = count + 1
                end
            end
        end
    end

    return parsed
end
