---@class OneGearConfig
---@field defaultPPM? number
---@field burstMultiplier? number
---@field conditionalUptime? number
---@field enableSetBonuses? boolean
---@field enableCuratedOverrides? boolean
---@field enforceStatCaps? boolean
---@field hitCapOverride? number
---@field expertiseCapOverride? number
---@field detailedBreakdown? boolean
---@field showScoreSummary? boolean
---@field showDowngrades? boolean
---@field showEquippedBaseline? boolean
---@field showTooltipArrow? boolean
---@field compactHeader? boolean
---@field hideUnusableItems? boolean
---@field showBagArrows? boolean
---@field showQuestArrows? boolean
---@field showMerchantArrows? boolean
---@field showLootArrows? boolean
---@field showRollArrows? boolean
---@field checkLevelForArrows? boolean
---@field minUpgradePercent? number
---@field arrowCorner? string
---@field arrowScale? number
---@field charButtonPosition? string
---@field showMinimapButton? boolean
---@field minimapAngle? number
---@field autoFollowSpec? boolean
---@field normalizeValues? boolean
---@field ignoreEnchantsAndGems? boolean
---@field showEnchantRecs? boolean

---@class OneGearScale
---@field scaleKey string
---@field class string
---@field key string
---@field label string
---@field role string
---@field band string
---@field bandLabel string
---@field weights table<string, number>
---@field colorHex string
---@field isCustom boolean

---@class OneGearEffect
---@field kind string
---@field rawText? string
---@field stats? table<string, number>
---@field duration? number
---@field cooldown? number
---@field ppm? number
---@field procChance? number
---@field stacks? number
---@field lowChance? boolean
---@field damageMin? number
---@field damageMax? number
---@field healMin? number
---@field healMax? number
---@field manaMin? number
---@field manaMax? number
---@field absorb? number
---@field extraAttack? number
---@field thornsDmg? number
---@field isConditional? boolean
---@field conditionalMult? number
---@field resource? string
---@field spell? string
---@field subkind? string
---@field amount? number
---@field isPercent? boolean

---@class OneGearParsedItem
---@field itemID? number
---@field itemLink string
---@field name? string
---@field quality? number
---@field itemLevel number
---@field reqLevel number
---@field equipLoc string
---@field classID? number
---@field subClassID? number
---@field setID? number
---@field setName? string
---@field setEquippedCount number
---@field setTotalCount number
---@field baseStats table<string, number>
---@field weaponSpeed? number
---@field minDmg? number
---@field maxDmg? number
---@field effects OneGearEffect[]
---@field setBonuses table[]
---@field unparsedEffects string[]
---@field effectsFromDB? boolean
---@field lineCount number
---@field rawTextLower string

---@class OneGearEvalResult
---@field scale OneGearScale
---@field baseScore number
---@field effectScore number
---@field setDelta number
---@field totalScore number
---@field compareScore? number
---@field deltaPct number
---@field isUpgrade boolean
---@field isEquipped boolean
---@field usable boolean
---@field usabilityNote? string
---@field breakdown string[]
---@field hasUnparsed boolean
---@field unparsedEffects string[]
---@field sourceTag? string
---@field tokenRewardName? string
---@field bestEnchant? table

---@class OneGearEvalBundle
---@field parsed OneGearParsedItem
---@field results OneGearEvalResult[]

---@class OneGearDB
---@field version? string
---@field settings? OneGearConfig
---@field customScales? table<string, table>
---@field userOverrides? table<number, table>
---@field latestSeenVersion? string
---@field diag? table

---@class OneGearCharDB
---@field initialized? boolean
---@field visibleScales? table<string, boolean>
---@field specScales? table<string, table<string, boolean>>
---@field activeSpecProfile? string

---@class OneGearAddon
---@field ADDON_NAME string
---@field VERSION string
---@field LOCALE? string
---@field SettingsCategoryID? number
---@field Compat table
---@field L table<string, string>
---@field Data table
---@field Parser table
---@field Heuristics table
---@field Engine table
---@field Tooltip table
---@field UpgradeArrows table
---@field VersionCheck table
---@field LOGO_TEXTURE string
---@field UI table
---@field CharacterButton table
---@field MinimapButton table
---@field BlizzardSettings table

