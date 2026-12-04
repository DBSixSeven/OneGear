local _, OG = ...
local Compat = OG.Compat
local Engine = OG.Engine

local UpgradeArrows = {}
OG.UpgradeArrows = UpgradeArrows

local initialized = false
local baganatorRegistered = false
local rollFramesHooked = false
local retryQueue = {}
local retryScheduled = false
local trackedArrows = setmetatable({}, { __mode = "k" })

local ARROW_TEXTURE = "Interface\\AddOns\\OneGear\\Textures\\UpgradeArrow"

local CORNER_ANCHORS = {
    top_left     = { point = "TOPLEFT",     x = 1,  y = -1 },
    top_right    = { point = "TOPRIGHT",    x = -1, y = -1 },
    bottom_left  = { point = "BOTTOMLEFT",  x = 1,  y = 1  },
    bottom_right = { point = "BOTTOMRIGHT", x = -1, y = 1  },
}

local function applyArrowStyle(tex, button)
    local cfg = Engine.GetConfig()
    local scale = tonumber(cfg.arrowScale) or 1.1
    local corner = CORNER_ANCHORS[cfg.arrowCorner or "top_left"] or CORNER_ANCHORS.top_left
    tex:SetSize(math.floor(14 * scale + 0.5), math.floor(15 * scale + 0.5))
    tex:ClearAllPoints()
    tex:SetPoint(corner.point, button, corner.point, corner.x, corner.y)
end

function UpgradeArrows.CreateArrowTexture(parent)
    local tex = parent:CreateTexture(nil, "OVERLAY", nil, 6)
    tex:SetTexture(ARROW_TEXTURE)
    tex:SetVertexColor(1, 1, 1, 1)
    tex:Hide()
    applyArrowStyle(tex, parent)
    trackedArrows[parent] = tex
    return tex
end

local function ensureArrow(button)
    if not button then return nil end
    if not button._oneGearArrow then
        button._oneGearArrow = UpgradeArrows.CreateArrowTexture(button)
    else
        applyArrowStyle(button._oneGearArrow, button)
    end
    return button._oneGearArrow
end

local function setButtonUpgrade(button, link, enabled, tooltipData)
    if not button then return end
    if not enabled or not link then
        if button._oneGearArrow then
            button._oneGearArrow:Hide()
        end
        return
    end

    local cfg = Engine.GetConfig()
    local isUp = Engine.IsItemLinkUpgrade(link, cfg.checkLevelForArrows ~= false, tooltipData)
    if isUp == nil then
        retryQueue[button] = { link = link, enabled = enabled, tooltipData = tooltipData }
        if not retryScheduled and C_Timer and C_Timer.After then
            retryScheduled = true
            C_Timer.After(0.15, function()
                retryScheduled = false
                local pending = retryQueue
                retryQueue = {}
                for btn, info in pairs(pending) do
                    if btn:IsShown() then
                        setButtonUpgrade(btn, info.link, info.enabled, info.tooltipData)
                    end
                end
            end)
        end
        return
    end

    local arrow = ensureArrow(button)
    if arrow then
        arrow:SetShown(isUp == true)
    end
end

-- 1. Blizzard Default Bags
local function updateBagButton(button)
    if not button then return end
    local cfg = Engine.GetConfig()
    if not cfg.showBagArrows then
        if button._oneGearArrow then button._oneGearArrow:Hide() end
        return
    end

    local bagID = button.GetBagID and button:GetBagID() or (button:GetParent() and button:GetParent():GetID())
    local slotID = button:GetID()
    if not bagID or not slotID then return end

    local link = Compat.GetContainerItemLink(bagID, slotID)
    local tipData = link and Compat.GetBagTooltipData(bagID, slotID) or nil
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
    local bagApi = _G.Baganator and _G.Baganator.API
    if type(bagApi) ~= "table" or type(bagApi.RegisterCornerWidget) ~= "function" then
        return
    end
    baganatorRegistered = true

    local cfg = Engine.GetConfig()
    local corner = cfg.arrowCorner or "top_left"

    local function onUpdate(tex, details)
        local c = Engine.GetConfig()
        if not c.showBagArrows or not details or not details.itemLink then
            return false
        end
        local scale = tonumber(c.arrowScale) or 1.1
        tex:SetSize(math.floor(14 * scale + 0.5), math.floor(14 * scale + 0.5))
        local tipData = (details.bagID ~= nil and details.slotID ~= nil) and Compat.GetBagTooltipData(details.bagID, details.slotID) or nil
        return Engine.IsItemLinkUpgrade(details.itemLink, c.checkLevelForArrows ~= false, tipData)
    end

    local function onInit(btn)
        local tex = btn:CreateTexture(nil, "OVERLAY")
        tex:SetTexture(ARROW_TEXTURE)
        tex:SetVertexColor(1, 1, 1, 1)
        local c = Engine.GetConfig()
        local scale = tonumber(c.arrowScale) or 1.1
        tex:SetSize(math.floor(14 * scale + 0.5), math.floor(14 * scale + 0.5))
        return tex
    end

    if _G.Baganator.DaylightUI then
        bagApi:RegisterCornerWidget("onegear_upgrade", onUpdate, onInit, { corner = corner, priority = 0 })
        if type(bagApi.RegisterUpgradePlugin) == "function" then
            bagApi:RegisterUpgradePlugin("onegear", function(link)
                local c = Engine.GetConfig()
                return c.showBagArrows and (Engine.IsItemLinkUpgrade(link, c.checkLevelForArrows ~= false) == true)
            end)
        end
    else
        pcall(bagApi.RegisterCornerWidget, "OneGear", "onegear_upgrade", onUpdate, onInit, { corner = corner, priority = 0 })
        if type(bagApi.RegisterUpgradePlugin) == "function" then
            pcall(bagApi.RegisterUpgradePlugin, "OneGear", "onegear_upgrade", function(link)
                local c = Engine.GetConfig()
                return c.showBagArrows and (Engine.IsItemLinkUpgrade(link, c.checkLevelForArrows ~= false) == true)
            end)
        end
    end
