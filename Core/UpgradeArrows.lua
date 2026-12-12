---@type string, OneGearAddon
local _, OG = ...
local Compat = OG.Compat
local Engine = OG.Engine

local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local type = type
local pcall = pcall
local select = select
local rawget = rawget
local math_floor = math.floor
local setmetatable = setmetatable
local hooksecurefunc = hooksecurefunc

local UpgradeArrows = {}
OG.UpgradeArrows = UpgradeArrows

local initialized = false
local baganatorRegistered = false
local betterBagsRegistered = false
local betterBagsAddon = nil
local betterBagsItemsModule = nil
local betterBagsRetryScheduled = false
local ellesmereBagsRegistered = false
local rollFramesHooked = false
local daylightNpcHooked = false
local daylightJournalHooked = false
local daylightRollsHooked = false
local retryQueue = {}
local retryScheduled = false

-- Weak-keyed lookup tables keep ALL state off secure/external ItemButton frames (zero taint)
local arrowByButton = setmetatable({}, { __mode = "k" })
local anchorByButton = setmetatable({}, { __mode = "k" })
local cornerByButton = setmetatable({}, { __mode = "k" })
local isEllesmereButton = setmetatable({}, { __mode = "k" })
local trackedDaylightRollCards = setmetatable({}, { __mode = "k" })

local ARROW_TEXTURE = "Interface\\AddOns\\OneGear\\Textures\\UpgradeArrow"

local CORNER_ANCHORS = {
    top_left     = { point = "TOPLEFT",     x = 1,  y = -1 },
    top_right    = { point = "TOPRIGHT",    x = -1, y = -1 },
    bottom_left  = { point = "BOTTOMLEFT",  x = 1,  y = 1  },
    bottom_right = { point = "BOTTOMRIGHT", x = -1, y = 1  },
}

local function applyArrowStyle(tex, anchor, cornerOverride)
    local cfg = Engine.GetConfig()
    local scale = tonumber(cfg.arrowScale) or 1.1
    local cornerKey = cornerOverride or cfg.arrowCorner or "top_left"
    local corner = CORNER_ANCHORS[cornerKey] or CORNER_ANCHORS.top_left
    tex:SetSize(math_floor(14 * scale + 0.5), math_floor(15 * scale + 0.5))
    tex:ClearAllPoints()
    tex:SetPoint(corner.point, anchor, corner.point, corner.x, corner.y)
end

local function createArrowTextureInternal(textureParent, anchorTarget, cornerOverride)
    local tex = textureParent:CreateTexture(nil, "OVERLAY", nil, 7)
    tex:SetTexture(ARROW_TEXTURE)
    tex:SetVertexColor(1, 1, 1, 1)
    tex:Hide()
    applyArrowStyle(tex, anchorTarget or textureParent, cornerOverride)
    return tex
end

---@param parent table
---@param anchorTarget? table
---@param cornerOverride? string
---@return table
function UpgradeArrows.CreateArrowTexture(parent, anchorTarget, cornerOverride)
    local anchor = anchorTarget or parent
    local tex = createArrowTextureInternal(parent, anchor, cornerOverride)
    arrowByButton[parent] = tex
    anchorByButton[parent] = anchor
    cornerByButton[parent] = cornerOverride
    return tex
end

local function hideButtonArrow(button)
    local tex = button and arrowByButton[button]
    if tex then
        tex:Hide()
    end
end

local function ensureArrow(button, anchorTarget, textureParent, cornerOverride)
    if not button then return nil end
    if anchorTarget then
        anchorByButton[button] = anchorTarget
    end
    cornerByButton[button] = cornerOverride
    local anchor = anchorByButton[button] or button
    local tex = arrowByButton[button]
    if not tex then
        tex = createArrowTextureInternal(textureParent or button, anchor, cornerOverride)
        arrowByButton[button] = tex
    else
        applyArrowStyle(tex, anchor, cornerOverride)
    end
    return tex
end

local function resolveIconAnchor(btn)
    if not btn then return nil end
    if btn.icon then return btn.icon end
    if btn.Icon then return btn.Icon end
    local name = btn.GetName and btn:GetName()
    if name and _G[name .. "IconTexture"] then
        return _G[name .. "IconTexture"]
    end
    return btn