---@type string, OneGearAddon
local ADDON_NAME, OG = ...

local type = type
local tonumber = tonumber
local select = select
local pcall = pcall
local ipairs = ipairs
local math_floor = math.floor
local string_format = string.format
local string_sub = string.sub
local string_match = string.match

OG.ADDON_NAME = ADDON_NAME
OG.VERSION = "1.1.12"
OG.LOGO_TEXTURE = "Interface\\AddOns\\OneGear\\Textures\\Logo"

local Compat = {}
OG.Compat = Compat

local buildNumber = 0
if GetBuildInfo then
    local _, _, _, toc = GetBuildInfo()
    buildNumber = tonumber(toc) or 0
end

Compat.BUILD_NUMBER = buildNumber
Compat.IS_FOREVER = (WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT)
    or (buildNumber >= 16000 and buildNumber < 20000)
Compat.IS_RETAIL = (WOW_PROJECT_MAINLINE ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE)
    or (buildNumber >= 100000)
Compat.FLAVOR = Compat.IS_FOREVER and "forever" or (Compat.IS_RETAIL and "retail" or "classic")
Compat.MAX_LEVEL = Compat.IS_FOREVER and 60
    or (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion())
    or (GetMaxPlayerLevel and GetMaxPlayerLevel())
    or (Compat.IS_RETAIL and 90 or 60)
Compat.LOCALE = (GetLocale and GetLocale()) or "enUS"
Compat.IS_ENGLISH = (Compat.LOCALE == "enUS" or Compat.LOCALE == "enGB")
Compat.USES_TOOLTIP_PROCESSOR = (
    TooltipDataProcessor ~= nil
    and TooltipDataProcessor.AddTooltipPostCall ~= nil
    and Enum ~= nil
    and Enum.TooltipDataType ~= nil
    and Enum.TooltipDataType.Item ~= nil
)

-- Bind WoW C_* / legacy globals once at load time for zero-branch hot-path dispatch
local apiGetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local apiGetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local apiModernGetItemStats = C_Item and C_Item.GetItemStats
local apiLegacyGetItemStats = GetItemStats
local apiGetDetailedItemLevelInfo = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
local apiGetContainerNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
local apiGetContainerItemLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
local apiGetHyperlink = C_TooltipInfo and C_TooltipInfo.GetHyperlink
local apiGetInventoryItem = C_TooltipInfo and C_TooltipInfo.GetInventoryItem
local apiGetBagItem = C_TooltipInfo and C_TooltipInfo.GetBagItem
local apiGetLootRollItem = C_TooltipInfo and C_TooltipInfo.GetLootRollItem
local apiGetQuestLogItem = C_TooltipInfo and C_TooltipInfo.GetQuestLogItem
local apiGetQuestItem = C_TooltipInfo and C_TooltipInfo.GetQuestItem

local issecretvalue = _G.issecretvalue

-- Secret-value guards (WoW 12.x / Forever 16001+)
---@param val any
---@return boolean
function Compat.IsSecret(val)
    return issecretvalue ~= nil and issecretvalue(val) == true
end

---@param val any
---@return string?
function Compat.SafeText(val)
    if issecretvalue ~= nil and issecretvalue(val) == true then return nil end
    if type(val) ~= "string" or val == "" then return nil end
    return val
end

---@param val any
---@return number?
function Compat.SafeNumber(val)
    if issecretvalue ~= nil and issecretvalue(val) == true then return nil end
    if type(val) == "number" then return val end
    return tonumber(val)
end

-- Item API wrappers
function Compat.GetItemInfo(item)
    if apiGetItemInfo then
        return apiGetItemInfo(item)
    end
end

function Compat.GetItemInfoInstant(item)
    if apiGetItemInfoInstant then
        return apiGetItemInfoInstant(item)
    end
end

