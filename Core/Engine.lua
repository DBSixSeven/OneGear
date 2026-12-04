local _, OG = ...
local Compat = OG.Compat
local Parser = OG.Parser
local Heuristics = OG.Heuristics

local Engine = {}
OG.Engine = Engine

Engine.configRevision = 1
local parseCache = {}
local evalCache = {}
local equippedCache = { hash = nil, bySlot = {}, setMap = {} }
local arrowRefreshPending = false

local function scheduleArrowRefresh()
    if arrowRefreshPending then return end
    if not (OG.UpgradeArrows and OG.UpgradeArrows.RefreshAll) then return end
    if C_Timer and C_Timer.After then
        arrowRefreshPending = true
        C_Timer.After(0, function()
            arrowRefreshPending = false
            if OG.UpgradeArrows and OG.UpgradeArrows.RefreshAll then
                OG.UpgradeArrows.RefreshAll()
            end
        end)
    else
        OG.UpgradeArrows.RefreshAll()
    end
end

function Engine.InvalidateCache(skipArrows)
    Engine.configRevision = Engine.configRevision + 1
    evalCache = {}
    equippedCache.hash = nil
    if not skipArrows then
        scheduleArrowRefresh()
    end
end

function Engine.ClearAllCaches()
    parseCache = {}
    Engine.InvalidateCache()
end

Engine.DEFAULT_SETTINGS = {
    -- Heuristics
    defaultPPM = 1.5,
    burstMultiplier = 1.25,
    conditionalUptime = 0.15,
    enableSetBonuses = true,
    enableCuratedOverrides = true,
    -- Tooltip display
    detailedBreakdown = false,
    showScoreSummary = false,
    showDowngrades = false,
    showEquippedBaseline = false,
    showTooltipArrow = true,
    compactHeader = true,
    hideUnusableItems = false,
    -- Upgrade arrows
    showBagArrows = true,
    showQuestArrows = true,
    showMerchantArrows = true,
    showLootArrows = true,
    checkLevelForArrows = true,
    minUpgradePercent = 0.5,
    arrowCorner = "top_left",
    arrowScale = 1.1,
    -- Interface & Character Button
    uiTheme = "dusk",
    charButtonPosition = "auto",
}

function Engine.GetConfig()
    local db = _G.OneGearDB
    if db and db.settings then
        return db.settings
    end
    return Engine.DEFAULT_SETTINGS
end

function Engine.GetBand()
    local lvl = Compat.GetPlayerLevel()
    return (lvl >= Compat.MAX_LEVEL) and "max" or "leveling"
end

-- Build normalized scale objects for a class (built-in + custom)
function Engine.GetAvailableScales(classFile)
    classFile = classFile or select(1, Compat.GetPlayerClass())
    local band = Engine.GetBand()
    local scales = {}

    for _, spec in ipairs(OG.Data.Weights or {}) do
        if spec.class == classFile then
            local weights = spec[band] or spec.max or spec.leveling
            table.insert(scales, {
                scaleKey = spec.class .. ":" .. spec.key,
                class    = spec.class,
                key      = spec.key,
                label    = spec.label,
                role     = spec.role or "MELEE",
                band     = band,
                weights  = weights,
                colorHex = Compat.GetClassColorHex(spec.class),
                isCustom = false,
            })
        end
    end

    local db = _G.OneGearDB
    if db and db.customScales then
        local customKeys = {}
        for cKey in pairs(db.customScales) do
            table.insert(customKeys, cKey)
        end
        table.sort(customKeys)
        for _, cKey in ipairs(customKeys) do
            local cScale = db.customScales[cKey]
            if not cScale.class or cScale.class == classFile then
                table.insert(scales, {
                    scaleKey = cKey,
                    class    = cScale.class or classFile,
                    key      = cScale.key or cKey,
                    label    = cScale.label or cKey,
                    role     = cScale.role or "MELEE",
                    band     = band,
                    weights  = cScale.weights or {},
                    colorHex = cScale.colorHex or Compat.GetClassColorHex(cScale.class or classFile),
                    isCustom = true,
                })
            end
        end
    end

    return scales
end

function Engine.FindScale(scaleKey, classFile)
    for _, s in ipairs(Engine.GetAvailableScales(classFile)) do
        if s.scaleKey == scaleKey then return s end
    end
    return nil
end