end

local setButtonUpgrade

local function flushRetryQueue()
    retryScheduled = false
    local pending = retryQueue
    retryQueue = {}
    for btn, info in pairs(pending) do
        if btn:IsShown() then
            setButtonUpgrade(btn, info.link, info.enabled, info.tooltipData, info.anchorTarget, info.textureParent, info.cornerOverride)
        end
    end
end

setButtonUpgrade = function(button, link, enabled, tooltipData, anchorTarget, textureParent, cornerOverride)
    if not button then return end
    if not enabled or not link then
        hideButtonArrow(button)
        return
    end

    local cfg = Engine.GetConfig()
    local isUp = Engine.IsItemLinkUpgrade(link, cfg.checkLevelForArrows ~= false, tooltipData)
    if isUp == nil then
        retryQueue[button] = {
            link = link,
            enabled = enabled,
            tooltipData = tooltipData,
            anchorTarget = anchorTarget,
            textureParent = textureParent,
            cornerOverride = cornerOverride,
        }
        if not retryScheduled and C_Timer and C_Timer.After then
            retryScheduled = true
            C_Timer.After(0.15, flushRetryQueue)
        end
        return
    end

    if isUp == true then
        local arrow = ensureArrow(button, anchorTarget, textureParent, cornerOverride)
        if arrow then
            arrow:Show()
        end
    else
        hideButtonArrow(button)
    end
end

-- 1. Blizzard Default Bags
local function updateBagButton(button)
    if not button then return end
    local cfg = Engine.GetConfig()
    if not cfg.showBagArrows then
        hideButtonArrow(button)
        return
    end

    local bagID = button.GetBagID and button:GetBagID() or (button:GetParent() and button:GetParent():GetID())
    local slotID = button:GetID()
    if not bagID or not slotID then return end

    local link = Compat.GetContainerItemLink(bagID, slotID)
    if not Compat.IsCombatGearLink(link) then
        hideButtonArrow(button)
        return
    end
    local tipData = Compat.GetBagTooltipData(bagID, slotID)
    setButtonUpgrade(button, link, true, tipData)
end

local function updateContainerFrame(frame)
    if not frame or not frame:IsShown() then return end
    if frame.EnumerateValidItems then
        for _, itemButton in frame:EnumerateValidItems() do
            updateBagButton(itemButton)
        end
    else
        local name = frame.GetName and frame:GetName()
        local size = frame.size or 0
        if name and size > 0 then
            for i = 1, size do
                updateBagButton(_G[name .. "Item" .. i])
            end
        end
    end
end

local function hookBlizzardBags()
    if ContainerFrameMixin then
        hooksecurefunc(ContainerFrameMixin, "UpdateItems", updateContainerFrame)
    end
    if ContainerFrameCombinedBags then
        hooksecurefunc(ContainerFrameCombinedBags, "UpdateItems", updateContainerFrame)
    end
    local numBags = NUM_TOTAL_BAG_FRAMES or NUM_CONTAINER_FRAMES or 13
    for i = 1, numBags do
        local bag = _G["ContainerFrame" .. i]
        if bag and bag.UpdateItems then
            hooksecurefunc(bag, "UpdateItems", updateContainerFrame)
        end
    end
    if not ContainerFrameMixin and ContainerFrame_Update then
        hooksecurefunc("ContainerFrame_Update", updateContainerFrame)
    end
end