---@param itemLink string
---@param statTable? table
---@return table
function Compat.GetItemStats(itemLink, statTable)
    if apiModernGetItemStats then
        return apiModernGetItemStats(itemLink) or (statTable or {})
    elseif apiLegacyGetItemStats then
        return apiLegacyGetItemStats(itemLink, statTable) or (statTable or {})
    end
    return statTable or {}
end

---@param item string|number
---@return number?
function Compat.GetDetailedItemLevelInfo(item)
    if apiGetDetailedItemLevelInfo then
        local ilvl = apiGetDetailedItemLevelInfo(item)
        return ilvl
    end
    local _, _, _, ilvl = Compat.GetItemInfo(item)
    return ilvl
end

---@param itemLink string|number
---@return number?
function Compat.GetItemIDFromLink(itemLink)
    if type(itemLink) == "number" then return itemLink end
    if type(itemLink) ~= "string" then return nil end
    local id = string_match(itemLink, "item:(%d+)")
    if id then return tonumber(id) end
    local instantID = Compat.GetItemInfoInstant(itemLink)
    return instantID
end

---Returns a copy of `itemLink` with enchantID and gemID1..4 zeroed out.
---@param itemLink string
---@return string
function Compat.StripItemEnchantsAndGems(itemLink)
    if type(itemLink) ~= "string" or itemLink == "" then return itemLink end
    local prefix, id, _, _, _, _, _, rest = string_match(itemLink, "^(.*|Hitem:)(%d+):([^:]*):([^:]*):([^:]*):([^:]*):([^:]*):(.*)$")
    if prefix and id and rest then
        return prefix .. id .. ":0:0:0:0:0:" .. rest
    end
    local p2, id2, _, _, _, _, _, rest2 = string_match(itemLink, "^(item:)(%d+):([^:]*):([^:]*):([^:]*):([^:]*):([^:]*):(.*)$")
    if p2 and id2 and rest2 then
        return p2 .. id2 .. ":0:0:0:0:0:" .. rest2
    end
    return itemLink
end

-- Tooltip API wrappers
---@param link string
---@return table?
function Compat.GetHyperlinkTooltipData(link)
    if apiGetHyperlink then
        return apiGetHyperlink(link)
    end
    return nil
end

---@param unit string
---@param slot number
---@return table?
function Compat.GetInventoryTooltipData(unit, slot)
    if apiGetInventoryItem then
        return apiGetInventoryItem(unit, slot)
    end
    return nil
end

---@param bag number
---@param slot number
---@return table?
function Compat.GetBagTooltipData(bag, slot)
    if apiGetBagItem then
        return apiGetBagItem(bag, slot)
    end
    return nil
end

---@param rollID number?
---@return table?
function Compat.GetLootRollTooltipData(rollID)
    if apiGetLootRollItem and rollID then
        return apiGetLootRollItem(rollID)
    end
    return nil
end

---@param isLog boolean
---@param rewardType string
---@param index number?
---@return table?
function Compat.GetQuestTooltipData(isLog, rewardType, index)
    if not index then return nil end
    if isLog then
        if apiGetQuestLogItem then
            return apiGetQuestLogItem(rewardType, index)
        end
    elseif apiGetQuestItem then
        return apiGetQuestItem(rewardType, index)
    end
    return nil
end

---@param bag number
---@return number
function Compat.GetContainerNumSlots(bag)
    if apiGetContainerNumSlots then
        return apiGetContainerNumSlots(bag) or 0
    end
    return 0
end

---@param bag number
---@param slot number
---@return string?
function Compat.GetContainerItemLink(bag, slot)
    if apiGetContainerItemLink then
        return apiGetContainerItemLink(bag, slot)
    end
    return nil
end

local tooltipHookRegistered = false
---@param callback fun(tooltip: table, data: table?)
function Compat.RegisterItemTooltipHook(callback)
    if tooltipHookRegistered then return end
    tooltipHookRegistered = true

    if Compat.USES_TOOLTIP_PROCESSOR then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            callback(tooltip, data)
        end)
        return
    end

    -- Legacy fallback
    local tips = { GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }
    for _, tip in ipairs(tips) do
        if tip and tip.HookScript then
            tip:HookScript("OnTooltipSetItem", function(t)
                callback(t, nil)
            end)
        end
    end
