---@type string, OneGearAddon
local _, OG = ...
local Compat = OG.Compat
local Parser = OG.Parser
local Heuristics = OG.Heuristics

local pairs = pairs
local ipairs = ipairs
local next = next
local tonumber = tonumber
local tostring = tostring
local type = type
local select = select
local math_floor = math.floor
local math_max = math.max
local math_min = math.min
local pcall = pcall
local string_format = string.format
local table_insert = table.insert
local table_concat = table.concat
local table_sort = table.sort
local wipe = _G.wipe or function(t)
    for k in pairs(t) do
        t[k] = nil
    end
end

local NON_COMBAT_EQUIP_LOCS = Compat.NON_COMBAT_EQUIP_LOCS
    -- Fallback static set if Compat didn't export it (covers INVTYPE_NON_EQUIP_IGNORE)
    or {
        INVTYPE_NON_EQUIP        = true,
        INVTYPE_NON_EQUIP_IGNORE = true,
        INVTYPE_BAG              = true,
        INVTYPE_BODY             = true,
        INVTYPE_TABARD           = true,
        INVTYPE_AMMO             = true,
    }

local Engine = {}
OG.Engine = Engine

local PARSE_CACHE_MAX = 600
local EVAL_CACHE_MAX = 600

Engine.configRevision = 1
local parseCache = {}
local parseCacheCount = 0
local evalCache = {}
local evalCacheCount = 0
local availableScalesCache = {}
local visibleScalesCache = {}
local equippedCache = { hash = nil, bySlot = {}, setMap = {} }
local snapParts = {}
local snapLinks = {}
local arrowRefreshPending = false

local function onArrowRefreshTimer()
    arrowRefreshPending = false
    if OG.UpgradeArrows and OG.UpgradeArrows.RefreshAll then
        OG.UpgradeArrows.RefreshAll()
    end
end

local function scheduleArrowRefresh()
    if arrowRefreshPending then return end
    if not (OG.UpgradeArrows and OG.UpgradeArrows.RefreshAll) then return end
    if C_Timer and C_Timer.After then
        arrowRefreshPending = true
        C_Timer.After(0, onArrowRefreshTimer)
    else
        OG.UpgradeArrows.RefreshAll()
    end
end

---@param skipArrows? boolean
function Engine.InvalidateCache(skipArrows)
    Engine.configRevision = Engine.configRevision + 1
    wipe(evalCache)
    evalCacheCount = 0
    wipe(availableScalesCache)
    wipe(visibleScalesCache)
    equippedCache.hash = nil
    if not skipArrows then
        scheduleArrowRefresh()
    end
end

function Engine.ClearAllCaches()
    wipe(parseCache)
    parseCacheCount = 0
    Engine.InvalidateCache()
end

Engine.DEFAULT_SETTINGS = {
    -- Heuristics
    defaultPPM = 1.5,
    burstMultiplier = 1.25,
    conditionalUptime = 0.15,
    enableSetBonuses = true,
    enableCuratedOverrides = true,
    enforceStatCaps = true,
    hitCapOverride = 0,
    expertiseCapOverride = 0,
    -- Tooltip display
    detailedBreakdown = false,
    showScoreSummary = false,
    showDowngrades = false,
    showEquippedBaseline = false,
    showTooltipArrow = true,
    compactHeader = true,
    hideUnusableItems = false,
    normalizeValues = false,
    ignoreEnchantsAndGems = false,
    showEnchantRecs = true,
    -- Upgrade arrows
    showBagArrows = true,
    showQuestArrows = true,
    showMerchantArrows = true,
    showLootArrows = true,
    showRollArrows = true,
    checkLevelForArrows = true,
    minUpgradePercent = 0.5,
    arrowCorner = "top_left",
    arrowScale = 1.1,
    -- Interface & Character Button
    charButtonPosition = "auto",
    showMinimapButton = true,
    minimapAngle = 220,
    autoFollowSpec = true,
}

---@return OneGearConfig
function Engine.GetConfig()
    local db = _G.OneGearDB
    if db and db.settings then
        return db.settings
    end
    return Engine.DEFAULT_SETTINGS
end

Engine.LEVEL_BANDS = Compat.IS_RETAIL and {
    { key = "lvl_1_19",  minLvl = 1,  maxLvl = 29, label = "Lvl 1-29",  shortLabel = "1-29" },
    { key = "lvl_20_39", minLvl = 30, maxLvl = 59, label = "Lvl 30-59", shortLabel = "30-59" },
    { key = "lvl_40_49", minLvl = 60, maxLvl = 69, label = "Lvl 60-69", shortLabel = "60-69" },
    { key = "lvl_50_59", minLvl = 70, maxLvl = 99, label = "Lvl 70+",   shortLabel = "70+" },
    { key = "max",       minLvl = Compat.MAX_LEVEL, maxLvl = 200, label = "Level " .. tostring(Compat.MAX_LEVEL), shortLabel = tostring(Compat.MAX_LEVEL) },
} or {
    { key = "lvl_1_19",  minLvl = 1,  maxLvl = 19, label = "Lvl 1-19",  shortLabel = "1-19" },
    { key = "lvl_20_39", minLvl = 20, maxLvl = 39, label = "Lvl 20-39", shortLabel = "20-39" },
    { key = "lvl_40_49", minLvl = 40, maxLvl = 49, label = "Lvl 40-49", shortLabel = "40-49" },
    { key = "lvl_50_59", minLvl = 50, maxLvl = 59, label = "Lvl 50-59", shortLabel = "50-59" },
    { key = "max",       minLvl = 60, maxLvl = 99, label = "Level 60",  shortLabel = "60" },
}

local BAND_BY_KEY = {}
for _, b in ipairs(Engine.LEVEL_BANDS) do
    BAND_BY_KEY[b.key] = b
end

---@param level? number
---@return string
function Engine.GetBand(level)
    local lvl = tonumber(level) or Compat.GetPlayerLevel()
    if lvl >= Compat.MAX_LEVEL then return "max" end
    if Compat.IS_RETAIL then
        if lvl >= 70 then return "lvl_50_59" end
        if lvl >= 60 then return "lvl_40_49" end
        if lvl >= 30 then return "lvl_20_39" end
        return "lvl_1_19"
    end
    if lvl >= 50 then return "lvl_50_59" end
    if lvl >= 40 then return "lvl_40_49" end
    if lvl >= 20 then return "lvl_20_39" end
    return "lvl_1_19"
end

---@param bandKey? string
---@return string
function Engine.GetBandLabel(bandKey)
    local key = bandKey or Engine.GetBand()
    local b = BAND_BY_KEY[key]
    if Compat.IS_RETAIL and key == "max" then
        local L = OG.L
        return string_format((L and L["Level %d"]) or "Level %d", Compat.MAX_LEVEL)
    end
    local lbl = b and b.label or "Level 60"
    return (OG.L and OG.L[lbl]) or lbl
end

---@param bandKey? string
---@return string
function Engine.GetBandShortLabel(bandKey)
    local b = BAND_BY_KEY[bandKey or Engine.GetBand()]
    return b and b.shortLabel or "60"
end