-- 2. DaylightUI_Bags / Baganator corner widget integration
local function registerBaganatorPlugin()
    if baganatorRegistered then return end
    local baganator = rawget(_G, "Baganator")
    local bagApi = baganator and baganator.API
    if type(bagApi) ~= "table" or type(bagApi.RegisterCornerWidget) ~= "function" then
        return
    end
    baganatorRegistered = true

    local cfg = Engine.GetConfig()
    local corner = cfg.arrowCorner or "top_left"

    local function onUpdate(tex, details)
        local c = Engine.GetConfig()
        local link = details and details.itemLink
        if not c.showBagArrows or not Compat.IsCombatGearLink(link) then
            return false
        end
        local scale = tonumber(c.arrowScale) or 1.1
        tex:SetSize(math_floor(14 * scale + 0.5), math_floor(14 * scale + 0.5))
        local tipData = (details.bagID ~= nil and details.slotID ~= nil) and Compat.GetBagTooltipData(details.bagID, details.slotID) or nil
        return Engine.IsItemLinkUpgrade(link, c.checkLevelForArrows ~= false, tipData)
    end

    local function onInit(btn)
        local tex = btn:CreateTexture(nil, "OVERLAY")
        tex:SetTexture(ARROW_TEXTURE)
        tex:SetVertexColor(1, 1, 1, 1)
        local c = Engine.GetConfig()
        local scale = tonumber(c.arrowScale) or 1.1
        tex:SetSize(math_floor(14 * scale + 0.5), math_floor(14 * scale + 0.5))
        return tex
    end

    if baganator.DaylightUI then
        bagApi:RegisterCornerWidget("onegear_upgrade", onUpdate, onInit, { corner = corner, priority = 0 })
        if type(bagApi.RegisterUpgradePlugin) == "function" then
            bagApi:RegisterUpgradePlugin("onegear", function(link)
                local c = Engine.GetConfig()
                return c.showBagArrows and Compat.IsCombatGearLink(link)
                    and (Engine.IsItemLinkUpgrade(link, c.checkLevelForArrows ~= false) == true)
            end)
        end
    else
        pcall(bagApi.RegisterCornerWidget, "OneGear", "onegear_upgrade", onUpdate, onInit, { corner = corner, priority = 0 })
        if type(bagApi.RegisterUpgradePlugin) == "function" then
            pcall(bagApi.RegisterUpgradePlugin, "OneGear", "onegear_upgrade", function(link)
                local c = Engine.GetConfig()
                return c.showBagArrows and Compat.IsCombatGearLink(link)
                    and (Engine.IsItemLinkUpgrade(link, c.checkLevelForArrows ~= false) == true)
            end)
        end
    end
end

local function onBetterBagsRetry()
    betterBagsRetryScheduled = false
    if betterBagsItemsModule and type(betterBagsItemsModule.InvalidateUpgrades) == "function" then
        pcall(betterBagsItemsModule.InvalidateUpgrades, betterBagsItemsModule, true)
    end
end

local function selectBetterBagsProvider()
    if not betterBagsAddon or not betterBagsItemsModule then return end
    local db = betterBagsAddon:GetModule("Database", true)
    if not (db and db.data and db.data.profile) then
        if db and C_Timer and C_Timer.After then
            C_Timer.After(0.5, selectBetterBagsProvider)
        end
        return
    end
    local userSet = db.GetUpgradeIconProviderUserSet and db:GetUpgradeIconProviderUserSet()
    local hasPawn = betterBagsItemsModule.upgradeProviders and betterBagsItemsModule.upgradeProviders["Pawn"] ~= nil
    if not userSet and not hasPawn then
        db.data.profile.upgradeIconProvider = "OneGear"
    end
    if type(betterBagsItemsModule.InvalidateUpgrades) == "function" then
        pcall(betterBagsItemsModule.InvalidateUpgrades, betterBagsItemsModule, true)
    end
end

local function registerBetterBagsPlugin()
    if betterBagsRegistered then return end
    local libStub = rawget(_G, "LibStub")
    if type(libStub) ~= "table" and type(libStub) ~= "function" then return end
    ---@cast libStub function
    local okAce, aceAddon = pcall(libStub, "AceAddon-3.0", true)
    if not (okAce and aceAddon and type(aceAddon.GetAddon) == "function") then return end
    local bb = aceAddon:GetAddon("BetterBags", true)
    if not (bb and type(bb.GetModule) == "function") then return end
    local items = bb:GetModule("Items", true) ---@type table
    if not (items and type(items.RegisterUpgradeProvider) == "function") then return end

    betterBagsRegistered = true
    betterBagsAddon = bb
    betterBagsItemsModule = items
    pcall(items.RegisterUpgradeProvider, items, "OneGear", function(data)
        local c = Engine.GetConfig()
        if not c.showBagArrows or not data or data.isItemEmpty or not data.itemInfo or not data.itemInfo.itemLink then
            return false
        end
        local link = data.itemInfo.itemLink
        if not link:find("|Hitem:", 1, true) or not Compat.IsCombatGearLink(link) then
            return false
        end
        local tipData = (data.bagid ~= nil and data.slotid ~= nil) and Compat.GetBagTooltipData(data.bagid, data.slotid) or nil
        local isUp = Engine.IsItemLinkUpgrade(link, c.checkLevelForArrows ~= false, tipData)
        if isUp == nil then
            if not betterBagsRetryScheduled and C_Timer and C_Timer.After then
                betterBagsRetryScheduled = true
                C_Timer.After(0.25, onBetterBagsRetry)
            end
            return false
        end
        return isUp == true
    end)

    -- Auto-select OneGear if the user hasn't picked a provider explicitly and Pawn isn't registered
    selectBetterBagsProvider()
