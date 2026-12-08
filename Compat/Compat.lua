local ADDON_NAME, OG = ...

OG.ADDON_NAME = ADDON_NAME
OG.VERSION = "1.1.0"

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
Compat.IS_MOP = (not Compat.IS_FOREVER and not Compat.IS_RETAIL)
    and ((WOW_PROJECT_MISTS_CLASSIC ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC)
        or (buildNumber >= 50000 and buildNumber < 60000))
Compat.IS_TBC = (not Compat.IS_FOREVER and not Compat.IS_RETAIL and not Compat.IS_MOP)
    and ((WOW_PROJECT_BURNING_CRUSADE_CLASSIC ~= nil and WOW_PROJECT_ID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC)
        or (buildNumber >= 20000 and buildNumber < 30000))
Compat.IS_CLASSIC_ERA = (not Compat.IS_FOREVER and not Compat.IS_RETAIL and not Compat.IS_MOP and not Compat.IS_TBC)

Compat.SEASON_ID = (C_Seasons and C_Seasons.GetActiveSeason and C_Seasons.GetActiveSeason()) or 0
local sodEnum = Enum and Enum.SeasonID and Enum.SeasonID.SeasonOfDiscovery
Compat.IS_SOD = Compat.IS_CLASSIC_ERA and ((sodEnum ~= nil and Compat.SEASON_ID == sodEnum) or Compat.SEASON_ID == 2)
Compat.IS_HARDCORE = (C_GameRules and C_GameRules.IsHardcoreActive and C_GameRules.IsHardcoreActive() == true) or false

Compat.HAS_MODERN_SPECS = Compat.IS_RETAIL or Compat.IS_MOP
Compat.HAS_RANGED_SLOT = Compat.IS_FOREVER or Compat.IS_CLASSIC_ERA or Compat.IS_TBC
Compat.USES_COMBAT_RATINGS = Compat.IS_TBC or Compat.IS_MOP or Compat.IS_RETAIL

Compat.FLAVOR = Compat.IS_FOREVER and "forever"
    or (Compat.IS_RETAIL and "retail"
    or (Compat.IS_MOP and "mop"
    or (Compat.IS_TBC and (Compat.IS_HARDCORE and "tbc_hardcore" or "tbc")
    or (Compat.IS_SOD and "sod"
    or (Compat.IS_HARDCORE and "classic_hardcore" or "classic_era")))))

Compat.MAX_LEVEL = (Compat.IS_FOREVER or Compat.IS_CLASSIC_ERA) and 60
    or (Compat.IS_TBC and 70)
    or (Compat.IS_MOP and 90)
    or (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion())
    or (GetMaxPlayerLevel and GetMaxPlayerLevel())
    or 90
Compat.LOCALE = (GetLocale and GetLocale()) or "enUS"
Compat.IS_ENGLISH = (Compat.LOCALE == "enUS" or Compat.LOCALE == "enGB")

-- Secret-value guards (WoW 12.x / Forever 16001+)
function Compat.IsSecret(val)
    return issecretvalue ~= nil and issecretvalue(val) == true
end

function Compat.SafeText(val)
    if Compat.IsSecret(val) then return nil end
    if type(val) ~= "string" or val == "" then return nil end
    return val
end

function Compat.SafeNumber(val)
    if Compat.IsSecret(val) then return nil end
    if type(val) == "number" then return val end
    return tonumber(val)
end

-- Item API wrappers
function Compat.GetItemInfo(item)
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(item)
    elseif GetItemInfo then
        return GetItemInfo(item)
    end
end

function Compat.GetItemInfoInstant(item)
    if C_Item and C_Item.GetItemInfoInstant then
        return C_Item.GetItemInfoInstant(item)
    elseif GetItemInfoInstant then
        return GetItemInfoInstant(item)
    end
end

function Compat.GetItemStats(itemLink, statTable)
    if C_Item and C_Item.GetItemStats then
        return C_Item.GetItemStats(itemLink, statTable)
    elseif GetItemStats then
        return GetItemStats(itemLink, statTable)
    end
    return statTable or {}
end

function Compat.GetDetailedItemLevelInfo(item)
    if C_Item and C_Item.GetDetailedItemLevelInfo then
        return C_Item.GetDetailedItemLevelInfo(item)
    elseif GetDetailedItemLevelInfo then
        return GetDetailedItemLevelInfo(item)
    end
    local _, _, _, ilvl = Compat.GetItemInfo(item)
    return ilvl
end

function Compat.GetItemIDFromLink(itemLink)
    if type(itemLink) == "number" then return itemLink end
    if type(itemLink) ~= "string" then return nil end
    local id = itemLink:match("item:(%d+)")
    if id then return tonumber(id) end
    local instantID = Compat.GetItemInfoInstant(itemLink)
    return instantID
end

-- Tooltip API wrappers
function Compat.GetHyperlinkTooltipData(link)
    if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
        return C_TooltipInfo.GetHyperlink(link)
    end
    return nil
end