local BAND_CURVES = {
    lvl_1_19 = {
        hit = 0.35, exp = 0.35, crit = 0.55, haste = 0.55, pen = 0.35,
        weapDps = 1.35, wandDps = 1.40,
        stamMult = 3.5, stamFloor = 0.55, tankStamFloor = 3.0,
        armor = 2.5, health = 3.5, hp5 = 4.0,
        int = 2.4, spirit = 3.0, soloSpiritFloor = 0.15, mp5 = 2.4, mana = 2.4,
    },
    lvl_20_39 = {
        hit = 0.50, exp = 0.50, crit = 0.70, haste = 0.65, pen = 0.50,
        weapDps = 1.20, wandDps = 1.25,
        stamMult = 2.8, stamFloor = 0.42, tankStamFloor = 2.5,
        armor = 2.0, health = 2.8, hp5 = 3.0,
        int = 2.0, spirit = 2.4, soloSpiritFloor = 0.08, mp5 = 2.0, mana = 2.0,
    },
    lvl_40_49 = {
        hit = 0.70, exp = 0.70, crit = 0.85, haste = 0.80, pen = 0.70,
        weapDps = 1.10, wandDps = 1.10,
        stamMult = 2.0, stamFloor = 0.30, tankStamFloor = 1.9,
        armor = 1.5, health = 2.0, hp5 = 2.0,
        int = 1.5, spirit = 1.6, soloSpiritFloor = 0, mp5 = 1.5, mana = 1.5,
    },
    lvl_50_59 = {
        hit = 0.85, exp = 0.85, crit = 0.92, haste = 0.90, pen = 0.85,
        weapDps = 1.05, wandDps = 1.05,
        stamMult = 1.4, stamFloor = 0.18, tankStamFloor = 1.4,
        armor = 1.2, health = 1.4, hp5 = 1.4,
        int = 1.2, spirit = 1.25, soloSpiritFloor = 0, mp5 = 1.2, mana = 1.2,
    },
}

local derivedBandCache = {}

local function round4(v)
    return math_floor(v * 10000 + 0.5) / 10000
end

local function resolveSpecWeightsForBand(spec, band)
    if band == "max" then
        return spec.max or spec.leveling
    end
    if spec[band] then
        return spec[band]
    end
    local cacheKey = (spec.class or "") .. ":" .. (spec.key or "") .. ":" .. band
    if derivedBandCache[cacheKey] then
        return derivedBandCache[cacheKey]
    end
    local base = spec.max or spec.leveling
    local c = BAND_CURVES[band]
    if not base or not c then
        return spec.leveling or spec.max
    end

    local out = {}
    for k, v in pairs(base) do
        out[k] = v
    end

    local role = spec.role or "MELEE"
    if out.HitRating then out.HitRating = round4(out.HitRating * c.hit) end
    if out.ExpertiseRating then out.ExpertiseRating = round4(out.ExpertiseRating * c.exp) end
    if out.CritRating then out.CritRating = round4(out.CritRating * c.crit) end
    if out.HasteRating then out.HasteRating = round4(out.HasteRating * c.haste) end
    if out.MasteryRating then out.MasteryRating = round4(out.MasteryRating * c.crit) end
    if out.Versatility then out.Versatility = round4(out.Versatility * c.crit) end
    if out.ArmorPenetration then out.ArmorPenetration = round4(out.ArmorPenetration * c.pen) end
    if out.SpellPenetration then out.SpellPenetration = round4(out.SpellPenetration * c.pen) end

    if out.MeleeDps and (role == "MELEE" or role == "TANK") then
        out.MeleeDps = round4(out.MeleeDps * c.weapDps)
    end
    if out.RangedDps then
        local mult = (role == "CASTER" or role == "HEALER") and c.wandDps or c.weapDps
        out.RangedDps = round4(out.RangedDps * mult)
    end

    local stamFloor = (role == "TANK") and c.tankStamFloor or c.stamFloor
    out.Stamina = round4(math_max(base.Stamina or 0, (base.Stamina or 0.1) * c.stamMult, stamFloor))
    out.Armor   = round4(math_max(base.Armor or 0, (base.Armor or 0.004) * c.armor))
    out.Health  = round4(math_max(base.Health or 0, (base.Health or 0.02) * c.health))
    out.Hp5     = round4(math_max(base.Hp5 or 0, (base.Hp5 or 0.04) * c.hp5))

    if base.Intellect and base.Intellect > 0 then out.Intellect = round4(base.Intellect * c.int) end
    if base.Mp5 and base.Mp5 > 0 then out.Mp5 = round4(base.Mp5 * c.mp5) end
    if base.Mana and base.Mana > 0 then out.Mana = round4(base.Mana * c.mana) end
    if base.Spirit and base.Spirit > 0 then
        out.Spirit = round4(base.Spirit * c.spirit)
    elseif not Compat.IS_RETAIL and c.soloSpiritFloor > 0 then
        out.Spirit = c.soloSpiritFloor
    end

    derivedBandCache[cacheKey] = out
    return out
end

---Build normalized scale objects for a class (built-in + custom).
---@param classFile? string
---@return OneGearScale[]
function Engine.GetAvailableScales(classFile)
    classFile = classFile or select(1, Compat.GetPlayerClass())
    local band = Engine.GetBand()
    local cacheKey = classFile .. "|" .. band
    local cached = availableScalesCache[cacheKey]
    if cached then
        return cached
    end

    local bandLabel = Engine.GetBandLabel(band)
    local classColor = Compat.GetClassColorHex(classFile)
    local scales = {}

    for _, spec in ipairs((OG.Data and OG.Data.Weights) or {}) do
        if spec.class == classFile then
            local weights = resolveSpecWeightsForBand(spec, band)
            table_insert(scales, {
                scaleKey  = spec.class .. ":" .. spec.key,
                class     = spec.class,
                key       = spec.key,
                label     = spec.label,
                role      = spec.role or "MELEE",
                band      = band,
                bandLabel = bandLabel,
                weights   = weights,
                colorHex  = classColor,
                isCustom  = false,
            })
        end
    end

    local db = _G.OneGearDB
    if db and db.customScales then
        local customKeys = {}
        for cKey in pairs(db.customScales) do
            table_insert(customKeys, cKey)
        end
        table_sort(customKeys)
        for _, cKey in ipairs(customKeys) do
            local cScale = db.customScales[cKey]
            if not cScale.class or cScale.class == classFile then
                table_insert(scales, {
                    scaleKey  = cKey,
                    class     = cScale.class or classFile,
                    key       = cScale.key or cKey,
                    label     = cScale.label or cKey,
                    role      = cScale.role or "MELEE",
                    band      = band,
                    bandLabel = bandLabel,
                    weights   = cScale.weights or {},
                    colorHex  = cScale.colorHex or Compat.GetClassColorHex(cScale.class or classFile),
                    isCustom  = true,
                })
            end
        end
    end

    availableScalesCache[cacheKey] = scales
    return scales
end

---@param scaleKey string
---@param classFile? string
---@return OneGearScale?
function Engine.FindScale(scaleKey, classFile)
    for _, s in ipairs(Engine.GetAvailableScales(classFile)) do
        if s.scaleKey == scaleKey then return s end
    end
    return nil
end

---@return OneGearScale[]
function Engine.GetVisibleScales()
    local classFile = select(1, Compat.GetPlayerClass())
    local band = Engine.GetBand()
    local cacheKey = classFile .. "|" .. band
    local cached = visibleScalesCache[cacheKey]
    if cached then
        return cached
    end

    local available = Engine.GetAvailableScales(classFile)
    local byKey = {}
    for _, s in ipairs(available) do
        byKey[s.scaleKey] = s
    end

    local charDB = _G.OneGearCharDB
    local visible = {}
    if charDB and charDB.visibleScales then
        for _, s in ipairs(available) do
            if charDB.visibleScales[s.scaleKey] then
                table_insert(visible, s)
            end
        end
    end

    if #visible == 0 then
        local defaultSpec = Compat.DetectDefaultSpecKey(classFile)
        local defKey = classFile .. ":" .. defaultSpec
        if byKey[defKey] then
            table_insert(visible, byKey[defKey])
        elseif available[1] then
            table_insert(visible, available[1])
        end
    end

    visibleScalesCache[cacheKey] = visible
    return visible
end