function Engine.GetVisibleScales()
    local classFile = select(1, Compat.GetPlayerClass())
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
                table.insert(visible, s)
            end
        end
    end

    if #visible == 0 then
        local defaultSpec = Compat.DetectDefaultSpecKey(classFile)
        local defKey = classFile .. ":" .. defaultSpec
        if byKey[defKey] then
            table.insert(visible, byKey[defKey])
        elseif available[1] then
            table.insert(visible, available[1])
        end
    end

    return visible
end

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
    Engine.InvalidateCache()
    return true
end

local function isPopulatedParse(p)
    return p ~= nil and ((p.lineCount or 0) > 0 or next(p.baseStats) ~= nil)
end

local function getParsedCached(itemLink, tooltipData, classFile, tooltipFrame)
    if not itemLink then return nil end
    if tooltipData or tooltipFrame then
        local p = Parser.ParseItem(itemLink, tooltipData, classFile, tooltipFrame)
        if isPopulatedParse(p) then
            parseCache[itemLink] = p
        end
        return p
    end
    if parseCache[itemLink] then
        return parseCache[itemLink]
    end
    local p = Parser.ParseItem(itemLink, nil, classFile, nil)
    if isPopulatedParse(p) then
        parseCache[itemLink] = p
    end
    return p
end

local function getEquippedSnapshot(classFile)
    local parts = {}
    local links = {}
    for slot = 1, 18 do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slot) or nil
        links[slot] = link
        parts[slot] = link or "-"
    end
    local hash = table.concat(parts, "|")
    if equippedCache.hash == hash then
        return equippedCache
    end

    local bySlot = {}
    local setMap = {}
    for slot = 1, 18 do
        local link = links[slot]
        if link then
            local tipData = Compat.GetInventoryTooltipData("player", slot)
            local p = getParsedCached(link, tipData, classFile, nil)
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
    equippedCache.bySlot = bySlot
    equippedCache.setMap = setMap
    return equippedCache
end

local function scoreItemStandalone(parsed, scale, config, userOverrides)
    if not parsed then return 0 end
    local base = Heuristics.ScoreStats(parsed.baseStats, scale.weights)
    local eff = Heuristics.EvaluateEffects(parsed, scale, config, userOverrides)
    return base + eff.totalScore
end

local function computeComparison(parsed, scale, config, userOverrides, eqSnap, isEquippedInspect)
    local slots, mode = Compat.GetCompareSlots(parsed.equipLoc, scale.class, scale.key)
    if not slots then
        return 0, {}, false, nil
    end

    if isEquippedInspect then
        return nil, {}, true, nil
    end

    for _, s in ipairs(slots) do
        local eq = eqSnap.bySlot[s]
        if eq and eq.itemLink == parsed.itemLink then
            return nil, {}, true, nil
        end
    end

    if mode == "single" then
        local eq = eqSnap.bySlot[slots[1]]
        local score = scoreItemStandalone(eq, scale, config, userOverrides)
        return score, eq and { eq } or {}, false, nil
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
        if mh then sum = sum + scoreItemStandalone(mh, scale, config, userOverrides); table.insert(rep, mh) end
        if oh then sum = sum + scoreItemStandalone(oh, scale, config, userOverrides); table.insert(rep, oh) end
        return sum, rep, false, nil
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
            return 0, {}, false, "2H equipped"
        end
        local score = scoreItemStandalone(oh, scale, config, userOverrides)
        return score, oh and { oh } or {}, false, nil
    end

    return 0, {}, false, nil
end