function Compat.GetInventoryTooltipData(unit, slot)
    if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
        return C_TooltipInfo.GetInventoryItem(unit, slot)
    end
    return nil
end

function Compat.GetBagTooltipData(bag, slot)
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        return C_TooltipInfo.GetBagItem(bag, slot)
    end
    return nil
end

function Compat.GetLootRollTooltipData(rollID)
    if C_TooltipInfo and C_TooltipInfo.GetLootRollItem and rollID then
        return C_TooltipInfo.GetLootRollItem(rollID)
    end
    return nil
end

function Compat.GetQuestTooltipData(isLog, rewardType, index)
    if not C_TooltipInfo or not index then return nil end
    if isLog and C_TooltipInfo.GetQuestLogItem then
        return C_TooltipInfo.GetQuestLogItem(rewardType, index)
    elseif (not isLog) and C_TooltipInfo.GetQuestItem then
        return C_TooltipInfo.GetQuestItem(rewardType, index)
    end
    return nil
end

function Compat.GetContainerNumSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag) or 0
    elseif GetContainerNumSlots then
        return GetContainerNumSlots(bag) or 0
    end
    return 0
end

function Compat.GetContainerItemLink(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(bag, slot)
    elseif GetContainerItemLink then
        return GetContainerItemLink(bag, slot)
    end
    return nil
end

local tooltipHookRegistered = false
function Compat.RegisterItemTooltipHook(callback)
    if tooltipHookRegistered then return end
    tooltipHookRegistered = true

    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            callback(tooltip, data)
        end)
        return
    end

    -- Legacy Classic fallback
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
    DRUID       = Compat.HAS_MODERN_SPECS and { "balance", "feral", "guardian", "restoration" } or { "balance", "feral", "restoration" },
    DEMONHUNTER = { "havoc", "vengeance", "devourer" },
    EVOKER      = { "devastation", "preservation", "augmentation" },
}