local function copyBoolMap(src)
    local out = {}
    if src then
        for k, v in pairs(src) do
            if v then
                out[k] = true
            end
        end
    end
    return out
end

---Saves the currently checked Class & Custom Scales under the active spec profile.
function Engine.SaveCurrentSpecScales()
    local charDB = _G.OneGearCharDB
    if not (charDB and charDB.visibleScales) then return end
    local cfg = Engine.GetConfig()
    if cfg.autoFollowSpec == false then return end

    charDB.specScales = charDB.specScales or {}
    local profileKey = charDB.activeSpecProfile or Compat.GetActiveSpecProfileKey()
    charDB.activeSpecProfile = profileKey
    charDB.specScales[profileKey] = copyBoolMap(charDB.visibleScales)
end

---@return boolean
function Engine.SyncToActiveSpec()
    local charDB = _G.OneGearCharDB
    if not (charDB and charDB.visibleScales) then return false end
    local cfg = Engine.GetConfig()
    if cfg.autoFollowSpec == false then return false end

    local classFile = select(1, Compat.GetPlayerClass())
    local profileKey = Compat.GetActiveSpecProfileKey(classFile)
    charDB.specScales = charDB.specScales or {}

    local targetMap = charDB.specScales[profileKey]
    if type(targetMap) ~= "table" then
        if charDB.activeSpecProfile == nil and next(charDB.visibleScales) ~= nil then
            targetMap = copyBoolMap(charDB.visibleScales)
        else
            local specKey = Compat.DetectDefaultSpecKey(classFile)
            targetMap = { [classFile .. ":" .. specKey] = true }
        end
        charDB.specScales[profileKey] = targetMap
    end

    local changed = (charDB.activeSpecProfile ~= profileKey)
    charDB.activeSpecProfile = profileKey

    for k, v in pairs(charDB.visibleScales) do
        if v and not targetMap[k] then
            charDB.visibleScales[k] = nil
            changed = true
        end
    end
    for k, v in pairs(targetMap) do
        if v and not charDB.visibleScales[k] then
            charDB.visibleScales[k] = true
            changed = true
        end
    end

    if changed then
        Engine.InvalidateCache()
    end
    return changed
end
Engine.SyncToActiveRetailSpec = Engine.SyncToActiveSpec

-- Custom scale CRUD for the Weight Builder UI
local function makeUniqueCustomKey(label)
    local slug = (label or "custom"):lower():gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
    if slug == "" then slug = "custom" end
    local db = _G.OneGearDB
    db.customScales = db.customScales or {}
    local candidate = "CUSTOM:" .. slug
    local n = 2
    while db.customScales[candidate] do
        candidate = "CUSTOM:" .. slug .. "_" .. n
        n = n + 1
    end
    return candidate, slug
end

function Engine.CreateCustomScale(label, classFile, role, sourceScaleKey)
    local db = _G.OneGearDB
    if not db then return nil end
    db.customScales = db.customScales or {}

    classFile = classFile or select(1, Compat.GetPlayerClass())
    local source = sourceScaleKey and Engine.FindScale(sourceScaleKey, classFile) or nil

    local weights = {}
    if source and source.weights then
        for k, v in pairs(source.weights) do
            weights[k] = v
        end
    end

    local finalLabel = (label and label ~= "") and label or (source and (source.label .. " (Custom)") or "Custom Scale")
    local finalRole = role or (source and source.role) or "MELEE"
    local customKey, slug = makeUniqueCustomKey(finalLabel)

    db.customScales[customKey] = {
        key = slug,
        label = finalLabel,
        class = classFile,
        role = finalRole,
        weights = weights,
    }

    if _G.OneGearCharDB then
        _G.OneGearCharDB.visibleScales = _G.OneGearCharDB.visibleScales or {}
        _G.OneGearCharDB.visibleScales[customKey] = true
        Engine.SaveCurrentSpecScales()
    end

    Engine.InvalidateCache()
    return customKey
end

function Engine.UpdateCustomScaleWeight(scaleKey, statKey, value)
    local db = _G.OneGearDB
    local cScale = db and db.customScales and db.customScales[scaleKey]
    if not cScale then return false end
    cScale.weights = cScale.weights or {}
    if value == nil or value == 0 then
        cScale.weights[statKey] = nil
    else
        cScale.weights[statKey] = value
    end
    Engine.InvalidateCache()
    return true
end

function Engine.UpdateCustomScaleMeta(scaleKey, newLabel, newRole)
    local db = _G.OneGearDB
    local cScale = db and db.customScales and db.customScales[scaleKey]
    if not cScale then return false end
    if newLabel and newLabel ~= "" then
        cScale.label = newLabel
    end
    if newRole and newRole ~= "" then
        cScale.role = newRole
    end
    Engine.InvalidateCache()
    return true
end

function Engine.DeleteCustomScale(scaleKey)
    local db = _G.OneGearDB
    if not (db and db.customScales and db.customScales[scaleKey]) then return false end
    db.customScales[scaleKey] = nil
    if _G.OneGearCharDB and _G.OneGearCharDB.visibleScales then
        _G.OneGearCharDB.visibleScales[scaleKey] = nil
    end
    if _G.OneGearCharDB and _G.OneGearCharDB.specScales then
        for _, profileMap in pairs(_G.OneGearCharDB.specScales) do
            if type(profileMap) == "table" then
                profileMap[scaleKey] = nil
            end
        end
    end
    Engine.InvalidateCache()
    return true
end

local function isPopulatedParse(p)
    return p ~= nil and ((p.lineCount or 0) > 0 or next(p.baseStats) ~= nil)
end

local function storeParseCache(itemLink, parsed)
    if not parseCache[itemLink] then
        if parseCacheCount >= PARSE_CACHE_MAX then
            wipe(parseCache)
            parseCacheCount = 0
        end
        parseCacheCount = parseCacheCount + 1
    end
    parseCache[itemLink] = parsed
end

local function getParsedCached(itemLink, tooltipData, classFile, tooltipFrame)
    if not itemLink then return nil end
    local cached = parseCache[itemLink]
    if cached and isPopulatedParse(cached) then
        return cached
    end
    if tooltipData or tooltipFrame then
        local p = Parser.ParseItem(itemLink, tooltipData, classFile, tooltipFrame)
        if isPopulatedParse(p) then
            storeParseCache(itemLink, p)
        end
        return p
    end
    if cached then
        return cached
    end
    local p = Parser.ParseItem(itemLink, nil, classFile, nil)
    if isPopulatedParse(p) then
        storeParseCache(itemLink, p)
    end
    return p
end

local function getScaleNormFactor(scale)
    if not (scale and scale.weights) then return 1 end
    local sum = 0
    for _, w in pairs(scale.weights) do
        if type(w) == "number" and w > 0 then
            sum = sum + w
        end
    end
    return (sum > 0.01) and sum or 1
end

local ENCHANT_SLOT_MAP = {
    INVTYPE_HEAD           = { HEAD = true },
    INVTYPE_NECK           = { NECK = true },
    INVTYPE_SHOULDER       = { SHOULDER = true },
    INVTYPE_CLOAK          = { CLOAK = true },
    INVTYPE_CHEST          = { CHEST = true },
    INVTYPE_ROBE           = { CHEST = true },
    INVTYPE_WRIST          = { WRIST = true },
    INVTYPE_HAND           = { HAND = true },
    INVTYPE_LEGS           = { LEGS = true },
    INVTYPE_FEET           = { FEET = true },
    INVTYPE_FINGER         = { FINGER = true },
    INVTYPE_SHIELD         = { SHIELD = true },
    INVTYPE_HOLDABLE       = { OFFHAND = true },
    INVTYPE_WEAPON         = { WEAPON = true },
    INVTYPE_WEAPONMAINHAND = { WEAPON = true },
    INVTYPE_WEAPONOFFHAND  = { WEAPON = true },
    INVTYPE_2HWEAPON       = { WEAPON = true, WEAPON2H = true },
    INVTYPE_RANGED         = { RANGED = true },
    INVTYPE_RANGEDRIGHT    = { RANGED = true },
}