end

-- Class & Talent/Spec detection
local TALENT_TAB_TO_SPEC = {
    WARRIOR     = { "arms", "fury", "protection" },
    PALADIN     = { "holy", "protection", "retribution" },
    HUNTER      = { "beast_mastery", "marksmanship", "survival" },
    ROGUE       = { "assassination", Compat.IS_RETAIL and "outlaw" or "combat", "subtlety" },
    PRIEST      = { "discipline", "holy", "shadow" },
    DEATHKNIGHT = { "blood", "frost", "unholy" },
    SHAMAN      = { "elemental", "enhancement", "restoration" },
    MAGE        = { "arcane", "fire", "frost" },
    WARLOCK     = { "affliction", "demonology", "destruction" },
    MONK        = { "brewmaster", "mistweaver", "windwalker" },
    DRUID       = Compat.IS_RETAIL and { "balance", "feral", "guardian", "restoration" } or { "balance", "feral", "restoration" },
    DEMONHUNTER = { "havoc", "vengeance", "devourer" },
    EVOKER      = { "devastation", "preservation", "augmentation" },
}

local RETAIL_SPEC_ID_TO_KEY = {
    [71]   = "arms",          [72]   = "fury",          [73]   = "protection",
    [65]   = "holy",          [66]   = "protection",    [70]   = "retribution",
    [253]  = "beast_mastery", [254]  = "marksmanship",  [255]  = "survival",
    [259]  = "assassination", [260]  = "outlaw",        [261]  = "subtlety",
    [256]  = "discipline",    [257]  = "holy",          [258]  = "shadow",
    [250]  = "blood",         [251]  = "frost",         [252]  = "unholy",
    [262]  = "elemental",     [263]  = "enhancement",   [264]  = "restoration",
    [62]   = "arcane",        [63]   = "fire",          [64]   = "frost",
    [265]  = "affliction",    [266]  = "demonology",    [267]  = "destruction",
    [268]  = "brewmaster",    [270]  = "mistweaver",    [269]  = "windwalker",
    [102]  = "balance",       [103]  = "feral",         [104]  = "guardian",    [105] = "restoration",
    [577]  = "havoc",         [581]  = "vengeance",     [1480] = "devourer",
    [1467] = "devastation",   [1468] = "preservation",  [1473] = "augmentation",
}

local DEFAULT_CLASS_SPEC = {
    WARRIOR     = "arms",
    PALADIN     = "retribution",
    HUNTER      = "beast_mastery",
    ROGUE       = Compat.IS_RETAIL and "assassination" or "combat",
    PRIEST      = "shadow",
    DEATHKNIGHT = "frost",
    SHAMAN      = "enhancement",
    MAGE        = "frost",
    WARLOCK     = "affliction",
    MONK        = "windwalker",
    DRUID       = "feral",
    DEMONHUNTER = "havoc",
    EVOKER      = "devastation",
}

---@return string, string
function Compat.GetPlayerClass()
    if UnitClass then
        local localized, classFile = UnitClass("player")
        return classFile or "PALADIN", localized or "Paladin"
    end
    return "PALADIN", "Paladin"
end

---@return number
function Compat.GetPlayerLevel()
    if UnitLevel then
        return UnitLevel("player") or 1
    end
    return 1
end