end

local function registerEllesmereBagsPlugin()
    if ellesmereBagsRegistered then return end
    local euiBags = rawget(_G, "EUI_Bags")
    if type(euiBags) ~= "table" or type(euiBags.RegisterItemOverlayIcon) ~= "function" then
        return
    end
    ellesmereBagsRegistered = true
    pcall(euiBags.RegisterItemOverlayIcon, "OneGear", function(btn, data)
        if not btn then return end
        isEllesmereButton[btn] = true
        local c = Engine.GetConfig()
        local link = data and data.itemLink
        if not c.showBagArrows or not Compat.IsCombatGearLink(link) then
            hideButtonArrow(btn)
            return
        end
        local cornerOverride = (c.arrowCorner == nil or c.arrowCorner == "top_left") and "top_right" or nil
        local tipData = (data.bag ~= nil and data.slot ~= nil) and Compat.GetBagTooltipData(data.bag, data.slot) or nil
        setButtonUpgrade(btn, link, true, tipData, btn, btn._textOverlay or btn, cornerOverride)
    end)

    if euiBags.IsVisible and euiBags:IsVisible() and type(euiBags.RefreshInventory) == "function" then
        pcall(euiBags.RefreshInventory, euiBags)
    end
end

-- 3. Quest Rewards (Blizzard Classic/Modern + DaylightUI NPC & Quest Journal)
local function updateDaylightStackTiles(stack, enabled, getLink)
    local pool = stack and stack.pools and stack.pools.tile
    if type(pool) ~= "table" then return end
    for i = 1, #pool do
        local tile = pool[i]
        if tile then
            if not enabled or not tile:IsShown() or not tile.spec then
                hideButtonArrow(tile)
            else
                local link = getLink(tile)
                if not Compat.IsCombatGearLink(link) then
                    hideButtonArrow(tile)
                else
                    setButtonUpgrade(tile, link, true, nil, tile.icon or tile.well or tile)
                end
            end
        end
    end
end

local function extractDaylightSpecLink(tile)
    local fn = tile.spec and tile.spec.link
    if type(fn) == "function" then
        local ok, link = pcall(fn)
        if ok and type(link) == "string" and link ~= "" then
            return link
        end
    elseif type(fn) == "string" and fn ~= "" then
        return fn
    end
    return nil
end

local function extractDaylightShopLink(tile)
    local it = tile.spec and tile.spec.shopItem
    if it and not it.buyback and type(it.link) == "string" and it.link ~= "" then
        return it.link
    end
    return nil
end

local function updateDaylightNpcPage(page)
    local DUI = rawget(_G, "DaylightUI")
    local win = DUI and DUI.Npc and DUI.Npc.Window
    if not (win and page and page.stack) then return end
    local cfg = Engine.GetConfig()
    local mode = win.state and win.state.mode
    local isQuestMode = (mode == "detail" or mode == "reward")
    local enabled = (cfg.showQuestArrows ~= false) and isQuestMode
    updateDaylightStackTiles(page.stack, enabled, extractDaylightSpecLink)
end

local function updateDaylightShopPage(page)
    if not (page and page.stack) then return end
    local cfg = Engine.GetConfig()
    local enabled = (cfg.showMerchantArrows ~= false)
    updateDaylightStackTiles(page.stack, enabled, extractDaylightShopLink)
end