---Returns the highest-scoring enchant for `parsedItem` under `scale`.
---@param parsedItem OneGearParsedItem
---@param scale OneGearScale
---@param config? OneGearConfig
---@return table?
function Engine.GetBestEnchant(parsedItem, scale, config)
    local catalog = OG.Data and OG.Data.Enchants
    if not catalog or not parsedItem or not scale or not scale.weights then return nil end
    if config and config.showEnchantRecs == false then return nil end
    local allowedSlots = parsedItem.equipLoc and ENCHANT_SLOT_MAP[parsedItem.equipLoc]
    if not allowedSlots then return nil end
    -- Wands (subClassID 19) cannot take scopes
    if parsedItem.equipLoc == "INVTYPE_RANGEDRIGHT" and parsedItem.subClassID == 19 then
        return nil
    end

    local w = scale.weights
    local bestName, bestScore = nil, 0
    for i = 1, #catalog do
        local e = catalog[i]
        if allowedSlots[e.slot] then
            local sc = (e.stats and Heuristics.ScoreStats(e.stats, w) or 0)
                + (e.procDps or 0) * (w.ProcDps or 0)
                + (e.procHps or 0) * (w.ProcHps or 0)
            if sc > bestScore then
                bestScore = sc
                bestName = e.name
            end
        end
    end
    if not bestName or bestScore <= 0.05 then return nil end
    if config and config.normalizeValues then
        bestScore = bestScore / getScaleNormFactor(scale)
    end
    return { name = bestName, score = bestScore }
end

local function getEquippedSnapshot(classFile, ignoreEnchants)
    local getInvLink = GetInventoryItemLink
    for slot = 1, 18 do
        local link = getInvLink and getInvLink("player", slot) or nil
        snapLinks[slot] = link
        snapParts[slot] = link or "-"
    end
    local hash = (ignoreEnchants and "1|" or "0|") .. table_concat(snapParts, "|", 1, 18)
    if equippedCache.hash == hash then
        return equippedCache
    end

    -- Equipment changed: invalidate evalCache so compact cache keys remain exact
    wipe(evalCache)
    evalCacheCount = 0

    local bySlot = equippedCache.bySlot
    local rawLinks = equippedCache.rawLinks or {}
    equippedCache.rawLinks = rawLinks
    local setMap = equippedCache.setMap
    wipe(bySlot)
    wipe(rawLinks)
    wipe(setMap)

    for slot = 1, 18 do
        local link = snapLinks[slot]
        if link then
            rawLinks[slot] = link
            local p = nil
            if ignoreEnchants then
                local stripped = Compat.StripItemEnchantsAndGems(link)
                if stripped ~= link then
                    local cleanTip = Compat.GetHyperlinkTooltipData(stripped)
                    if cleanTip then
                        local cand = getParsedCached(stripped, cleanTip, classFile, nil)
                        if isPopulatedParse(cand) then
                            p = cand
                        end
                    end
                end
            end
            if not p then
                local tipData = Compat.GetInventoryTooltipData("player", slot)
                p = getParsedCached(link, tipData, classFile, nil)
            end
            bySlot[slot] = p
            if p then
                local sk = p.setName or p.setID
                if sk then
                    setMap[sk] = (setMap[sk] or 0) + 1
                end
            end
        end
    end

    equippedCache.hash = hash
    return equippedCache
end

local function scoreItemStandalone(parsed, scale, config, userOverrides)
    if not parsed then return 0 end
    local base = Heuristics.ScoreStats(parsed.baseStats, scale.weights)
    local eff = Heuristics.EvaluateEffects(parsed, scale, config, userOverrides)
    return base + eff.totalScore
end

local function computeComparison(parsed, scale, config, userOverrides, eqSnap, isEquippedInspect)
    local slots, mode = Compat.GetCompareSlots(parsed.equipLoc, scale.class, scale.key, parsed.subClassID)
    if not slots then
        return 0, {}, false, nil
    end

    if isEquippedInspect then
        return nil, {}, true, nil
    end

    for _, s in ipairs(slots) do
        local eq = eqSnap.bySlot[s]
        local rawEqLink = eqSnap.rawLinks and eqSnap.rawLinks[s]
        if (eq and eq.itemLink == parsed.itemLink) or (rawEqLink and rawEqLink == parsed.itemLink) then
            return nil, {}, true, nil
        end
    end

    if mode == "single" then
        local eq = eqSnap.bySlot[slots[1]]
        if not eq then return 0, {}, false, "Empty slot" end
        local score = scoreItemStandalone(eq, scale, config, userOverrides)
        return score, { eq }, false, nil
    elseif mode == "pair" then
        local eq1 = eqSnap.bySlot[slots[1]]
        local eq2 = eqSnap.bySlot[slots[2]]
        if not eq1 then return 0, {}, false, "Empty slot" end
        if not eq2 then return 0, {}, false, "Empty slot" end
        local s1 = scoreItemStandalone(eq1, scale, config, userOverrides)
        local s2 = scoreItemStandalone(eq2, scale, config, userOverrides)
        if s1 <= s2 then
            return s1, { eq1 }, false, nil
        else
            return s2, { eq2 }, false, nil
        end
    elseif mode == "2h" then
        local mh = eqSnap.bySlot[16]
        local oh = eqSnap.bySlot[17]
        local rep = {}
        local sum = 0
        if mh then sum = sum + scoreItemStandalone(mh, scale, config, userOverrides); table_insert(rep, mh) end
        if oh then sum = sum + scoreItemStandalone(oh, scale, config, userOverrides); table_insert(rep, oh) end
        return sum, rep, false, nil
    elseif mode == "2h_dw" then
        local mh = eqSnap.bySlot[16]
        local oh = eqSnap.bySlot[17]
        if not mh then return 0, {}, false, "Empty MH" end
        if not oh then return 0, {}, false, "Empty OH" end
        local s1 = scoreItemStandalone(mh, scale, config, userOverrides)
        local s2 = scoreItemStandalone(oh, scale, config, userOverrides)
        if s1 <= s2 then
            return s1, { mh }, false, nil
        else
            return s2, { oh }, false, nil
        end
    elseif mode == "1h_dw" then
        local mh = eqSnap.bySlot[16]
        local oh = eqSnap.bySlot[17]
        if mh and mh.equipLoc == "INVTYPE_2HWEAPON" then
            return scoreItemStandalone(mh, scale, config, userOverrides), { mh }, false, "vs 2H"
        end
        if not mh then return 0, {}, false, "Empty MH" end
        if not oh then return 0, {}, false, "Empty OH" end
        local s1 = scoreItemStandalone(mh, scale, config, userOverrides)
        local s2 = scoreItemStandalone(oh, scale, config, userOverrides)
        if s1 <= s2 then
            return s1, { mh }, false, nil
        else
            return s2, { oh }, false, nil
        end
    elseif mode == "offhand" then
        local mh = eqSnap.bySlot[16]
        local oh = eqSnap.bySlot[17]
        if mh and mh.equipLoc == "INVTYPE_2HWEAPON" and not oh then
            return scoreItemStandalone(mh, scale, config, userOverrides), { mh }, false, "vs 2H"
        end
        if not oh then
            return 0, {}, false, "Empty OH"
        end
        local score = scoreItemStandalone(oh, scale, config, userOverrides)
        return score, { oh }, false, nil
    end

    return 0, {}, false, nil
end

