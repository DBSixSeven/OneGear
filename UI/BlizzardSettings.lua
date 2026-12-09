---@type string, OneGearAddon
local _, OG = ...
local Engine = OG.Engine
local UI = OG.UI
local L = OG.L

local ipairs = ipairs
local math_floor = math.floor
local math_max = math.max
local math_min = math.min
local string_format = string.format
local table_insert = table.insert

local BlizzardSettings = {}
OG.BlizzardSettings = BlizzardSettings

local panel = nil
local syncCallbacks = {}

---Addon Compartment button handler (defined in OneGear.toc).
function OneGear_OpenOptions()
    if OG.UI and OG.UI.ToggleOptions then
        OG.UI.ToggleOptions()
    end
end

local function addCheck(parent, label, x, y, getter, setter, affectsArrows)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", x, y)
    local fs = cb.Text or cb.text
    if not fs then
        fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    else
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        fs:SetFontObject(GameFontHighlightSmall)
    end
    fs:SetText(label)
    cb:SetScript("OnClick", function(self)
        setter(self:GetChecked() and true or false)
        Engine.InvalidateCache(not affectsArrows)
    end)
    table_insert(syncCallbacks, function()
        cb:SetChecked(getter() == true)
    end)
    return cb
end

local function addSlider(parent, label, minV, maxV, step, x, y, w, getter, setter, fmt, affectsArrows)
    local width = w or 220
    local white = (OG.Theme and OG.Theme.WHITE) or "Interface\\Buttons\\WHITE8X8"

    local title = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    title:SetPoint("TOPLEFT", x, y)

    local slider = CreateFrame("Slider", nil, parent)
    slider:SetPoint("TOPLEFT", x + 2, y - 18)
    slider:SetSize(width, 16)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minV, maxV)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:EnableMouse(true)

    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetTexture(white)
    track:SetHeight(4)
    track:SetPoint("LEFT", slider, "LEFT", 0, 0)
    track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
    track:SetVertexColor(0.25, 0.28, 0.35, 0.9)

    local fill = slider:CreateTexture(nil, "ARTWORK")
    fill:SetTexture(white)
    fill:SetHeight(4)
    fill:SetPoint("LEFT", track, "LEFT", 0, 0)
    fill:SetVertexColor(0.90, 0.73, 0.40, 1.0)

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(white)
    thumb:SetSize(10, 14)
    thumb:SetVertexColor(0.97, 0.98, 1.00, 1.0)
    slider:SetThumbTexture(thumb)

    local lowLbl = slider:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    lowLbl:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -1)
    lowLbl:SetText(fmt(minV))

    local highLbl = slider:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    highLbl:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, -1)
    highLbl:SetText(fmt(maxV))

    local syncing = false
    local function syncVisuals(val)
        title:SetText(label .. ": |cff66ccff" .. fmt(val) .. "|r")
        local pct = 0
        if maxV > minV then
            pct = math_max(0, math_min(1, (val - minV) / (maxV - minV)))
        end
        fill:SetWidth(math_max(1, pct * width))
    end

    slider:SetScript("OnValueChanged", function(_, value)
        if syncing then return end
        local rounded = math_floor((value / step) + 0.5) * step
        setter(rounded)
        syncVisuals(rounded)
        Engine.InvalidateCache(not affectsArrows)
    end)

    table_insert(syncCallbacks, function()
        syncing = true
        local cur = getter()
        slider:SetValue(cur)
        syncVisuals(cur)
        syncing = false
    end)
end