---@param classFile? string
---@return string
function Compat.DetectDefaultSpecKey(classFile)
    classFile = classFile or select(1, Compat.GetPlayerClass())
    local tabs = TALENT_TAB_TO_SPEC[classFile]

    -- Retail GetSpecialization if present
    if GetSpecialization then
        local ok, idx = pcall(GetSpecialization)
        if ok and type(idx) == "number" and idx >= 1 then
            if GetSpecializationInfo then
                local okId, specID = pcall(GetSpecializationInfo, idx)
                if okId and type(specID) == "number" and RETAIL_SPEC_ID_TO_KEY[specID] then
                    return RETAIL_SPEC_ID_TO_KEY[specID]
                end
            end
            if tabs and tabs[idx] then
                return tabs[idx]
            end
        end
    end

    -- Forever talent tabs
    if GetNumTalentTabs and GetTalentTabInfo then
        local okNum, numTabs = pcall(GetNumTalentTabs)
        if okNum and type(numTabs) == "number" and numTabs > 0 then
            local bestTab, bestPoints = nil, 0
            for i = 1, numTabs do
                local okInfo, _, _, r3, _, r5 = pcall(GetTalentTabInfo, i)
                if okInfo then
                    -- Forever/Classic returns pointsSpent in either 3rd or 5th return value
                    local pts = tonumber(r3) or tonumber(r5)
                    if pts and pts > bestPoints then
                        bestPoints = pts
                        bestTab = i
                    end
                end
            end
            if bestTab and bestPoints > 0 and tabs and tabs[bestTab] then
                return tabs[bestTab]
            end
        end
    end

    return DEFAULT_CLASS_SPEC[classFile] or "retribution"
end

---Returns a stable profile key for the currently active specialization or dual-spec slot.
---@param classFile? string
---@return string
function Compat.GetActiveSpecProfileKey(classFile)
    if not Compat.IS_RETAIL then
        local numGroups = 1
        if GetNumTalentGroups then
            local ok, n = pcall(GetNumTalentGroups)
            if ok and type(n) == "number" and n > 1 then
                numGroups = n
            end
        elseif GetNumSpecGroups then
            local ok, n = pcall(GetNumSpecGroups)
            if ok and type(n) == "number" and n > 1 then
                numGroups = n
            end
        end

        if numGroups > 1 then
            local activeGroup = nil
            if GetActiveTalentGroup then
                local ok, g = pcall(GetActiveTalentGroup)
                if ok and type(g) == "number" and g >= 1 then
                    activeGroup = g
                end
            elseif GetActiveSpecGroup then
                local ok, g = pcall(GetActiveSpecGroup)
                if ok and type(g) == "number" and g >= 1 then
                    activeGroup = g
                end
            end
            if activeGroup then
                return "group:" .. activeGroup
            end
        end
    end

    return "spec:" .. Compat.DetectDefaultSpecKey(classFile)
end

-- Item usability & dual-wield rules
local CLASS_ITEM_WEAPON = (Enum and Enum.ItemClass and Enum.ItemClass.Weapon) or 2
local CLASS_ITEM_ARMOR  = (Enum and Enum.ItemClass and Enum.ItemClass.Armor) or 4

Compat.NON_COMBAT_EQUIP_LOCS = {
    INVTYPE_NON_EQUIP        = true,
    INVTYPE_NON_EQUIP_IGNORE = true,
    INVTYPE_BAG              = true,
    INVTYPE_BODY             = true,
    INVTYPE_TABARD           = true,
    INVTYPE_AMMO             = true,
}
local NON_COMBAT_EQUIP_LOCS = Compat.NON_COMBAT_EQUIP_LOCS

---Fast-path check using GetItemInfoInstant so non-combat items skip tooltip queries entirely.
---@param itemLink any
---@return boolean
function Compat.IsCombatGearLink(itemLink)
    if type(itemLink) ~= "string" or itemLink == "" then return false end
    ---@cast itemLink string
    local tokens = OG.Data and OG.Data.Tokens
    if tokens then
        local id = Compat.GetItemIDFromLink(itemLink)
        if id and tokens[id] then
            return true
        end
    end
    local _, _, _, invType, _, classID = Compat.GetItemInfoInstant(itemLink)
    if classID ~= CLASS_ITEM_WEAPON and classID ~= CLASS_ITEM_ARMOR then
        return false
    end
    if not invType or invType == "" or NON_COMBAT_EQUIP_LOCS[invType] then
        return false
    end
    if Compat.IS_RETAIL and invType == "INVTYPE_RELIC" then
        return false
    end
    return true
end

