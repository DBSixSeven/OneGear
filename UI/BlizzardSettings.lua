---@type string, OneGearAddon
local _, OG = ...
local Compat = OG.Compat
local Engine = OG.Engine
local UI = OG.UI
local L = OG.L

local type = type
local math_floor = math.floor
local string_format = string.format

local BlizzardSettings = {}
OG.BlizzardSettings = BlizzardSettings

local initialized = false

---Addon Compartment button handler (defined in OneGear.toc).
function OneGear_OpenOptions()
    if OG.UI and OG.UI.ToggleOptions then
        OG.UI.ToggleOptions()
    end
end

local function round2(v)
    return math_floor(v * 100 + 0.5) / 100
end

local function addHeader(layout, text)
    if layout and _G.CreateSettingsListSectionHeaderInitializer then
        layout:AddInitializer(_G.CreateSettingsListSectionHeaderInitializer(text))
    end
end

local function addActionButton(layout, label, buttonText, tooltip, onClick)
    if layout and _G.CreateSettingsButtonInitializer then
        layout:AddInitializer(_G.CreateSettingsButtonInitializer(label, buttonText, onClick, tooltip, true))
    end
end

function BlizzardSettings.Initialize()
    if initialized then return end
    initialized = true

    if not (_G.Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnCategory) then
        return
    end

    local category, layout = Settings.RegisterVerticalLayoutCategory("OneGear")
    Settings.RegisterAddOnCategory(category)
    OG.SettingsCategoryID = category:GetID()
    layout = layout or (_G.SettingsPanel and _G.SettingsPanel.GetLayout and _G.SettingsPanel:GetLayout(category))

    local varTypes = Settings.VarType or {}
    local VAR_BOOL = varTypes.Boolean or "boolean"
    local VAR_NUM  = varTypes.Number or "number"
    local VAR_STR  = varTypes.String or "string"

    local function registerProxy(key, varType, label, defaultVal, onChanged)
        local variable = "ONEGEAR_" .. key
        return Settings.RegisterProxySetting(
            category,
            variable,
            varType,
            label,
            defaultVal,
            function()
                local val = Engine.GetConfig()[key]
                if val == nil then return defaultVal end
                return val
            end,
            function(val)
                if _G.OneGearDB and _G.OneGearDB.settings then
                    if varType == VAR_NUM and type(val) == "number" then
                        val = round2(val)
                    end
                    _G.OneGearDB.settings[key] = val
                end
                if onChanged then
                    onChanged(val)
                end
            end
        )
    end

    local function invalidateWithArrows()
        Engine.InvalidateCache(false)
    end

    local function invalidateNoArrows()
        Engine.InvalidateCache(true)
    end

    local function createCheck(key, label, defaultVal, tooltip, onChanged)
        local setting = registerProxy(key, VAR_BOOL, label, defaultVal, onChanged)
        Settings.CreateCheckbox(category, setting, tooltip)
    end

    local function createSlider(key, label, defaultVal, minV, maxV, step, fmt, tooltip, onChanged)
        local setting = registerProxy(key, VAR_NUM, label, defaultVal, onChanged)
        local options = Settings.CreateSliderOptions(minV, maxV, step)
        if fmt and _G.MinimalSliderWithSteppersMixin and _G.MinimalSliderWithSteppersMixin.Label then
            local rightLabel = _G.MinimalSliderWithSteppersMixin.Label.Right
            if rightLabel then
                options:SetLabelFormatter(rightLabel, fmt)
            end
        end
        Settings.CreateSlider(category, setting, options, tooltip)
    end

    local function createDropdown(key, label, defaultVal, items, tooltip, onChanged)
        local setting = registerProxy(key, VAR_STR, label, defaultVal, onChanged)
        local function getOptions()
            local container = Settings.CreateControlTextContainer()
            for i = 1, #items do
                container:Add(items[i][1], items[i][2])
            end
            return container:GetData()
        end
        Settings.CreateDropdown(category, setting, getOptions, tooltip)
    end

    -- Quick Actions
    addActionButton(layout, L["Scale & Weight Builder (/og)"], L["Weights"],
        L["Clone built-in specs or build your own custom stat weights."],
        function()
            if UI and UI.OpenTab then UI.OpenTab(2) end
        end)
    addActionButton(layout, L["Import Pawn / OneGear String"], L["Import / Export"],
        L["Paste Pawn v1 or OneGear v1 strings with live validation preview."],
        function()
            if UI and UI.OpenTab then UI.OpenTab(5) end
        end)
    addActionButton(layout, L["Run Gear Diag"], L["Run Diag"],
        nil,
        function()
            if UI and UI.RunDiag then UI.RunDiag() end
        end)

    -- 1. Green Upgrade Arrows
    addHeader(layout, L["Green Upgrade Arrows"])
    createCheck("showBagArrows", L["Show arrows on Bags (Blizzard & DaylightUI)"], true,
        L["Show green upgrade arrows on items in your bags."], invalidateWithArrows)
    createCheck("showQuestArrows", L["Show arrows on Quest Rewards"], true,
        L["Show green upgrade arrows on quest reward items."], invalidateWithArrows)
    createCheck("showMerchantArrows", L["Show arrows on Merchant Items"], true,
        L["Show green upgrade arrows on vendor gear."], invalidateWithArrows)
    createCheck("showLootArrows", L["Show arrows on Loot Slots"], true,
        L["Show green upgrade arrows on looted gear."], invalidateWithArrows)
    createCheck("showRollArrows", L["Show arrows on Need/Greed Rolls"], true,
        L["Show green upgrade arrows on group loot roll frames."], invalidateWithArrows)
    createCheck("checkLevelForArrows", L["Respect item required level for arrows"], true,
        L["Hide arrows on gear above your current character level."], invalidateWithArrows)

    createSlider("minUpgradePercent", L["Minimum Upgrade % for Arrow"], 0.5, 0.0, 10.0, 0.5,
        function(v) return string_format("%.1f%%", v) end,
        nil, invalidateWithArrows)
    createSlider("arrowScale", L["Arrow Size"], 1.1, 0.8, 1.6, 0.1,
        function(v) return string_format("x%.1f", v) end,
        nil, invalidateWithArrows)
    createDropdown("arrowCorner", L["Icon Corner:"], "top_left", {
        { "top_left",     "Top Left" },
        { "top_right",    "Top Right" },
        { "bottom_left",  "Bottom Left" },
        { "bottom_right", "Bottom Right" },
    }, nil, invalidateWithArrows)

    -- 2. Tooltip & Evaluation
    addHeader(layout, L["Tooltip & Evaluation"])
    createCheck("showScoreSummary", L["Show numeric score & Base/Effect summary"], false,
        L["Display raw numeric EP scores and the Base / Effect / Set breakdown line."], invalidateNoArrows)
    createCheck("detailedBreakdown", L["Always show detailed effect math (else Shift)"], false,
        L["Expand per-effect heuristic math without needing to hold Shift."], invalidateNoArrows)
    createCheck("showDowngrades", L["Show downgrades on tooltips"], false,
        L["Also render OneGear lines on downgrades and currently equipped items."], invalidateNoArrows)
    createCheck("showEquippedBaseline", L["Show equipped baseline score"], false,
        L["Append the currently equipped item score next to upgrade percentages."], invalidateNoArrows)
    createCheck("showTooltipArrow", L["Show inline arrow on tooltip upgrades"], true,
        L["Prepend the green upgrade arrow next to +X.X% upgrade text."], invalidateNoArrows)
    createCheck("compactHeader", L["Compact header (hide OneGear title)"], true,
        L["Omit the 'OneGear vX.Y.Z' title line above tooltip results."], invalidateNoArrows)
    createCheck("hideUnusableItems", L["Hide unusable items (when Shift held)"], false,
        L["Suppress OneGear lines on armor or weapons your class cannot equip."], invalidateNoArrows)
    createCheck("normalizeValues", L["Normalize scale scores (sum weights to 1.0)"], false,
        L["Divides displayed scores by each scale's total weight (like Pawn's Normalize values) so scores across specs and imported strings share a comparable scale."],
        invalidateNoArrows)
    createCheck("ignoreEnchantsAndGems", L["Ignore enchants & gems when comparing"], false,
        L["Strips enchants and socketed gems from items during evaluation so unenchanted drops compare fairly against your enchanted gear."],
        invalidateWithArrows)
    createCheck("showEnchantRecs", L["Show best enchant recommendation"], true,
        L["Displays the highest-scoring enchant for this slot and spec on tooltips."],
        invalidateNoArrows)

    createCheck("autoFollowSpec", L["Save & switch scales per spec"], true,
        L["Remembers your checked Class & Custom Scales separately for each specialization / dual spec and switches automatically when you change spec."],
        function(val)
            if val and Engine.SyncToActiveSpec then
                Engine.SyncToActiveSpec()
            end
            Engine.InvalidateCache()
        end)

    -- 3. Heuristics & Proc Math
    addHeader(layout, L["Heuristics & Proc Math"])
    createSlider("defaultPPM", L["Default Proc Rate (RPPM)"], 1.5, 0.5, 4.0, 0.1,
        function(v) return string_format(L["%.1f PPM"], v) end,
        nil, invalidateWithArrows)
    createSlider("burstMultiplier", L["On-Use Burst Multiplier"], 1.25, 1.0, 2.0, 0.05,
        function(v) return string_format("x%.2f", v) end,
        nil, invalidateWithArrows)
    createSlider("conditionalUptime", L["Zone / Creature Conditional Uptime Credit"], 0.15, 0.0, 1.0, 0.05,
        function(v) return string_format("%d%%", math_floor(v * 100 + 0.5)) end,
        nil, invalidateWithArrows)
    createCheck("enableSetBonuses", L["Evaluate Set Bonus gains/breaks"], true,
        L["Credits completing new (N) Set thresholds and penalizes breaking active sets."], invalidateWithArrows)
    createCheck("enableCuratedOverrides", L["Use Curated item overrides"], true,
        L["Applies hand-tuned models for iconic trinkets and proc weapons before generic heuristics."], invalidateWithArrows)

    if Compat.IS_FOREVER then
        createCheck("enforceStatCaps", L["Cap Hit & Expertise at Forever caps"], true,
            L["Stops valuing extra Hit% or Expertise% once your equipped gear & talents reach cap."], invalidateWithArrows)
        createSlider("hitCapOverride", L["Hit Cap % (0 = Auto)"], 0, 0, 16, 0.5,
            function(v) return (v <= 0) and L["Auto"] or string_format("%.1f%%", v) end,
            nil, invalidateWithArrows)
        createSlider("expertiseCapOverride", L["Expertise Cap % (0 = Auto)"], 0, 0, 10, 0.5,
            function(v) return (v <= 0) and L["Auto"] or string_format("%.1f%%", v) end,
            nil, invalidateWithArrows)
    end

    -- 4. Buttons & Interface
    addHeader(layout, L["Buttons"])
    createDropdown("charButtonPosition", L["Character Window Button:"], "auto", {
        { "auto",   L["Auto"] },
        { "left",   L["Left"] },
        { "right",  L["Right"] },
        { "hidden", L["Off"] },
    }, nil, function()
        if OG.CharacterButton and OG.CharacterButton.UpdatePosition then
            OG.CharacterButton.UpdatePosition()
        end
    end)
    createCheck("showMinimapButton", L["Show minimap icon"], true,
        L["Show the OneGear button on the minimap."], function()
            if OG.MinimapButton and OG.MinimapButton.UpdateVisibility then
                OG.MinimapButton.UpdateVisibility()
            end
        end)
end

function BlizzardSettings.Open()
    if _G.Settings and Settings.OpenToCategory and OG.SettingsCategoryID then
        Settings.OpenToCategory(OG.SettingsCategoryID)
    elseif UI and UI.ToggleOptions then
        UI.ToggleOptions()
    end
end