local function addButton(parent, text, w, h, x, y, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(w, h)
    btn:SetPoint("TOPLEFT", x, y)
    btn:SetText(text)
    btn:SetScript("OnClick", onClick)
    return btn
end

function BlizzardSettings.Initialize()
    if panel then return end

    panel = CreateFrame("Frame", "OneGearSettingsPanel", UIParent)
    panel.name = "OneGear"

    local logo = panel:CreateTexture(nil, "ARTWORK")
    logo:SetSize(28, 28)
    logo:SetPoint("TOPLEFT", 16, -14)
    logo:SetTexture(OG.Theme and OG.Theme.LOGO_TEXTURE or "Interface\\AddOns\\OneGear\\Textures\\Logo")

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    title:SetText("|cffE6BA66OneGear|r |cff999999v" .. OG.VERSION .. "|r")

    local sub = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 16, -46)
    sub:SetText(L["Standalone gear evaluator with stat weights, proc/use heuristics, set bonuses, and upgrade arrows."])

    addButton(panel, L["Scale & Weight Builder (/og)"], 190, 24, 16, -68, function()
        if UI and UI.OpenTab then UI.OpenTab(2) end
    end)
    addButton(panel, L["Import Pawn / OneGear String"], 190, 24, 216, -68, function()
        if UI and UI.OpenTab then UI.OpenTab(5) end
    end)
    addButton(panel, L["Run Gear Diag"], 120, 24, 416, -68, function()
        if UI and UI.RunDiag then UI.RunDiag() end
    end)

    -- Left column: Upgrade Arrows & Heuristics
    local hArrows = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hArrows:SetPoint("TOPLEFT", 16, -104)
    hArrows:SetText(L["Green Upgrade Arrows"])

    addCheck(panel, L["Show arrows on Bags (Blizzard & DaylightUI)"], 16, -124,
        function() return Engine.GetConfig().showBagArrows ~= false end,
        function(v) _G.OneGearDB.settings.showBagArrows = v end, true)
    addCheck(panel, L["Show arrows on Quest Rewards"], 16, -148,
        function() return Engine.GetConfig().showQuestArrows ~= false end,
        function(v) _G.OneGearDB.settings.showQuestArrows = v end, true)
    addCheck(panel, L["Show arrows on Merchant Items"], 16, -172,
        function() return Engine.GetConfig().showMerchantArrows ~= false end,
        function(v) _G.OneGearDB.settings.showMerchantArrows = v end, true)
    addCheck(panel, L["Show arrows on Loot Slots"], 16, -196,
        function() return Engine.GetConfig().showLootArrows ~= false end,
        function(v) _G.OneGearDB.settings.showLootArrows = v end, true)
    addCheck(panel, L["Show arrows on Need/Greed Rolls"], 16, -220,
        function() return Engine.GetConfig().showRollArrows ~= false end,
        function(v) _G.OneGearDB.settings.showRollArrows = v end, true)
    addCheck(panel, L["Respect item required level for arrows"], 16, -244,
        function() return Engine.GetConfig().checkLevelForArrows ~= false end,
        function(v) _G.OneGearDB.settings.checkLevelForArrows = v end, true)
    addCheck(panel, L["Show button on Character Window"], 16, -268,
        function() return (Engine.GetConfig().charButtonPosition or "auto") ~= "hidden" end,
        function(v)
            _G.OneGearDB.settings.charButtonPosition = v and "auto" or "hidden"
            if OG.CharacterButton and OG.CharacterButton.UpdatePosition then
                OG.CharacterButton.UpdatePosition()
            end
        end, false)
    addCheck(panel, L["Show minimap icon"], 16, -292,
        function() return Engine.GetConfig().showMinimapButton ~= false end,
        function(v)
            _G.OneGearDB.settings.showMinimapButton = v
            if OG.MinimapButton and OG.MinimapButton.UpdateVisibility then
                OG.MinimapButton.UpdateVisibility()
            end
        end, false)

    addSlider(panel, L["Minimum Upgrade % for Arrow"], 0.0, 10.0, 0.5, 16, -324, 240,
        function() return Engine.GetConfig().minUpgradePercent or 0.5 end,
        function(v) _G.OneGearDB.settings.minUpgradePercent = v end,
        function(v) return string_format("%.1f%%", v) end, true)

    addSlider(panel, L["Arrow Size"], 0.8, 1.6, 0.1, 16, -380, 240,
        function() return Engine.GetConfig().arrowScale or 1.1 end,
        function(v) _G.OneGearDB.settings.arrowScale = v end,
        function(v) return string_format("x%.1f", v) end, true)

    -- Right column: Tooltip & Heuristics
    local hTip = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hTip:SetPoint("TOPLEFT", 310, -104)
    hTip:SetText(L["Tooltip & Evaluation"])

    addCheck(panel, L["Always show detailed effect math (else Shift)"], 310, -124,
        function() return Engine.GetConfig().detailedBreakdown == true end,
        function(v) _G.OneGearDB.settings.detailedBreakdown = v end, false)
    addCheck(panel, L["Show numeric score & Base/Effect summary"], 310, -148,
        function() return Engine.GetConfig().showScoreSummary == true end,
        function(v) _G.OneGearDB.settings.showScoreSummary = v end, false)
    addCheck(panel, L["Show downgrades on tooltips"], 310, -172,
        function() return Engine.GetConfig().showDowngrades == true end,
        function(v) _G.OneGearDB.settings.showDowngrades = v end, false)
    addCheck(panel, L["Show equipped baseline score"], 310, -196,
        function() return Engine.GetConfig().showEquippedBaseline == true end,
        function(v) _G.OneGearDB.settings.showEquippedBaseline = v end, false)
    addCheck(panel, L["Show inline arrow on tooltip upgrades"], 310, -220,
        function() return Engine.GetConfig().showTooltipArrow ~= false end,
        function(v) _G.OneGearDB.settings.showTooltipArrow = v end, false)
    addCheck(panel, L["Hide unusable items (when Shift held)"], 310, -244,
        function() return Engine.GetConfig().hideUnusableItems == true end,
        function(v) _G.OneGearDB.settings.hideUnusableItems = v end, false)
    addCheck(panel, L["Evaluate Set Bonus gains/breaks"], 310, -268,
        function() return Engine.GetConfig().enableSetBonuses ~= false end,
        function(v) _G.OneGearDB.settings.enableSetBonuses = v end, true)
    addCheck(panel, L["Use Curated item overrides"], 310, -292,
        function() return Engine.GetConfig().enableCuratedOverrides ~= false end,
        function(v) _G.OneGearDB.settings.enableCuratedOverrides = v end, true)

    addSlider(panel, L["Default Proc Rate (RPPM)"], 0.5, 4.0, 0.1, 310, -324, 230,
        function() return Engine.GetConfig().defaultPPM or 1.5 end,
        function(v) _G.OneGearDB.settings.defaultPPM = v end,
        function(v) return string_format(L["%.1f PPM"], v) end, true)

    addSlider(panel, L["On-Use Burst Multiplier"], 1.0, 2.0, 0.05, 310, -378, 230,
        function() return Engine.GetConfig().burstMultiplier or 1.25 end,
        function(v) _G.OneGearDB.settings.burstMultiplier = v end,
        function(v) return string_format("x%.2f", v) end, true)

    panel:SetScript("OnShow", function()
        for _, fn in ipairs(syncCallbacks) do fn() end
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, "OneGear")
        Settings.RegisterAddOnCategory(category)
        OG.SettingsCategoryID = category:GetID()
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

function BlizzardSettings.Open()
    if Settings and Settings.OpenToCategory and OG.SettingsCategoryID then
        Settings.OpenToCategory(OG.SettingsCategoryID)
    elseif InterfaceOptionsFrame_OpenToCategory and panel then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    elseif UI and UI.ToggleOptions then
        UI.ToggleOptions()
    end
end