-- Armor subclass IDs
local ARMOR_MISC    = 0
local ARMOR_CLOTH   = 1
local ARMOR_LEATHER = 2
local ARMOR_MAIL    = 3
local ARMOR_PLATE   = 4
local ARMOR_SHIELD  = 6
local ARMOR_LIBRAM  = 7
local ARMOR_IDOL    = 8
local ARMOR_TOTEM   = 9

local ARMOR_TIER_NAMES = {
    [ARMOR_CLOTH]   = "Cloth",
    [ARMOR_LEATHER] = "Leather",
    [ARMOR_MAIL]    = "Mail",
    [ARMOR_PLATE]   = "Plate",
}

-- Weapon subclass IDs
local WEAP = {
    AXE_1H   = 0,
    AXE_2H   = 1,
    BOW      = 2,
    GUN      = 3,
    MACE_1H  = 4,
    MACE_2H  = 5,
    POLEARM   = 6,
    SWORD_1H  = 7,
    SWORD_2H  = 8,
    WARGLAIVE = 9,
    STAFF     = 10,
    FIST      = 13,
    MISC      = 14,
    DAGGER    = 15,
    THROWN    = 16,
    CROSSBOW  = 18,
    WAND      = 19,
    FISHPOLE  = 20,
}

local USABLE_WEAPONS = {
    WARRIOR     = { [0]=1,[1]=1,[2]=1,[3]=1,[4]=1,[5]=1,[6]=1,[7]=1,[8]=1,[10]=1,[13]=1,[14]=1,[15]=1,[16]=1,[18]=1 },
    PALADIN     = { [0]=1,[1]=1,[4]=1,[5]=1,[6]=1,[7]=1,[8]=1,[14]=1 },
    HUNTER      = { [0]=1,[1]=1,[2]=1,[3]=1,[6]=1,[7]=1,[8]=1,[10]=1,[13]=1,[14]=1,[15]=1,[16]=1,[18]=1 },
    ROGUE       = { [0]=Compat.IS_RETAIL and 1 or nil,[2]=1,[3]=1,[4]=1,[7]=1,[13]=1,[14]=1,[15]=1,[16]=1,[18]=1 },
    PRIEST      = { [4]=1,[10]=1,[14]=1,[15]=1,[19]=1 },
    DEATHKNIGHT = { [0]=1,[1]=1,[4]=1,[5]=1,[6]=1,[7]=1,[8]=1,[14]=1 },
    SHAMAN      = { [0]=1,[1]=1,[4]=1,[5]=1,[10]=1,[13]=1,[14]=1,[15]=1 },
    MAGE        = { [7]=1,[10]=1,[14]=1,[15]=1,[19]=1 },
    WARLOCK     = { [7]=1,[10]=1,[14]=1,[15]=1,[19]=1 },
    MONK        = { [0]=1,[4]=1,[6]=1,[7]=1,[10]=1,[13]=1,[14]=1 },
    DRUID       = { [4]=1,[5]=1,[6]=1,[10]=1,[13]=1,[14]=1,[15]=1 },
    DEMONHUNTER = { [0]=1,[7]=1,[9]=1,[13]=1,[14]=1 },
    EVOKER      = { [0]=1,[1]=1,[4]=1,[5]=1,[7]=1,[8]=1,[10]=1,[13]=1,[14]=1,[15]=1 },
}

local SHIELD_CLASSES = { WARRIOR = true, PALADIN = true, SHAMAN = true }

local RELIC_CLASS = {
    [ARMOR_LIBRAM] = "PALADIN",
    [ARMOR_IDOL]   = "DRUID",
    [ARMOR_TOTEM]  = "SHAMAN",
}

local MAX_ARMOR_TIER = {
    MAGE        = ARMOR_CLOTH,
    PRIEST      = ARMOR_CLOTH,
    WARLOCK     = ARMOR_CLOTH,
    ROGUE       = ARMOR_LEATHER,
    MONK        = ARMOR_LEATHER,
    DRUID       = ARMOR_LEATHER,
    DEMONHUNTER = ARMOR_LEATHER,
    HUNTER      = ARMOR_MAIL,
    SHAMAN      = ARMOR_MAIL,
    EVOKER      = ARMOR_MAIL,
    WARRIOR     = ARMOR_PLATE,
    PALADIN     = ARMOR_PLATE,
    DEATHKNIGHT = ARMOR_PLATE,
}

