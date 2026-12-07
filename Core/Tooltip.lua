local _, OG = ...
local Compat = OG.Compat
local Engine = OG.Engine
local L = OG.L

local Tooltip = {}
OG.Tooltip = Tooltip

local COMPARISON_TIPS = {
    ShoppingTooltip1 = true,
    ShoppingTooltip2 = true,
    ItemRefShoppingTooltip1 = true,
    ItemRefShoppingTooltip2 = true,
}

local hookedClear = setmetatable({}, { __mode = "k" })

local function isTooltipEquippedInspect(tooltip)
    local name = tooltip.GetName and tooltip:GetName()
    if name and COMPARISON_TIPS[name] then
        return true
    end
    if tooltip.GetOwner then
        local owner = tooltip:GetOwner()
        local ownerName = owner and owner.GetName and owner:GetName()
        if type(ownerName) == "string" then
            if ownerName:match("^Character.+Slot$") or ownerName:match("^Inspect.+Slot$") then
                return true
            end
        end
    end
    return false
end

local function extractItemLink(tooltip, data)
    if data then
        local link = Compat.SafeText(data.hyperlink)
        if link then return link end
    end
    if tooltip.GetItem then
        local ok, _, link = pcall(tooltip.GetItem, tooltip)
        if ok then
            link = Compat.SafeText(link)
            if link then return link end
        end
    end
    if data and data.id and not Compat.IsSecret(data.id) then
        local _, link = Compat.GetItemInfo(data.id)
        if link then return link end
    end
    return nil
end

local function alreadyHasOneGearLines(tooltip)
    if not tooltip or not tooltip.NumLines or not tooltip.GetName then return false end
    local tName = tooltip:GetName()
    if not tName then return false end
    local n = Compat.SafeNumber(tooltip:NumLines()) or 0
    for i = math.max(1, n - 12), n do
        local fs = _G[tName .. "TextLeft" .. i]
        local txt = fs and Compat.SafeText(fs:GetText())
        if txt and txt:find("OneGear", 1, true) then
            return true
        end
    end
    return false
end

local function getInlineArrowMarkup()
    return "|TInterface\\AddOns\\OneGear\\Textures\\UpgradeArrow:14:14|t "
end

local function formatDelta(res, config)
    if not res.usable and res.usabilityNote then
        return "|cffff8800(" .. L[res.usabilityNote] .. ")|r"
    end
    if res.isEquipped then
        return "|cff44ddff" .. L["(Equipped)"] .. "|r"
    end
    local vsSuffix = ""
    if config and config.showEquippedBaseline and res.compareScore ~= nil and res.compareScore > 0 then
        vsSuffix = string.format(L[" (vs %.1f)"], res.compareScore)
    end
    if res.isUpgrade then
        local arrow = (config and config.showTooltipArrow ~= false) and getInlineArrowMarkup() or ""
        if res.compareScore == 0 and res.usabilityNote then
            return string.format("%s|cff33ff66+%d%% (%s)|r", arrow, math.floor(res.deltaPct + 0.5), L[res.usabilityNote])
        end
        local upgTxt = string.format(L["+%.1f%% upgrade"], res.deltaPct)
        return string.format("%s|cff33ff66%s|r%s", arrow, upgTxt, vsSuffix)
    end
    if res.deltaPct < -0.05 then
        local note = res.usabilityNote and (" " .. L[res.usabilityNote]) or ""
        return string.format("|cffff6666%.1f%%%s|r%s", res.deltaPct, note, vsSuffix)
    end
    return "|cffaaaaaa=0.0%|r" .. vsSuffix
end

local function onTooltipItem(tooltip, data)
    if not tooltip or not tooltip.AddLine or not tooltip.AddDoubleLine then return end
    local itemLink = extractItemLink(tooltip, data)
    if not itemLink then return end

    if not hookedClear[tooltip] and tooltip.HookScript then
        hookedClear[tooltip] = true
        tooltip:HookScript("OnTooltipCleared", function(t) t._oneGearRendered = nil end)
        tooltip:HookScript("OnHide", function(t) t._oneGearRendered = nil end)
    end

    if tooltip._oneGearRendered == itemLink or alreadyHasOneGearLines(tooltip) then
        return
    end

    local isEquipped = isTooltipEquippedInspect(tooltip)
    local eval = Engine.EvaluateItem(itemLink, data, isEquipped, tooltip)
    if not eval or not eval.results or #eval.results == 0 then
        return
    end

    local config = Engine.GetConfig()
    local shiftHeld = (IsShiftKeyDown and IsShiftKeyDown()) == true
    local showDetails = config.detailedBreakdown or shiftHeld
    local showSummary = config.showScoreSummary or showDetails
    local minPct = config.minUpgradePercent or 0.5

    local rowsToShow = {}
    for _, res in ipairs(eval.results) do
        if showDetails or config.showDowngrades then
            if not (config.hideUnusableItems and not shiftHeld and not res.usable) then
                table.insert(rowsToShow, res)
            end
        elseif res.usable and res.isUpgrade and not res.isEquipped and (res.deltaPct or 0) >= minPct then
            table.insert(rowsToShow, res)
        end
    end

    if #rowsToShow == 0 then
        return
    end

    tooltip._oneGearRendered = itemLink

    tooltip:AddLine(" ")
    if not config.compactHeader then
        local bandTag = Engine.GetBandLabel and Engine.GetBandLabel(Engine.GetBand()) or ""
        tooltip:AddLine(string.format("|cff66ccffOneGear|r |cff888888v%s [%s]|r", OG.VERSION, bandTag))
    end

    for _, res in ipairs(rowsToShow) do
        local s = res.scale
        local headerLeft
        if showSummary then
            headerLeft = string.format("|cff%s%s|r: |cffffffff%.1f|r", s.colorHex, s.label, res.totalScore)
        else
            headerLeft = string.format("|cff%s%s|r", s.colorHex, s.label)
        end
        local headerRight = formatDelta(res, config)
        tooltip:AddDoubleLine(headerLeft, headerRight)

        if showSummary then
            local parts = { string.format(L["Base: %.1f"], res.baseScore) }
            if res.effectScore ~= 0 or res.sourceTag then
                local tag = res.sourceTag and (" [" .. res.sourceTag .. "]") or ""
                table.insert(parts, string.format(L["Effect%s: %+.1f"], tag, res.effectScore))
            end
            if res.setDelta ~= 0 then
                table.insert(parts, string.format(L["Set: %+.1f"], res.setDelta))
            end
            if res.hasUnparsed then
                table.insert(parts, "|cffffaa33" .. L["Unparsed effect"] .. "|r")
            end
            if showDetails and not s.isCustom then
                table.insert(parts, "|cff8899aa[" .. (s.bandLabel or Engine.GetBandLabel(s.band)) .. "]|r")
            end

            tooltip:AddLine("  " .. table.concat(parts, " |cff777777||r "), 0.78, 0.78, 0.78)
        end

        if showDetails then
            for _, line in ipairs(res.breakdown) do
                tooltip:AddLine("    • " .. line, 0.65, 0.85, 0.95)
            end
            if res.hasUnparsed and res.unparsedEffects then
                for _, raw in ipairs(res.unparsedEffects) do
                    tooltip:AddLine("    ? " .. raw, 0.95, 0.72, 0.25, true)
                end
            end
        end
    end

    if tooltip.Show then
        tooltip:Show()
    end
end

function Tooltip.Initialize()
    Compat.RegisterItemTooltipHook(onTooltipItem)
end