function Engine.EvaluateItem(itemLink, tooltipData, isEquippedInspect, tooltipFrame)
    if not itemLink then return nil end

    local classFile = select(1, Compat.GetPlayerClass())
    local level = Compat.GetPlayerLevel()
    local parsed = getParsedCached(itemLink, tooltipData, classFile, tooltipFrame)
    if not parsed or not parsed.equipLoc or parsed.equipLoc == "" then
        return nil
    end

    local usable, unusableReason = Compat.CanClassUseItem(classFile, level, parsed.classID, parsed.subClassID, parsed.equipLoc)
    if unusableReason == "Non-combat slot" then
        return nil
    end

    local eqSnap = getEquippedSnapshot(classFile)
    local cacheKey = string.format("%s|%s|%s|%d|%s",
        itemLink,
        eqSnap.hash or "",
        tostring(isEquippedInspect == true),
        Engine.configRevision,
        tostring(usable)
    )
    if evalCache[cacheKey] then
        return evalCache[cacheKey]
    end

    local config = Engine.GetConfig()
    local db = _G.OneGearDB
    local userOverrides = db and db.userOverrides or nil
    local visibleScales = Engine.GetVisibleScales()

    local results = {}
    for _, scale in ipairs(visibleScales) do
        local baseScore = Heuristics.ScoreStats(parsed.baseStats, scale.weights)
        local effRes = Heuristics.EvaluateEffects(parsed, scale, config, userOverrides)
        local compareScore, replacedList, isEquipped, compareNote = computeComparison(
            parsed, scale, config, userOverrides, eqSnap, isEquippedInspect
        )
        local setRes = isEquipped
            and { netScore = 0, gained = 0, lost = 0, notes = {} }
            or Heuristics.EvaluateSetDelta(parsed, replacedList, scale, config, eqSnap.setMap)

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
            end
        end

        local breakdown = {}
        for _, line in ipairs(effRes.breakdown) do
            table.insert(breakdown, line)
        end
        for _, line in ipairs(setRes.notes) do
            table.insert(breakdown, line)
        end

        table.insert(results, {
            scale           = scale,
            baseScore       = baseScore,
            effectScore     = effRes.totalScore,
            setDelta        = setRes.netScore,
            totalScore      = totalScore,
            compareScore    = compareScore,
            deltaPct        = deltaPct,
            isUpgrade       = isUpgrade,
            isEquipped      = isEquipped,
            usable          = usable,
            usabilityNote   = (not usable) and unusableReason or compareNote,
            breakdown       = breakdown,
            hasUnparsed     = effRes.hasUnparsed,
            unparsedEffects = parsed.unparsedEffects,
            sourceTag       = effRes.sourceTag,
        })
    end

    local out = {
        parsed  = parsed,
        results = results,
    }
    evalCache[cacheKey] = out
    return out
end

-- Fast upgrade query used by bag / quest / merchant / loot green arrows.
-- Returns true (upgrade), false (not an upgrade), or nil (item data not cached yet -> retry).
function Engine.IsItemLinkUpgrade(itemLink, checkPlayerLevel, tooltipData)
    if type(itemLink) ~= "string" or itemLink == "" then return false end

    local _, _, _, invType, _, classID, subClassID = Compat.GetItemInfoInstant(itemLink)
    if classID ~= 2 and classID ~= 4 then
        return false
    end
    if not invType or invType == "" or invType == "INVTYPE_BAG" or invType == "INVTYPE_BODY" or invType == "INVTYPE_TABARD" or invType == "INVTYPE_AMMO" then
        return false
    end

    local classFile = select(1, Compat.GetPlayerClass())
    local level = Compat.GetPlayerLevel()
    local usable = Compat.CanClassUseItem(classFile, level, classID, subClassID, invType)
    if not usable then
        return false
    end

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

function Engine.ImportString(raw, targetScaleKey)
    local ok, parsed = Engine.ParseImportString(raw)
    if not ok then
        return false, parsed
    end

    local db = _G.OneGearDB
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
    return true, string.format("Imported '%s' (%d stats, %d overrides)", parsed.label, parsed.statCount, parsed.overrideCount), savedKey
end

function Engine.ExportString(scaleKey, format)
    local scale = Engine.FindScale(scaleKey)
    if not scale then return nil end

    format = (format == "pawn") and "Pawn" or "OneGear"
    local parts = {}
    if format == "OneGear" then
        table.insert(parts, "Class=" .. tostring(scale.class))
        table.insert(parts, "Role=" .. tostring(scale.role))
    else
        table.insert(parts, "Class=" .. tostring(scale.class))
    end

    local keys = {}
    for k in pairs(scale.weights or {}) do
        table.insert(keys, k)
    end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local v = scale.weights[k]
        if type(v) == "number" and v ~= 0 then
            local outKey = (format == "Pawn" and k == "MeleeDps") and "Dps" or k
            if format ~= "Pawn" or (k ~= "ProcDps" and k ~= "ProcHps") then
                table.insert(parts, string.format("%s=%.4g", outKey, v))
            end
        end
    end

    if format == "OneGear" and _G.OneGearDB and _G.OneGearDB.userOverrides then
        for itemID, ov in pairs(_G.OneGearDB.userOverrides) do
            if ov and ov.score then
                table.insert(parts, string.format("Item:%d=%.2f", itemID, ov.score))
            end
        end
    end

    return string.format('( %s: v1: "%s": %s )', format, scale.label, table.concat(parts, ", "))
end