local function readNonGearStat(apiFn, gearVal)
    if not apiFn then return 0 end
    local ok, raw = pcall(apiFn)
    local val = ok and Compat.SafeNumber(raw) or nil
    if val and val >= 0 then
        return math_max(0, val - gearVal)
    end
    return 0
end

local function getForeverCaps(scale, config, eqSnap)
    if not Compat.IS_FOREVER or (config and config.enforceStatCaps == false) then
        return nil, nil, 0, 0
    end

    local hitCap = (config and tonumber(config.hitCapOverride)) or 0
    if hitCap <= 0 then
        if scale.role == "HEALER" then
            hitCap = 0
        elseif scale.role == "CASTER" then
            hitCap = 16
        else
            hitCap = 9
        end
    end

    local expCap = (config and tonumber(config.expertiseCapOverride)) or 0
    if expCap <= 0 then
        if scale.role == "MELEE" or scale.role == "TANK" then
            expCap = 6.5
        else
            expCap = 0
        end
    end

    if hitCap <= 0 and expCap <= 0 then
        return nil, nil, 0, 0
    end

    local gearHit, gearExp = 0, 0
    for slot = 1, 18 do
        local p = eqSnap.bySlot[slot]
        if p and p.baseStats then
            gearHit = gearHit + (p.baseStats.HitRating or 0)
            gearExp = gearExp + (p.baseStats.ExpertiseRating or 0)
        end
    end

    local nonGearHit = 0
    if hitCap > 0 then
        local hitApi = (scale.role == "CASTER" or scale.role == "HEALER")
            and _G.GetSpellHitModifier
            or _G.GetHitModifier
        nonGearHit = readNonGearStat(hitApi, gearHit)
    end

    local nonGearExp = 0
    if expCap > 0 then
        nonGearExp = readNonGearStat(_G.GetExpertisePercent, gearExp)
    end

    return hitCap, expCap, gearHit + nonGearHit, gearExp + nonGearExp
end

local function calcCapDelta(itemVal, baseWithoutReplaced, cap, weight)
    if not cap or not weight or weight == 0 or not itemVal or itemVal <= 0 then
        return 0, itemVal or 0
    end
    local effVal = math_max(0, math_min(cap, baseWithoutReplaced + itemVal) - baseWithoutReplaced)
    local delta = (effVal - itemVal) * weight
    return delta, effVal
end

local function computeCapAdjustments(parsed, replacedList, isEquipped, scale, config, eqSnap)
    local hitCap, expCap, totalHit, totalExp = getForeverCaps(scale, config, eqSnap)
    if not hitCap then
        return 0, 0, nil, nil
    end

    local candHit = (parsed.baseStats and parsed.baseStats.HitRating) or 0
    local candExp = (parsed.baseStats and parsed.baseStats.ExpertiseRating) or 0

    local repHit, repExp = 0, 0
    if isEquipped then
        repHit = candHit
        repExp = candExp
    elseif replacedList then
        for i = 1, #replacedList do
            local rep = replacedList[i]
            if rep and rep.baseStats then
                repHit = repHit + (rep.baseStats.HitRating or 0)
                repExp = repExp + (rep.baseStats.ExpertiseRating or 0)
            end
        end
    end

    local baseHit = math_max(0, totalHit - repHit)
    local baseExp = math_max(0, totalExp - repExp)

    local hitW = scale.weights.HitRating or 0
    local expW = scale.weights.ExpertiseRating or 0

    local candHitDelta, effCandHit = calcCapDelta(candHit, baseHit, hitCap, hitW)
    local candExpDelta, effCandExp = calcCapDelta(candExp, baseExp, expCap, expW)

    local repHitDelta = 0
    local repExpDelta = 0
    if not isEquipped then
        repHitDelta = calcCapDelta(repHit, baseHit, hitCap, hitW)
        repExpDelta = calcCapDelta(repExp, baseExp, expCap, expW)
    end

    local hitNote = nil
    if candHitDelta < -0.01 then
        hitNote = string_format("Hit capped %.1f%% (%.1f%% over -> %+.1f)", hitCap, candHit - effCandHit, candHitDelta)
    end
    local expNote = nil
    if candExpDelta < -0.01 then
        expNote = string_format("Exp capped %.1f%% (%.1f%% over -> %+.1f)", expCap, candExp - effCandExp, candExpDelta)
    end

    return candHitDelta + candExpDelta, repHitDelta + repExpDelta, hitNote, expNote
end