end

-- 3. Quest Rewards
local function updateQuestRewards()
    local cfg = Engine.GetConfig()
    local enabled = cfg.showQuestArrows == true
    local buttons = (QuestInfoRewardsFrame and QuestInfoRewardsFrame.RewardButtons) or nil
    local isQuestLog = QuestLogFrame and QuestLogFrame:IsShown()

    local function inspectButton(btn)
        if not btn or not btn:IsShown() then return end
        local idx = btn:GetID()
        local bType = btn.type or "choice"
        local link = nil
        if idx and idx > 0 then
            if isQuestLog and GetQuestLogItemLink then
                link = GetQuestLogItemLink(bType, idx)
            elseif GetQuestItemLink then
                link = GetQuestItemLink(bType, idx)
            end
        end
        setButtonUpgrade(btn, link, enabled)
    end

    if buttons then
        for _, btn in ipairs(buttons) do
            inspectButton(btn)
        end
    else
        for i = 1, 10 do
            inspectButton(_G["QuestInfoRewardsFrameQuestInfoItem" .. i] or _G["QuestInfoItem" .. i])
        end
    end
end

-- 4. Merchant Frame
local function updateMerchantItems()
    if not MerchantFrame or not MerchantFrame:IsShown() then return end
    local cfg = Engine.GetConfig()
    local enabled = cfg.showMerchantArrows == true
    local perPage = MERCHANT_ITEMS_PER_PAGE or 10
    local page = MerchantFrame.page or 1

    for i = 1, perPage do
        local btn = _G["MerchantItem" .. i .. "ItemButton"]
        if btn and btn:IsShown() then
            local idx = ((page - 1) * perPage) + i
            local link = GetMerchantItemLink and GetMerchantItemLink(idx) or nil
            setButtonUpgrade(btn, link, enabled)
        end
    end
end

-- 5. Loot Frame
local function updateLootItems()
    local cfg = Engine.GetConfig()
    local enabled = cfg.showLootArrows == true
    for i = 1, 4 do
        local btn = _G["LootButton" .. i]
        if btn and btn:IsShown() then
            local slot = btn.slot or i
            local link = GetLootSlotLink and GetLootSlotLink(slot) or nil
            setButtonUpgrade(btn, link, enabled)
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
        if iconBtn._oneGearArrow then
            iconBtn._oneGearArrow:Hide()
        end
        return
    end
    local link = GetLootRollItemLink and GetLootRollItemLink(frame.rollID) or nil
    local tipData = Compat.GetLootRollTooltipData and Compat.GetLootRollTooltipData(frame.rollID) or nil
    setButtonUpgrade(iconBtn, link, true, tipData)
end

local function updateGroupLootFrames()
    local count = NUM_GROUP_LOOT_FRAMES or 4
    for i = 1, count do
        updateGroupLootFrame(_G["GroupLootFrame" .. i])
    end
end

function UpgradeArrows.RefreshAll()
    for btn, tex in pairs(trackedArrows) do
        applyArrowStyle(tex, btn)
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

    if _G.Baganator and _G.Baganator.API and _G.Baganator.API.RequestItemButtonsRefresh then
        pcall(_G.Baganator.API.RequestItemButtonsRefresh)
    end

    updateMerchantItems()
    updateQuestRewards()
    updateLootItems()
    updateGroupLootFrames()
end

function UpgradeArrows.GetStatus()
    return {
        initialized = initialized,
        baganatorRegistered = baganatorRegistered,
        rollFramesHooked = rollFramesHooked,
        isDaylightBags = (_G.Baganator and _G.Baganator.DaylightUI) == true,
    }
end

function UpgradeArrows.Initialize()
    if initialized then return end
    initialized = true

    hookBlizzardBags()
    registerBaganatorPlugin()
    if not baganatorRegistered and C_Timer and C_Timer.After then
        C_Timer.After(0.5, registerBaganatorPlugin)
    end

    if QuestInfo_Display then
        hooksecurefunc("QuestInfo_Display", updateQuestRewards)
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
        end
    end)
end