local function updateDaylightJournalRewards()
    local jf = rawget(_G, "DaylightUIQuestJournal")
    if not (jf and jf.quest and jf.quest.stack) then return end
    local cfg = Engine.GetConfig()
    local enabled = (cfg.showQuestArrows ~= false) and jf:IsShown() and jf.quest:IsShown()
    updateDaylightStackTiles(jf.quest.stack, enabled, extractDaylightSpecLink)
end

local function inspectQuestButton(btn, isLog, enabled)
    if not btn then return end
    if not enabled or not btn:IsShown() then
        hideButtonArrow(btn)
        return
    end
    if btn.objectType and btn.objectType ~= "item" then
        hideButtonArrow(btn)
        return
    end
    local idx = btn:GetID()
    local bType = btn.type or "choice"
    local link = nil
    local tipData = nil
    if idx and idx > 0 then
        if isLog and GetQuestLogItemLink then
            link = GetQuestLogItemLink(bType, idx)
        elseif (not isLog) and GetQuestItemLink then
            link = GetQuestItemLink(bType, idx)
        end
        if not Compat.IsCombatGearLink(link) then
            hideButtonArrow(btn)
            return
        end
        if Compat.GetQuestTooltipData then
            tipData = Compat.GetQuestTooltipData(isLog, bType, idx)
        end
    end
    setButtonUpgrade(btn, link, enabled, tipData, resolveIconAnchor(btn))
end

local function updateQuestRewards()
    local cfg = Engine.GetConfig()
    local enabled = (cfg.showQuestArrows ~= false)

    -- Modern Blizzard QuestInfoRewardsFrame & MapQuestInfoRewardsFrame
    local infoIsLog = (QuestInfoFrame and QuestInfoFrame.questLog == true)
        or not (QuestFrame and QuestFrame:IsShown())
    if QuestInfoRewardsFrame and QuestInfoRewardsFrame.RewardButtons then
        for _, btn in ipairs(QuestInfoRewardsFrame.RewardButtons) do
            inspectQuestButton(btn, infoIsLog, enabled)
        end
    end
    if MapQuestInfoRewardsFrame and MapQuestInfoRewardsFrame.RewardButtons then
        for _, btn in ipairs(MapQuestInfoRewardsFrame.RewardButtons) do
            inspectQuestButton(btn, true, enabled)
        end
    end

    -- Forever & fallback named quest reward buttons
    for i = 1, 10 do
        inspectQuestButton(_G["QuestDetailItem" .. i], false, enabled)
        inspectQuestButton(_G["QuestRewardItem" .. i], false, enabled)
        inspectQuestButton(_G["QuestLogItem" .. i], true, enabled)
        if not (QuestInfoRewardsFrame and QuestInfoRewardsFrame.RewardButtons) then
            inspectQuestButton(_G["QuestInfoRewardsFrameQuestInfoItem" .. i], infoIsLog, enabled)
            inspectQuestButton(_G["QuestInfoItem" .. i], infoIsLog, enabled)
        end
    end

    -- DaylightUI NPC Quest Window (regular & immersive scene) + Quest Journal
    local DUI = rawget(_G, "DaylightUI")
    local npcWin = DUI and DUI.Npc and DUI.Npc.Window
    if npcWin then
        local f1 = npcWin.frame and npcWin.frame.pages and npcWin.frame.pages.talk
        if f1 and npcWin.frame:IsShown() then updateDaylightNpcPage(f1) end
        local f2 = npcWin.scene and npcWin.scene.pages and npcWin.scene.pages.talk
        if f2 and npcWin.scene:IsShown() then updateDaylightNpcPage(f2) end
    end
    updateDaylightJournalRewards()
end

-- 4. Merchant Frame
local function updateMerchantItems()
    local cfg = Engine.GetConfig()
    local enabled = (cfg.showMerchantArrows ~= false)

    local DUI = rawget(_G, "DaylightUI")
    local npcWin = DUI and DUI.Npc and DUI.Npc.Window
    local shopPage = npcWin and npcWin.frame and npcWin.frame.pages and npcWin.frame.pages.shop
    if shopPage and npcWin.frame:IsShown() and npcWin.state and npcWin.state.mode == "merchant" then
        updateDaylightShopPage(shopPage)
    end

    if not MerchantFrame or not MerchantFrame:IsShown() then return end
    local perPage = MERCHANT_ITEMS_PER_PAGE or 10
    local page = MerchantFrame.page or 1

    for i = 1, perPage do
        local btn = _G["MerchantItem" .. i .. "ItemButton"]
        if btn and btn:IsShown() then
            local idx = ((page - 1) * perPage) + i
            local link = GetMerchantItemLink and GetMerchantItemLink(idx) or nil
            if enabled and Compat.IsCombatGearLink(link) then
                setButtonUpgrade(btn, link, true)
            else
                hideButtonArrow(btn)
            end
        end
    end