---@param itemLink string
---@param tooltipData? table
---@param isEquippedInspect? boolean
---@param tooltipFrame? table
---@return OneGearEvalBundle?
function Engine.EvaluateItem(itemLink, tooltipData, isEquippedInspect, tooltipFrame)
    if not itemLink then return nil end

    local tokenID = Compat.GetItemIDFromLink(itemLink)
    local tokenInfo = tokenID and OG.Data and OG.Data.Tokens and OG.Data.Tokens[tokenID] or nil
    if not tokenInfo then
        local _, _, _, instantInvType, _, instantClassID = Compat.GetItemInfoInstant(itemLink)
        if instantClassID ~= nil then
            if instantClassID ~= 2 and instantClassID ~= 4 then
                return nil
            end
            if not instantInvType or instantInvType == "" or NON_COMBAT_EQUIP_LOCS[instantInvType] then
                return nil
            end
        end
    end

    local eqPrefix = itemLink .. (isEquippedInspect and "|1|" or "|0|")
    local fastCached = evalCache[eqPrefix .. "1"] or evalCache[eqPrefix .. "0"]
    if fastCached then
        return fastCached
    end

    local classFile = select(1, Compat.GetPlayerClass())
    local level = Compat.GetPlayerLevel()

    local function evaluateParsedForScale(parsedItem, scale, itemUsable, itemUnusableReason, config, userOverrides, eqSnap)
        local rawBaseScore = Heuristics.ScoreStats(parsedItem.baseStats, scale.weights)
        local effRes = Heuristics.EvaluateEffects(parsedItem, scale, config, userOverrides)
        local rawCompareScore, replacedList, isEquipped, compareNote = computeComparison(
            parsedItem, scale, config, userOverrides, eqSnap, isEquippedInspect
        )
        local candCapDelta, repCapDelta, hitNote, expNote = computeCapAdjustments(
            parsedItem, replacedList, isEquipped, scale, config, eqSnap
        )
        local baseScore = rawBaseScore + candCapDelta
        local compareScore = rawCompareScore and math_max(0, rawCompareScore + repCapDelta) or nil
        local setRes = isEquipped
            and { netScore = 0, gained = 0, lost = 0, notes = {} }
            or Heuristics.EvaluateSetDelta(parsedItem, replacedList, scale, config, eqSnap.setMap)

        local totalScore = baseScore + effRes.totalScore + setRes.netScore
        local deltaPct = 0
        local isUpgrade = false

        if not isEquipped and compareScore ~= nil then
            if compareScore > 0.01 then
                deltaPct = ((totalScore - compareScore) / compareScore) * 100
                isUpgrade = (totalScore > compareScore + 0.05)
            elseif totalScore > 0.05 then
                deltaPct = 100
                isUpgrade = true
            elseif itemUsable and (compareNote == "Empty slot" or compareNote == "Empty OH" or compareNote == "Empty MH")
                and (parsedItem.unparsedEffects and #parsedItem.unparsedEffects > 0) then
                deltaPct = 100
                isUpgrade = true
            end
        end

        local breakdown = {}
        if hitNote then table_insert(breakdown, hitNote) end
        if expNote then table_insert(breakdown, expNote) end
        for _, line in ipairs(effRes.breakdown) do
            table_insert(breakdown, line)
        end
        for _, line in ipairs(setRes.notes) do
            table_insert(breakdown, line)
        end

        local baseOut = baseScore
        local effOut = effRes.totalScore
        local setOut = setRes.netScore
        local totalOut = totalScore
        local compareOut = compareScore
        if config and config.normalizeValues then
            local nf = getScaleNormFactor(scale)
            baseOut = baseOut / nf
            effOut = effOut / nf
            setOut = setOut / nf
            totalOut = totalOut / nf
            if compareOut ~= nil then
                compareOut = compareOut / nf
            end
        end

        local bestEnchant = nil
        if itemUsable and config and config.showEnchantRecs ~= false then
            bestEnchant = Engine.GetBestEnchant(parsedItem, scale, config)
        end

        return {
            scale           = scale,
            baseScore       = baseOut,
            effectScore     = effOut,
            setDelta        = setOut,
            totalScore      = totalOut,
            compareScore    = compareOut,
            deltaPct        = deltaPct,
            isUpgrade       = isUpgrade,
            isEquipped      = isEquipped,
            usable          = itemUsable,
            usabilityNote   = (not itemUsable) and itemUnusableReason or compareNote,
            breakdown       = breakdown,
            hasUnparsed     = effRes.hasUnparsed,
            unparsedEffects = parsedItem.unparsedEffects,
            sourceTag       = effRes.sourceTag,
            bestEnchant     = bestEnchant,
        }
    end

    if tokenInfo then
        local config = Engine.GetConfig()
        local eqSnap = getEquippedSnapshot(classFile, config.ignoreEnchantsAndGems == true)
        local db = _G.OneGearDB
        local userOverrides = db and db.userOverrides or nil
        local visibleScales = Engine.GetVisibleScales()
        local classEntry = tokenInfo.classes and tokenInfo.classes[classFile] or nil

        local results = {}
        local primaryParsed = nil
        local usedFallback = false
        local pendingLoad = false

        for _, scale in ipairs(visibleScales) do
            local rewardID = nil
            if type(classEntry) == "number" then
                rewardID = classEntry
            elseif type(classEntry) == "table" then
                rewardID = classEntry[scale.key]
                    or (classEntry._byRole and classEntry._byRole[scale.role])
                    or classEntry.default
            end

            if not rewardID then
                table_insert(results, {
                    scale = scale, baseScore = 0, effectScore = 0, setDelta = 0, totalScore = 0,
                    deltaPct = 0, isUpgrade = false, isEquipped = false,
                    usable = false, usabilityNote = "Wrong Class Token",
                    breakdown = {}, hasUnparsed = false, unparsedEffects = {},
                })
            else
                local rewardLink = "item:" .. rewardID
                local liveName = Compat.GetItemInfo(rewardLink)
                local rewardParsed = liveName and getParsedCached(rewardLink, nil, classFile, nil) or nil
                local hasLiveStats = rewardParsed ~= nil
                    and rewardParsed.name ~= nil
                    and rewardParsed.equipLoc ~= nil and rewardParsed.equipLoc ~= ""
                    and next(rewardParsed.baseStats) ~= nil

                if not hasLiveStats then
                    if C_Item and C_Item.RequestLoadItemDataByID then
                        pcall(C_Item.RequestLoadItemDataByID, rewardID)
                    end
                    local fb = OG.Data and OG.Data.TokenRewardStats and OG.Data.TokenRewardStats[rewardID]
                    if fb then
                        usedFallback = true
                        rewardParsed = {
                            itemID = rewardID,
                            itemLink = rewardLink,
                            name = fb.name,
                            itemLevel = fb.ilvl or 70,
                            reqLevel = 60,
                            equipLoc = fb.equipLoc,
                            classID = 4,
                            baseStats = fb.stats or {},
                            effects = {},
                            setBonuses = {},
                            unparsedEffects = {},
                            lineCount = 1,
                            rawTextLower = "",
                        }
                    else
                        pendingLoad = true
                    end
                end

                if rewardParsed and not pendingLoad then
                    primaryParsed = primaryParsed or rewardParsed
                    local rUsable, rReason = Compat.CanClassUseItem(
                        classFile, level, rewardParsed.classID, rewardParsed.subClassID, rewardParsed.equipLoc
                    )
                    if usedFallback and rReason == "Unusable" then
                        rUsable = true
                        rReason = nil
                    end
                    local res = evaluateParsedForScale(rewardParsed, scale, rUsable, rReason, config, userOverrides, eqSnap)
                    res.tokenRewardName = rewardParsed.name
                    table_insert(res.breakdown, 1, "Token -> " .. (rewardParsed.name or ("Item " .. rewardID)))
                    table_insert(results, res)
                end
            end
        end

        if pendingLoad or #results == 0 then
            return nil
        end

        local bundle = {
            parsed = primaryParsed or {
                itemID = tokenID, itemLink = itemLink, itemLevel = 65, reqLevel = 60,
                equipLoc = "", baseStats = {}, effects = {}, setBonuses = {},
                unparsedEffects = {}, lineCount = 1, rawTextLower = "",
            },
            results = results,
        }
        if not usedFallback then
            evalCache[eqPrefix .. "1"] = bundle
        end
        return bundle
    end

    local config = Engine.GetConfig()
    local ignoreEnchants = config.ignoreEnchantsAndGems == true
    local evalLink = ignoreEnchants and Compat.StripItemEnchantsAndGems(itemLink) or itemLink
    local parsed = nil
    if ignoreEnchants and evalLink ~= itemLink then
        local cleanTip = Compat.GetHyperlinkTooltipData(evalLink)
        if cleanTip then
            local cand = getParsedCached(evalLink, cleanTip, classFile, nil)
            if isPopulatedParse(cand) then
                parsed = cand
            end
        end
    end
    if not parsed then
        parsed = getParsedCached(itemLink, tooltipData, classFile, tooltipFrame)
    end
    if not parsed or (parsed.classID ~= 2 and parsed.classID ~= 4) then
        return nil
    end
    if not parsed.equipLoc or parsed.equipLoc == "" or NON_COMBAT_EQUIP_LOCS[parsed.equipLoc] then
        return nil
    end
    if not Compat.GetCompareSlots(parsed.equipLoc, classFile, nil, parsed.subClassID) then
        return nil
    end

    local usable, unusableReason = Compat.CanClassUseItem(classFile, level, parsed.classID, parsed.subClassID, parsed.equipLoc)
    if unusableReason == "Non-combat slot" then
        return nil
    end

    local eqSnap = getEquippedSnapshot(classFile, ignoreEnchants)
    local cacheKey = itemLink .. (isEquippedInspect and "|1|" or "|0|") .. (usable and "1" or "0")
    local cachedEval = evalCache[cacheKey]
    if cachedEval then
        return cachedEval
    end

    local db = _G.OneGearDB
    local userOverrides = db and db.userOverrides or nil
    local visibleScales = Engine.GetVisibleScales()

    local results = {}
    for _, scale in ipairs(visibleScales) do
        table_insert(results, evaluateParsedForScale(parsed, scale, usable, unusableReason, config, userOverrides, eqSnap))
    end

    local out = {
        parsed  = parsed,
        results = results,
    }
    if evalCacheCount >= EVAL_CACHE_MAX then
        wipe(evalCache)
        evalCacheCount = 0
    end
    evalCacheCount = evalCacheCount + 1
    evalCache[cacheKey] = out
    return out
end

---Fast upgrade query used by bag / quest / merchant / loot green arrows.
---@param itemLink string
---@param checkPlayerLevel? boolean
---@param tooltipData? table
---@return boolean? # true (upgrade), false (not an upgrade), or nil (item data not cached yet -> retry)
function Engine.IsItemLinkUpgrade(itemLink, checkPlayerLevel, tooltipData)
    if type(itemLink) ~= "string" or itemLink == "" then return false end

    local tokenID = Compat.GetItemIDFromLink(itemLink)
    local isToken = tokenID and OG.Data and OG.Data.Tokens and OG.Data.Tokens[tokenID] ~= nil
    if not isToken then
        local _, _, _, invType, _, classID, subClassID = Compat.GetItemInfoInstant(itemLink)
        if classID ~= 2 and classID ~= 4 then
            return false
        end
        if not invType or invType == "" or NON_COMBAT_EQUIP_LOCS[invType] then
            return false
        end

        local classFile = select(1, Compat.GetPlayerClass())
        if not Compat.GetCompareSlots(invType, classFile, nil, subClassID) then
            return false
        end
        local level = Compat.GetPlayerLevel()
        local usable = Compat.CanClassUseItem(classFile, level, classID, subClassID, invType)
        if not usable then
            return false
        end
    end

    local level = Compat.GetPlayerLevel()
    local name, _, _, _, reqLevel = Compat.GetItemInfo(itemLink)
    if not name then
        return nil
    end

    if checkPlayerLevel and reqLevel and reqLevel > level then
        return false
    end

    local eval = Engine.EvaluateItem(itemLink, tooltipData, false, nil)
    if not eval or not eval.parsed or ((eval.parsed.lineCount or 0) == 0 and next(eval.parsed.baseStats) == nil) then
        return nil
    end
    if not eval.results then
        return false
    end

    local config = Engine.GetConfig()
    local minPct = config.minUpgradePercent or 0.5
    for _, res in ipairs(eval.results) do
        if res.usable and res.isUpgrade and not res.isEquipped and (res.deltaPct or 0) >= minPct then
            return true
        end
    end
    return false
end

-- Pawn v1 / OneGear v1 string import & export
local PAWN_STAT_ALIAS = {
    Dps = "MeleeDps",
    MainHandDps = "MeleeDps",
    OffHandDps = "MeleeDps",
    WeaponDps = "MeleeDps",
    MeleeDps = "MeleeDps",
    RangedDps = "RangedDps",
    Ap = "Ap",
    Rap = "Rap",
    FeralAp = "FeralAp",
    CritRating = "CritRating",
    SpellCritRating = "CritRating",
    RangedCritRating = "CritRating",
    HitRating = "HitRating",
    SpellHitRating = "HitRating",
    RangedHitRating = "HitRating",
    HasteRating = "HasteRating",
    SpellHasteRating = "HasteRating",
    MeleeHasteRating = "HasteRating",
    ExpertiseRating = "ExpertiseRating",
    MasteryRating = "MasteryRating",
    Mastery = "MasteryRating",
    Versatility = "Versatility",
    Leech = "Leech",
    Lifesteal = "Leech",
    Avoidance = "Avoidance",
    Speed = "Speed",
    MovementSpeed = "Speed",
    Socket = "Socket",
    PrismaticSocket = "Socket",
    RedSocket = "Socket",
    YellowSocket = "Socket",
    BlueSocket = "Socket",
    MetaSocket = "Socket",
    SpellDamage = "SpellDamage",
    SpellPower = "SpellDamage",
    Healing = "Healing",
    BonusHealing = "Healing",
    Mp5 = "Mp5",
    Hp5 = "Hp5",
    Strength = "Strength",
    Agility = "Agility",
    Stamina = "Stamina",
    Intellect = "Intellect",
    Spirit = "Spirit",
    Armor = "Armor",
    DefenseRating = "DefenseRating",
    DodgeRating = "DodgeRating",
    ParryRating = "ParryRating",
    BlockRating = "BlockRating",
    BlockValue = "BlockValue",
    ArmorPenetration = "ArmorPenetration",
    ArmorPenetrationRating = "ArmorPenetration",
    SpellPenetration = "SpellPenetration",
    AllResist = "AllResist",
    FireResist = "FireResist",
    FrostResist = "FrostResist",
    NatureResist = "NatureResist",
    ShadowResist = "ShadowResist",
    ArcaneResist = "ArcaneResist",
    FireSpellDamage = "FireSpellDamage",
    FrostSpellDamage = "FrostSpellDamage",
    ArcaneSpellDamage = "ArcaneSpellDamage",
    ShadowSpellDamage = "ShadowSpellDamage",
    NatureSpellDamage = "NatureSpellDamage",
    HolySpellDamage = "HolySpellDamage",
    Health = "Health",
    Mana = "Mana",
    ProcDps = "ProcDps",
    ProcHps = "ProcHps",
}

local PAWN_IGNORED_META = {
    Spec = true, Color = true, Provider = true, Unenchanted = true,
    PerCharacterOptions = true, SubType = true,
    DoNotShow1HUpgrades = true, DoNotShow2HUpgrades = true, DoNotShow2HUpgrades2 = true,
    IsPlate = true, IsMail = true, IsLeather = true, IsCloth = true,
    IsAxe = true, Is2HAxe = true, IsMace = true, Is2HMace = true,
    IsSword = true, Is2HSword = true, IsDagger = true, IsFist = true,
    IsPolearm = true, IsStaff = true, IsBow = true, IsGun = true,
    IsCrossbow = true, IsWand = true, IsThrown = true, IsShield = true,
    IsWarglaive = true,
    IsOffHand = true, IsFrill = true, IsLibram = true, IsIdol = true, IsTotem = true,
}

local function inferRole(weights)
    if (weights.Healing or 0) > (weights.SpellDamage or 0) and (weights.Healing or 0) >= 0.8 then
        return "HEALER"
    elseif (weights.SpellDamage or 0) >= 0.8 then
        return "CASTER"
    elseif (weights.DefenseRating or 0) >= 0.5 or (weights.DodgeRating or 0) >= 4.0 then
        return "TANK"
    elseif (weights.RangedDps or 0) >= 5.0 then
        return "RANGED"
    end
    return "MELEE"
end

---@param raw string
---@return boolean, table|string
function Engine.ParseImportString(raw)
    if type(raw) ~= "string" then
        return false, "Empty input"
    end
    local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
    if trimmed == "" then
        return false, "Paste a Pawn or OneGear string above"
    end
    local inner = trimmed:match("^%((.+)%)$") or trimmed

    local fmt, ver, rest = inner:match("^(%a+):%s*(v%d+):%s*(.+)$")
    if not fmt or (fmt ~= "Pawn" and fmt ~= "OneGear") then
        return false, "Expected '( Pawn: v1: ... )' or '( OneGear: v1: ... )'"
    end

    local scaleName, body = rest:match('^"([^"]+)":%s*(.+)$')
    if not scaleName or not body then
        return false, "Could not parse scale name (wrap name in quotes)"
    end

    local weights = {}
    local overrides = {}
    local importedClass = nil
    local importedRole = nil
    local statCount = 0
    local overrideCount = 0

    for token in (body .. ","):gmatch("([^,]+),") do
        local k, v = token:match("^%s*([%w_:]+)%s*=%s*([^%s]+)%s*$")
        if k and v then
            if k == "Class" then
                importedClass = v:gsub('"', ""):upper()
            elseif k == "Role" then
                importedRole = v:gsub('"', ""):upper()
            elseif PAWN_IGNORED_META[k] then
                -- Metadata / Pawn negative-usability token (handled automatically by Compat)
            elseif k:match("^Item:(%d+)$") then
                local itemID = tonumber(k:match("^Item:(%d+)$"))
                local score = tonumber(v)
                if itemID and score then
                    overrides[itemID] = score
                    overrideCount = overrideCount + 1
                end
            else
                local num = tonumber(v)
                local canonical = PAWN_STAT_ALIAS[k]
                if num and canonical then
                    if not weights[canonical] or num ~= 0 then
                        if not weights[canonical] then statCount = statCount + 1 end
                        weights[canonical] = num
                    end
                end
            end
        end
    end

    if statCount == 0 and overrideCount == 0 then
        return false, "No recognized stats or item overrides found"
    end

    local classFile = importedClass or select(1, Compat.GetPlayerClass())
    local role = importedRole or inferRole(weights)

    return true, {
        format = fmt,
        version = ver,
        label = scaleName,
        class = classFile,
        role = role,
        weights = weights,
        overrides = overrides,
        statCount = statCount,
        overrideCount = overrideCount,
    }
end

---@param raw string
---@param targetScaleKey? string
---@return boolean, string, string?
function Engine.ImportString(raw, targetScaleKey)
    local ok, parsed = Engine.ParseImportString(raw)
    if not ok then
        ---@cast parsed string
        return false, parsed
    end

    local db = _G.OneGearDB
    if not db then
        return false, "Database not ready"
    end
    db.userOverrides = db.userOverrides or {}
    db.customScales = db.customScales or {}

    for itemID, score in pairs(parsed.overrides) do
        db.userOverrides[itemID] = {
            score = score,
            note = "Imported (" .. parsed.label .. ")",
            replaceHeuristics = true,
        }
    end

    local savedKey = targetScaleKey
    if savedKey and db.customScales[savedKey] then
        db.customScales[savedKey].label = parsed.label
        db.customScales[savedKey].class = parsed.class
        db.customScales[savedKey].role = parsed.role
        db.customScales[savedKey].weights = parsed.weights
    elseif parsed.statCount > 0 then
        local customKey, slug = makeUniqueCustomKey(parsed.label)
        savedKey = customKey
        db.customScales[customKey] = {
            key = slug,
            label = parsed.label,
            class = parsed.class,
            role = parsed.role,
            weights = parsed.weights,
        }
        if _G.OneGearCharDB then
            _G.OneGearCharDB.visibleScales = _G.OneGearCharDB.visibleScales or {}
            _G.OneGearCharDB.visibleScales[customKey] = true
        end
    end

    Engine.InvalidateCache()
    return true, string_format("Imported '%s' (%d stats, %d overrides)", parsed.label, parsed.statCount, parsed.overrideCount), savedKey
end

---@param scaleKey string
---@param format? string
---@return string?
function Engine.ExportString(scaleKey, format)
    local scale = Engine.FindScale(scaleKey)
    if not scale then return nil end

    format = (format == "pawn") and "Pawn" or "OneGear"
    local parts = {}
    if format == "OneGear" then
        table_insert(parts, "Class=" .. tostring(scale.class))
        table_insert(parts, "Role=" .. tostring(scale.role))
    else
        table_insert(parts, "Class=" .. tostring(scale.class))
    end

    local keys = {}
    for k in pairs(scale.weights or {}) do
        table_insert(keys, k)
    end
    table_sort(keys)
    for _, k in ipairs(keys) do
        local v = scale.weights[k]
        if type(v) == "number" and v ~= 0 then
            local outKey = (format == "Pawn" and k == "MeleeDps") and "Dps" or k
            if format ~= "Pawn" or (k ~= "ProcDps" and k ~= "ProcHps") then
                table_insert(parts, string_format("%s=%.4g", outKey, v))
            end
        end
    end

    if format == "OneGear" and _G.OneGearDB and _G.OneGearDB.userOverrides then
        for itemID, ov in pairs(_G.OneGearDB.userOverrides) do
            if ov and ov.score then
                table_insert(parts, string_format("Item:%d=%.2f", itemID, ov.score))
            end
        end
    end

    return string_format('( %s: v1: "%s": %s )', format, scale.label, table_concat(parts, ", "))
end

---Evaluates two arbitrary items side-by-side under a chosen scale.
---@param linkA? string
---@param linkB? string
---@param scaleKey? string
---@return table?
function Engine.EvaluatePair(linkA, linkB, scaleKey)
    local classFile = select(1, Compat.GetPlayerClass())
    local scale = (scaleKey and Engine.FindScale(scaleKey, classFile)) or Engine.GetVisibleScales()[1]
    if not scale then return nil end

    local config = Engine.GetConfig()
    local ignoreEnchants = config.ignoreEnchantsAndGems == true
    local nf = config.normalizeValues and getScaleNormFactor(scale) or 1
    local db = _G.OneGearDB
    local userOverrides = db and db.userOverrides or nil

    local function evalSingle(rawLink)
        if not rawLink or rawLink == "" then return nil, false end
        local idNum = tonumber(rawLink)
        local normLink = idNum and ("item:" .. idNum) or rawLink
        local evalLink = ignoreEnchants and Compat.StripItemEnchantsAndGems(normLink) or normLink
        local parsed = nil
        if ignoreEnchants and evalLink ~= normLink then
            local cleanTip = Compat.GetHyperlinkTooltipData(evalLink)
            if cleanTip then
                local cand = getParsedCached(evalLink, cleanTip, classFile, nil)
                if isPopulatedParse(cand) then parsed = cand end
            end
        end
        if not parsed then
            parsed = getParsedCached(normLink, nil, classFile, nil)
        end
        if not parsed or not isPopulatedParse(parsed) then
            local reqID = Compat.GetItemIDFromLink(normLink)
            if reqID and C_Item and C_Item.RequestLoadItemDataByID then
                pcall(C_Item.RequestLoadItemDataByID, reqID)
            end
            return nil, true
        end
        local baseRaw = Heuristics.ScoreStats(parsed.baseStats, scale.weights)
        local effRes = Heuristics.EvaluateEffects(parsed, scale, config, userOverrides)
        local totalRaw = baseRaw + effRes.totalScore
        return {
            link = normLink,
            parsed = parsed,
            baseRaw = baseRaw,
            effRaw = effRes.totalScore,
            totalRaw = totalRaw,
            baseScore = baseRaw / nf,
            effScore = effRes.totalScore / nf,
            totalScore = totalRaw / nf,
            breakdown = effRes.breakdown or {},
        }, false
    end

    local a, pendA = evalSingle(linkA)
    local b, pendB = evalSingle(linkB)

    local statSet = {}
    local statRows = {}
    if a and a.parsed and a.parsed.baseStats then
        for k in pairs(a.parsed.baseStats) do statSet[k] = true end
    end
    if b and b.parsed and b.parsed.baseStats then
        for k in pairs(b.parsed.baseStats) do statSet[k] = true end
    end
    for k in pairs(statSet) do
        local vA = (a and a.parsed.baseStats[k]) or 0
        local vB = (b and b.parsed.baseStats[k]) or 0
        local w = (scale.weights and scale.weights[k]) or 0
        table_insert(statRows, {
            key = k,
            valA = vA,
            valB = vB,
            epA = (vA * w) / nf,
            epB = (vB * w) / nf,
            weight = w,
        })
    end
    table_sort(statRows, function(x, y)
        local mx = math_max(x.epA, x.epB)
        local my = math_max(y.epA, y.epB)
        if mx ~= my then return mx > my end
        return x.key < y.key
    end)

    local deltaPct = 0
    local winner = nil
    if a and b then
        if a.totalRaw > b.totalRaw + 0.05 then
            winner = "A"
            deltaPct = (b.totalRaw > 0.01) and (((a.totalRaw - b.totalRaw) / b.totalRaw) * 100) or 100
        elseif b.totalRaw > a.totalRaw + 0.05 then
            winner = "B"
            deltaPct = (a.totalRaw > 0.01) and (((b.totalRaw - a.totalRaw) / a.totalRaw) * 100) or 100
        else
            winner = "TIE"
        end
    end

    return {
        scale = scale,
        a = a,
        b = b,
        pending = pendA or pendB,
        stats = statRows,
        winner = winner,
        deltaPct = deltaPct,
    }
end