---@param classFile string
---@param level number
---@param classID? number
---@param subClassID? number
---@param equipLoc? string
---@return boolean, string?
function Compat.CanClassUseItem(classFile, level, classID, subClassID, equipLoc)
    if not equipLoc or equipLoc == "" or NON_COMBAT_EQUIP_LOCS[equipLoc] then
        return false, "Non-combat slot"
    end
    if Compat.IS_RETAIL and equipLoc == "INVTYPE_RELIC" then
        return false, "Non-combat slot"
    end
    if classID ~= CLASS_ITEM_ARMOR and classID ~= CLASS_ITEM_WEAPON then
        return false, "Non-combat slot"
    end

    if classID == CLASS_ITEM_ARMOR then
        -- Cloaks have Cloth subclass in API but are usable by all classes.
        if equipLoc == "INVTYPE_CLOAK" or subClassID == ARMOR_MISC then
            return true, nil
        end
        if subClassID == ARMOR_SHIELD then
            if SHIELD_CLASSES[classFile] then
                return true, nil
            end
            return false, "Shield"
        end
        if RELIC_CLASS[subClassID] then
            if Compat.IS_RETAIL then
                return false, "Non-combat slot"
            end
            if RELIC_CLASS[subClassID] == classFile then
                return true, nil
            end
            return false, "Class Relic"
        end
        local maxTier = MAX_ARMOR_TIER[classFile] or ARMOR_CLOTH
        if subClassID and subClassID >= ARMOR_CLOTH and subClassID <= ARMOR_PLATE then
            if subClassID > maxTier then
                return false, ARMOR_TIER_NAMES[subClassID] or "Unusable"
            end
            if Compat.IS_RETAIL then
                if subClassID < maxTier then
                    return false, "Wrong Armor"
                end
            elseif (level or 1) < 40 then
                if subClassID == ARMOR_PLATE then
                    return false, "Level 40+ Plate"
                elseif subClassID == ARMOR_MAIL and (classFile == "HUNTER" or classFile == "SHAMAN") then
                    return false, "Level 40+ Mail"
                end
            end
        end
        return true, nil
    elseif classID == CLASS_ITEM_WEAPON then
        if subClassID == WEAP.FISHPOLE then
            return false, "Fishing Pole"
        end
        local allowed = USABLE_WEAPONS[classFile]
        if allowed and subClassID ~= nil and not allowed[subClassID] then
            return false, "Unusable Weapon"
        end
        return true, nil
    end

    return false, "Non-combat slot"
end

---@param classFile string
---@param specKey? string
---@return boolean
function Compat.CanClassDualWield(classFile, specKey)
    if Compat.IS_RETAIL then
        if classFile == "ROGUE" or classFile == "DEMONHUNTER" then
            return true
        end
        if classFile == "MONK" and (specKey == "windwalker" or specKey == "brewmaster") then
            return true
        end
        if classFile == "DEATHKNIGHT" and specKey == "frost" then
            return true
        end
        if classFile == "SHAMAN" and specKey == "enhancement" then
            return true
        end
        if classFile == "WARRIOR" and specKey == "fury" then
            return true
        end
        return false
    end

    if classFile == "ROGUE" or classFile == "HUNTER" then
        return true
    end
    if classFile == "WARRIOR" and specKey == "fury" then
        return true
    end
    if classFile == "SHAMAN" and (specKey == "enhancement" or specKey == "enhancement_tank") then
        return true
    end
    return false
end

---@param classFile string
---@param specKey? string
---@return boolean
function Compat.CanDualWield2H(classFile, specKey)
    return Compat.IS_RETAIL and classFile == "WARRIOR" and specKey == "fury"
end

-- Pre-allocated immutable slot arrays (zero allocation on hot paths)
local SLOTS_16_17 = { 16, 17 }
local SLOTS_11_12 = { 11, 12 }
local SLOTS_13_14 = { 13, 14 }
local SLOTS_16    = { 16 }
local SLOTS_17    = { 17 }