end

-- 5. Loot Frame
local function updateLootItems()
    local cfg = Engine.GetConfig()
    local enabled = (cfg.showLootArrows ~= false)
    for i = 1, 4 do
        local btn = _G["LootButton" .. i]
        if btn and btn:IsShown() then
            local slot = btn.slot or i
            local link = GetLootSlotLink and GetLootSlotLink(slot) or nil
            if enabled and Compat.IsCombatGearLink(link) then
                setButtonUpgrade(btn, link, true)
            else
                hideButtonArrow(btn)
            end
        end
    end
end

-- 6. Group Loot Roll Frames (Need / Greed)
local function updateGroupLootFrame(frame)
    if not frame then return end
    local iconBtn = frame.IconFrame or (frame.GetName and _G[frame:GetName() .. "IconFrame"])
    if not iconBtn then return end
    local cfg = Engine.GetConfig()
    local enabled = cfg.showRollArrows ~= false
    if not enabled or not frame:IsShown() or not frame.rollID then
        hideButtonArrow(iconBtn)
        return
    end
    local link = GetLootRollItemLink and GetLootRollItemLink(frame.rollID) or nil
    if not Compat.IsCombatGearLink(link) then
        hideButtonArrow(iconBtn)
        return
    end
    local tipData = Compat.GetLootRollTooltipData and Compat.GetLootRollTooltipData(frame.rollID) or nil
    setButtonUpgrade(iconBtn, link, true, tipData)
end

local function updateDaylightRollCard(card)
    if not card or not card.icon then return end
    local iconBtn = card.icon
    local cfg = Engine.GetConfig()
    local enabled = cfg.showRollArrows ~= false
    local drop = card.drop
    if not enabled or not card:IsShown() or card.leaving or not drop then
        hideButtonArrow(iconBtn)
        return
    end
    local rollID = drop.rollID
    local link = drop.link
    if (not link or link == "") and rollID and rollID > 0 and GetLootRollItemLink then
        link = GetLootRollItemLink(rollID)
    end
    if not Compat.IsCombatGearLink(link) then
        hideButtonArrow(iconBtn)
        return
    end
    local tipData = nil
    if not drop.done and not drop.sample and rollID and rollID > 0 and Compat.GetLootRollTooltipData then
        tipData = Compat.GetLootRollTooltipData(rollID)
    end
    setButtonUpgrade(iconBtn, link, true, tipData, iconBtn)
end

local function collectRollChildren(...)
    local n = select("#", ...)
    for i = 1, n do
        local child = select(i, ...)
        if child and child.icon and child.drop then
            trackedDaylightRollCards[child] = true
        end
    end
end

local function updateDaylightRollCards()
    local stackFrame = rawget(_G, "DaylightUIRollStack")
    if stackFrame and stackFrame.GetChildren then
        collectRollChildren(stackFrame:GetChildren())
    end
    for card in pairs(trackedDaylightRollCards) do
        updateDaylightRollCard(card)
    end
end

local function updateGroupLootFrames()
    local count = NUM_GROUP_LOOT_FRAMES or 4
    for i = 1, count do
        updateGroupLootFrame(_G["GroupLootFrame" .. i])
    end
    updateDaylightRollCards()
end