local RETAIL_SPEC_ID_TO_KEY = {
    [71]   = "arms",          [72]   = "fury",          [73]   = "protection",
    [65]   = "holy",          [66]   = "protection",    [70]   = "retribution",
    [253]  = "beast_mastery", [254]  = "marksmanship",  [255]  = "survival",
    [259]  = "assassination", [260]  = Compat.IS_RETAIL and "outlaw" or "combat", [261]  = "subtlety",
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

function Compat.GetPlayerClass()
    if UnitClass then
        local localized, classFile = UnitClass("player")
        return classFile or "PALADIN", localized or "Paladin"
    end
    return "PALADIN", "Paladin"
end

function Compat.GetPlayerLevel()
    if UnitLevel then
        return UnitLevel("player") or 1
    end
    return 1
end

function Compat.DetectDefaultSpecKey(classFile)
    classFile = classFile or select(1, Compat.GetPlayerClass())
    local tabs = TALENT_TAB_TO_SPEC[classFile]

    -- Retail / MoP+ GetSpecialization if present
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

    -- Classic / Forever talent tabs
    if GetNumTalentTabs and GetTalentTabInfo then
        local okNum, numTabs = pcall(GetNumTalentTabs)
        if okNum and type(numTabs) == "number" and numTabs > 0 then
            local bestTab, bestPoints = nil, 0
            for i = 1, numTabs do
                local okInfo, _, _, pointsSpent, _, _, _ = pcall(GetTalentTabInfo, i)
                -- Some Classic versions return pointsSpent as 3rd or 5th arg; check numeric values safely
                if okInfo then
                    local pts = tonumber(pointsSpent)
                    if not pts then
                        local _, _, _, _, p5 = GetTalentTabInfo(i)
                        pts = tonumber(p5)
                    end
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

-- Item usability & dual-wield rules
local CLASS_ITEM_WEAPON = (Enum and Enum.ItemClass and Enum.ItemClass.Weapon) or 2
local CLASS_ITEM_ARMOR  = (Enum and Enum.ItemClass and Enum.ItemClass.Armor) or 4

-- Armor subclass IDs
local ARMOR_MISC   = 0
local ARMOR_CLOTH  = 1
local ARMOR_LEATHER = 2
local ARMOR_MAIL   = 3
local ARMOR_PLATE  = 4
local ARMOR_SHIELD = 6
local ARMOR_LIBRAM = 7
local ARMOR_IDOL   = 8
local ARMOR_TOTEM  = 9

-- Weapon subclass IDs
local WEAP = {
    AXE_1H   = 0,
    AXE_2H   = 1,
    BOW      = 2,
    GUN      = 3,
    MACE_1H  = 4,
    MACE_2H   = 5,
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
    ROGUE       = { [0]=(Compat.IS_RETAIL or Compat.IS_MOP) and 1 or nil,[2]=1,[3]=1,[4]=1,[7]=1,[13]=1,[14]=1,[15]=1,[16]=1,[18]=1 },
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

function Compat.CanClassUseItem(classFile, level, classID, subClassID, equipLoc)
    if not equipLoc or equipLoc == ""
        or equipLoc == "INVTYPE_NON_EQUIP"
        or equipLoc == "INVTYPE_NON_EQUIP_IGNORE"
        or equipLoc == "INVTYPE_BAG"
        or equipLoc == "INVTYPE_BODY"
        or equipLoc == "INVTYPE_TABARD"
        or equipLoc == "INVTYPE_AMMO" then
        return false, "Non-combat slot"
    end
    if not Compat.HAS_RANGED_SLOT and equipLoc == "INVTYPE_RELIC" then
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
            if not Compat.HAS_RANGED_SLOT then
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
                local names = { [1] = "Cloth", [2] = "Leather", [3] = "Mail", [4] = "Plate" }
                return false, names[subClassID] or "Unusable"
            end
            if Compat.IS_RETAIL then
                if subClassID < maxTier then
                    return false, "Wrong Armor"
                end
            elseif Compat.IS_MOP then
                if (level or 1) < 40 then
                    if subClassID == ARMOR_PLATE then
                        return false, "Level 40+ Plate"
                    elseif subClassID == ARMOR_MAIL and (classFile == "HUNTER" or classFile == "SHAMAN") then
                        return false, "Level 40+ Mail"
                    end
                elseif (level or 1) >= 50 and subClassID < maxTier then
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

function Compat.CanClassDualWield(classFile, specKey)
    if Compat.HAS_MODERN_SPECS then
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

function Compat.CanDualWield2H(classFile, specKey)
    return Compat.HAS_MODERN_SPECS and classFile == "WARRIOR" and specKey == "fury"
end

local SINGLE_SLOTS = {
    INVTYPE_HEAD        = 1,
    INVTYPE_NECK        = 2,
    INVTYPE_SHOULDER    = 3,
    INVTYPE_CHEST       = 5,
    INVTYPE_ROBE        = 5,
    INVTYPE_WAIST       = 6,
    INVTYPE_LEGS        = 7,
    INVTYPE_FEET        = 8,
    INVTYPE_WRIST       = 9,
    INVTYPE_HAND        = 10,
    INVTYPE_CLOAK       = 15,
    INVTYPE_RANGED      = 18,
    INVTYPE_RANGEDRIGHT = 18,
    INVTYPE_THROWN      = 18,
    INVTYPE_RELIC       = 18,
}

-- Returns slots array and comparison mode: "single", "pair", "2h", "2h_dw", "1h_dw", "offhand"
function Compat.GetCompareSlots(equipLoc, classFile, specKey, subClassID)
    if not equipLoc or equipLoc == "" then return nil, nil end
    if not Compat.HAS_RANGED_SLOT then
        if equipLoc == "INVTYPE_RELIC" or equipLoc == "INVTYPE_THROWN" then
            return nil, nil
        elseif equipLoc == "INVTYPE_RANGED" then
            return { 16, 17 }, "2h"
        elseif equipLoc == "INVTYPE_RANGEDRIGHT" then
            if subClassID == WEAP.WAND then
                return { 16 }, "single"
            end
            return { 16, 17 }, "2h"
        elseif equipLoc == "INVTYPE_2HWEAPON" then
            if Compat.CanDualWield2H(classFile, specKey) then
                return { 16, 17 }, "2h_dw"
            end
            return { 16, 17 }, "2h"
        end
    end
    if SINGLE_SLOTS[equipLoc] then
        return { SINGLE_SLOTS[equipLoc] }, "single"
    elseif equipLoc == "INVTYPE_FINGER" then
        return { 11, 12 }, "pair"
    elseif equipLoc == "INVTYPE_TRINKET" then
        return { 13, 14 }, "pair"
    elseif equipLoc == "INVTYPE_2HWEAPON" then
        return { 16, 17 }, "2h"
    elseif equipLoc == "INVTYPE_WEAPONMAINHAND" then
        return { 16 }, "single"
    elseif equipLoc == "INVTYPE_WEAPON" then
        if Compat.CanClassDualWield(classFile, specKey) then
            return { 16, 17 }, "1h_dw"
        end
        return { 16 }, "single"
    elseif equipLoc == "INVTYPE_WEAPONOFFHAND" or equipLoc == "INVTYPE_SHIELD" or equipLoc == "INVTYPE_HOLDABLE" then
        return { 17 }, "offhand"
    end
    return nil, nil
end

function Compat.GetClassColorHex(classFile)
    if RAID_CLASS_COLORS and classFile and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        if c.colorStr then
            return c.colorStr:sub(3)
        end
        return string.format("%02x%02x%02x", math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255))
    end
    local fallback = {
        WARRIOR = "c79c6e", PALADIN = "f58cba", HUNTER = "abd473",
        ROGUE = "fff569", PRIEST = "ffffff", DEATHKNIGHT = "c41e3a",
        SHAMAN = "0070de", MAGE = "3fc7eb", WARLOCK = "8788ee",
        MONK = "00ff98", DRUID = "ff7d0a", DEMONHUNTER = "a330c9",
        EVOKER = "33937f",
    }
    return fallback[classFile] or "ffffff"
end