local SINGLE_SLOT_ARRAYS = {
    INVTYPE_HEAD        = { 1 },
    INVTYPE_NECK        = { 2 },
    INVTYPE_SHOULDER    = { 3 },
    INVTYPE_CHEST       = { 5 },
    INVTYPE_ROBE        = { 5 },
    INVTYPE_WAIST       = { 6 },
    INVTYPE_LEGS        = { 7 },
    INVTYPE_FEET        = { 8 },
    INVTYPE_WRIST       = { 9 },
    INVTYPE_HAND        = { 10 },
    INVTYPE_CLOAK       = { 15 },
    INVTYPE_RANGED      = { 18 },
    INVTYPE_RANGEDRIGHT = { 18 },
    INVTYPE_THROWN      = { 18 },
    INVTYPE_RELIC       = { 18 },
}

---Returns static slots array and comparison mode: "single", "pair", "2h", "2h_dw", "1h_dw", "offhand"
---@param equipLoc? string
---@param classFile string
---@param specKey? string
---@param subClassID? number
---@return number[]?, string?
function Compat.GetCompareSlots(equipLoc, classFile, specKey, subClassID)
    if not equipLoc or equipLoc == "" then return nil, nil end
    if Compat.IS_RETAIL then
        if equipLoc == "INVTYPE_RELIC" or equipLoc == "INVTYPE_THROWN" then
            return nil, nil
        elseif equipLoc == "INVTYPE_RANGED" then
            return SLOTS_16_17, "2h"
        elseif equipLoc == "INVTYPE_RANGEDRIGHT" then
            if subClassID == WEAP.WAND then
                return SLOTS_16, "single"
            end
            return SLOTS_16_17, "2h"
        elseif equipLoc == "INVTYPE_2HWEAPON" then
            if Compat.CanDualWield2H(classFile, specKey) then
                return SLOTS_16_17, "2h_dw"
            end
            return SLOTS_16_17, "2h"
        end
    end
    local single = SINGLE_SLOT_ARRAYS[equipLoc]
    if single then
        return single, "single"
    elseif equipLoc == "INVTYPE_FINGER" then
        return SLOTS_11_12, "pair"
    elseif equipLoc == "INVTYPE_TRINKET" then
        return SLOTS_13_14, "pair"
    elseif equipLoc == "INVTYPE_2HWEAPON" then
        return SLOTS_16_17, "2h"
    elseif equipLoc == "INVTYPE_WEAPONMAINHAND" then
        return SLOTS_16, "single"
    elseif equipLoc == "INVTYPE_WEAPON" then
        if Compat.CanClassDualWield(classFile, specKey) then
            return SLOTS_16_17, "1h_dw"
        end
        return SLOTS_16, "single"
    elseif equipLoc == "INVTYPE_WEAPONOFFHAND" or equipLoc == "INVTYPE_SHIELD" or equipLoc == "INVTYPE_HOLDABLE" then
        return SLOTS_17, "offhand"
    end
    return nil, nil
end

local FALLBACK_CLASS_COLORS = {
    WARRIOR     = "c79c6e",
    PALADIN     = "f58cba",
    HUNTER      = "abd473",
    ROGUE       = "fff569",
    PRIEST      = "ffffff",
    DEATHKNIGHT = "c41e3a",
    SHAMAN      = "0070de",
    MAGE        = "3fc7eb",
    WARLOCK     = "8788ee",
    MONK        = "00ff98",
    DRUID       = "ff7d0a",
    DEMONHUNTER = "a330c9",
    EVOKER      = "33937f",
}

---@param classFile? string
---@return string
function Compat.GetClassColorHex(classFile)
    if RAID_CLASS_COLORS and classFile and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        if c.colorStr then
            return string_sub(c.colorStr, 3)
        end
        return string_format("%02x%02x%02x", math_floor(c.r * 255), math_floor(c.g * 255), math_floor(c.b * 255))
    end
    return FALLBACK_CLASS_COLORS[classFile] or "ffffff"
end