function UpgradeArrows.RefreshAll()
    local cfg = Engine.GetConfig()
    for btn, tex in pairs(arrowByButton) do
        local cornerOverride = isEllesmereButton[btn]
            and ((cfg.arrowCorner == nil or cfg.arrowCorner == "top_left") and "top_right" or nil)
            or cornerByButton[btn]
        applyArrowStyle(tex, anchorByButton[btn] or btn, cornerOverride)
    end

    if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() then
        updateContainerFrame(ContainerFrameCombinedBags)
    end
    local numBags = NUM_TOTAL_BAG_FRAMES or NUM_CONTAINER_FRAMES or 13
    for i = 1, numBags do
        local bag = _G["ContainerFrame" .. i]
        if bag and bag:IsShown() then
            updateContainerFrame(bag)
        end
    end

    local baganator = rawget(_G, "Baganator")
    if baganator and baganator.API and baganator.API.RequestItemButtonsRefresh then
        pcall(baganator.API.RequestItemButtonsRefresh)
    end
    if betterBagsItemsModule and type(betterBagsItemsModule.InvalidateUpgrades) == "function" then
        pcall(betterBagsItemsModule.InvalidateUpgrades, betterBagsItemsModule, true)
    end
    local euiBags = rawget(_G, "EUI_Bags")
    if euiBags and euiBags.IsVisible and euiBags:IsVisible() and type(euiBags.RefreshInventory) == "function" then
        pcall(euiBags.RefreshInventory, euiBags)
    end
    local euiReagent = rawget(_G, "EUI_BagsReagent")
    if euiReagent and euiReagent.IsVisible and euiReagent:IsVisible() and type(euiReagent.RefreshInventory) == "function" then
        pcall(euiReagent.RefreshInventory, euiReagent)
    end
    local euiBank = rawget(_G, "EUI_BankFrame")
    if euiBank and euiBank.IsVisible and euiBank:IsVisible() and type(euiBank.RefreshInventory) == "function" then
        pcall(euiBank.RefreshInventory, euiBank)
    end

    updateMerchantItems()
    updateQuestRewards()
    updateLootItems()
    updateGroupLootFrames()
end

---@return table
function UpgradeArrows.GetStatus()
    return {
        initialized = initialized,
        baganatorRegistered = baganatorRegistered,
        betterBagsRegistered = betterBagsRegistered,
        betterBagsProvider = (betterBagsItemsModule and betterBagsItemsModule.GetActiveUpgradeProvider)
            and betterBagsItemsModule:GetActiveUpgradeProvider() or "n/a",
        ellesmereBagsRegistered = ellesmereBagsRegistered,
        rollFramesHooked = rollFramesHooked,
        daylightNpcHooked = daylightNpcHooked,
        daylightJournalHooked = daylightJournalHooked,
        daylightRollsHooked = daylightRollsHooked,
        isDaylightBags = (function()
            local bag = rawget(_G, "Baganator")
            return (bag and bag.DaylightUI) == true
        end)(),
    }
end

local function hookDaylightUI()
    local DUI = rawget(_G, "DaylightUI")
    if not DUI then return end

    if not daylightNpcHooked and DUI.Npc then
        if DUI.Npc.Window and type(DUI.Npc.Window.Fill) == "function" then
            daylightNpcHooked = true
            hooksecurefunc(DUI.Npc.Window, "Fill", function(page)
                updateDaylightNpcPage(page)
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.05, function() updateDaylightNpcPage(page) end)
                end
            end)
        end
        if DUI.Npc.Shop and type(DUI.Npc.Shop.Fill) == "function" then
            hooksecurefunc(DUI.Npc.Shop, "Fill", function(page)
                updateDaylightShopPage(page)
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.05, function() updateDaylightShopPage(page) end)
                end
            end)
        end
    end

    if not daylightJournalHooked and type(DUI.GetModule) == "function" then
        local ok, qMod = pcall(DUI.GetModule, DUI, "Quests")
        local journal = ok and qMod and qMod.ns and qMod.ns.Journal
        if journal and type(journal.FillQuest) == "function" then
            daylightJournalHooked = true
            hooksecurefunc(journal, "FillQuest", function()
                updateDaylightJournalRewards()
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.05, updateDaylightJournalRewards)
                end
            end)
        end
    end

    if not daylightRollsHooked and type(DUI.GetModule) == "function" then
        local ok, sMod = pcall(DUI.GetModule, DUI, "Skins")
        local rollCard = ok and sMod and sMod.ns and sMod.ns.RollCard
        if rollCard and type(rollCard.Fill) == "function" then
            daylightRollsHooked = true
            hooksecurefunc(rollCard, "Fill", function(card)
                if card then
                    trackedDaylightRollCards[card] = true
                    updateDaylightRollCard(card)
                    if C_Timer and C_Timer.After then
                        C_Timer.After(0.05, function() updateDaylightRollCard(card) end)
                    end
                end
            end)
            updateDaylightRollCards()
        end
    end
end

function UpgradeArrows.Initialize()
    if initialized then return end
    initialized = true

    hookBlizzardBags()
    registerBaganatorPlugin()
    registerBetterBagsPlugin()
    registerEllesmereBagsPlugin()
    hookDaylightUI()
    if C_Timer and C_Timer.After then
        if not baganatorRegistered then
            C_Timer.After(0.5, registerBaganatorPlugin)
        end
        if not betterBagsRegistered then
            C_Timer.After(0.5, registerBetterBagsPlugin)
        end
        if not ellesmereBagsRegistered then
            C_Timer.After(0.5, registerEllesmereBagsPlugin)
        end
        if not daylightNpcHooked or not daylightJournalHooked or not daylightRollsHooked then
            C_Timer.After(0.5, hookDaylightUI)
        end
    end

    if QuestInfo_Display then
        hooksecurefunc("QuestInfo_Display", updateQuestRewards)
    end
    if QuestFrameItems_Update then
        hooksecurefunc("QuestFrameItems_Update", updateQuestRewards)
    end
    if QuestLog_UpdateQuestDetails then
        hooksecurefunc("QuestLog_UpdateQuestDetails", updateQuestRewards)
    end
    if QuestFrameRewardPanel_OnShow then
        hooksecurefunc("QuestFrameRewardPanel_OnShow", updateQuestRewards)
    end
    if QuestFrameDetailPanel_OnShow then
        hooksecurefunc("QuestFrameDetailPanel_OnShow", updateQuestRewards)
    end
    if MerchantFrame_UpdateMerchantInfo then
        hooksecurefunc("MerchantFrame_UpdateMerchantInfo", updateMerchantItems)
    end

    if GroupLootFrame_OpenNewFrame then
        rollFramesHooked = true
        hooksecurefunc("GroupLootFrame_OpenNewFrame", function()
            updateGroupLootFrames()
            if C_Timer and C_Timer.After then
                C_Timer.After(0.05, updateGroupLootFrames)
            end
        end)
    end
    if GroupLootFrame_OnShow then
        rollFramesHooked = true
        hooksecurefunc("GroupLootFrame_OnShow", updateGroupLootFrame)
    end
    if GroupLootContainer_AddFrame then
        rollFramesHooked = true
        hooksecurefunc("GroupLootContainer_AddFrame", function()
            updateGroupLootFrames()
        end)
    end

    local lootFrame = CreateFrame("Frame")
    lootFrame:RegisterEvent("LOOT_OPENED")
    lootFrame:RegisterEvent("LOOT_SLOT_CLEARED")
    lootFrame:RegisterEvent("START_LOOT_ROLL")
    lootFrame:RegisterEvent("CANCEL_LOOT_ROLL")
    lootFrame:RegisterEvent("QUEST_DETAIL")
    lootFrame:RegisterEvent("QUEST_COMPLETE")
    lootFrame:RegisterEvent("QUEST_ITEM_UPDATE")
    lootFrame:RegisterEvent("QUEST_LOG_UPDATE")
    lootFrame:SetScript("OnEvent", function(_, event)
        if event == "LOOT_OPENED" or event == "LOOT_SLOT_CLEARED" then
            updateLootItems()
        elseif event == "START_LOOT_ROLL" then
            updateGroupLootFrames()
            if C_Timer and C_Timer.After then
                C_Timer.After(0.05, updateGroupLootFrames)
            end
        elseif event == "CANCEL_LOOT_ROLL" then
            updateGroupLootFrames()
        elseif event == "QUEST_DETAIL" or event == "QUEST_COMPLETE" or event == "QUEST_ITEM_UPDATE" or event == "QUEST_LOG_UPDATE" then
            updateQuestRewards()
            if C_Timer and C_Timer.After then
                C_Timer.After(0.05, updateQuestRewards)
            end
        end
    end)
end
