---@type string, OneGearAddon
local _, OG = ...
local Compat = OG.Compat
local Engine = OG.Engine
local Parser = OG.Parser
local L = OG.L

local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local tostring = tostring
local type = type
local select = select
local pcall = pcall
local math_abs = math.abs
local math_min = math.min
local math_floor = math.floor
local string_format = string.format
local table_insert = table.insert
local table_concat = table.concat
local table_sort = table.sort

local UI = {}
OG.UI = UI

local mainFrame = nil
local activeTab = 1
local tabPanels = {}
local tabButtons = {}
local refreshCallbacks = {}
local charBadgeFS = nil
local selectedWeightScaleKey = nil
local selectedExportScaleKey = nil

local function printMsg(msg)
    print("|cff66ccffOneGear:|r " .. tostring(msg))
end

local PAGES = {
    { key = "scales",     label = L["Scales"] },
    { key = "weights",    label = L["Weights"] },
    { key = "heuristics", label = L["Heuristics"] },
    { key = "arrows",     label = L["Arrows & UI"] },
    { key = "import",     label = L["Import / Export"] },
    { key = "overrides",  label = L["Overrides"] },
    { key = "compare",    label = L["Compare"] },
}

-- Native Blizzard widget helpers

local function createSectionHeader(parent, text, y)
    local hdr = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hdr:SetPoint("TOPLEFT", 2, y)
    hdr:SetText(text)

    local div = parent:CreateTexture(nil, "ARTWORK")
    div:SetTexture("Interface\\Common\\UI-TooltipDivider-Transparent")
    div:SetHeight(6)
    div:SetPoint("TOPLEFT", 0, y - 13)
    div:SetPoint("TOPRIGHT", 0, y - 13)
    div:SetAlpha(0.65)
    return hdr
end

local function createCheckRow(parent, label, desc, getter, setter, width)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb._ogGetter = getter
    cb._ogSetter = setter

    local fs = cb.Text or cb.text ---@type FontString?
    if not fs then
        fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    else
        fs:ClearAllPoints()
        fs:SetFontObject(GameFontHighlightSmall)
    end
    fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    if width then
        fs:SetWidth(width)
    end
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    fs:SetText(label)
    cb._ogLabelFS = fs
    cb:SetHitRectInsets(0, -(width or 240), 0, 0)

    cb:SetScript("OnClick", function(self)
        local val = self:GetChecked() and true or false
        self._ogSetter(val)
    end)

    if desc then
        cb:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(label, 1, 0.82, 0)
                GameTooltip:AddLine(desc, 1, 1, 1, true)
                GameTooltip:Show()
            end
        end)
        cb:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
    end

    function cb:Refresh()
        self:SetChecked(self._ogGetter() == true)
    end

    return cb
end

local function createNativeSlider(parent, label, minV, maxV, step, width, getter, setter, fmt)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width or 260, 44)

    local lbl = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("TOPLEFT", 4, 0)
    lbl:SetText(label)

    local valTxt = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    valTxt:SetPoint("TOPRIGHT", -4, 0)

    local syncing = false
    local function updateLabel(val)
        valTxt:SetText(fmt(val))
    end

    local slider = CreateFrame("Slider", nil, holder, "MinimalSliderWithSteppersTemplate") ---@type any
    -- MinimalSliderWithSteppersTemplate renders Left/Right labels outside its frame bounds;
    -- inset the slider so min/max labels stay inside `holder` (`[0, width]`).
    local labelInset = 56
    slider:SetPoint("TOPLEFT", labelInset, -14)
    slider:SetSize(math.max(100, (width or 260) - labelInset * 2), 22)

    local steps = math_floor(((maxV - minV) / step) + 0.5)
    local lblMixin = _G.MinimalSliderWithSteppersMixin and _G.MinimalSliderWithSteppersMixin.Label
    local formatters = {}
    if lblMixin then
        if lblMixin.Left then
            formatters[lblMixin.Left] = function() return fmt(minV) end
        end
        if lblMixin.Right then
            formatters[lblMixin.Right] = function() return fmt(maxV) end
        end
    end

    slider:Init(getter() or minV, minV, maxV, steps, formatters)
    slider:RegisterCallback("OnValueChanged", function()
        if syncing then return end
        local raw = slider.Slider and slider.Slider:GetValue() or getter() or minV
        local rounded = math_floor((raw / step) + 0.5) * step
        setter(rounded)
        updateLabel(rounded)
    end)

    function holder:Refresh()
        syncing = true
        local cur = getter()
        if cur == nil then cur = minV end
        if slider.SetValue then
            slider:SetValue(cur)
        elseif slider.Slider then
            slider.Slider:SetValue(cur)
        end
        updateLabel(cur)
        syncing = false
    end

    return holder
end

local function createNativeDropdown(parent, width, itemsOrFn, getter, setter)
    local dd = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    dd:SetWidth(width or 160)
    dd:SetupMenu(function(_, rootDescription)
        local function isSelected(val)
            return getter() == val
        end
        local function setSelected(val)
            setter(val)
        end
        local items = (type(itemsOrFn) == "function") and itemsOrFn() or itemsOrFn
        for _, item in ipairs(items) do
            rootDescription:CreateRadio(item.label, isSelected, setSelected, item.id)
        end
    end)

    function dd:Refresh()
        if self.GenerateMenu then
            self:GenerateMenu()
        end
    end

    return dd
end

local function createInputBox(parent, w, h, numeric)
    local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    eb:SetSize(w or 120, h or 20)
    eb:SetAutoFocus(false)
    eb:SetTextInsets(2, 2, 0, 0)
    if numeric then
        eb:SetNumeric(true)
    end
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return eb
end

local function selectTab(index)
    index = (index and PAGES[index]) and index or 1
    activeTab = index

    for i, panel in ipairs(tabPanels) do
        if i == index then
            panel:Show()
            if refreshCallbacks[i] then refreshCallbacks[i]() end
        else
            panel:Hide()
        end
    end

    if mainFrame and _G.PanelTemplates_SetTab then
        _G.PanelTemplates_SetTab(mainFrame, index)
    end
end

-- Page 1: Scales & Tooltip Display
local function buildScalesPage(panel)
    createSectionHeader(panel, L["Class & Custom Scales"], 0)

    local scaleRows = {}
    local function onScaleRowClick(self)
        local key = self._ogScaleKey
        if not key or not _G.OneGearCharDB then
            self:SetChecked(false)
            return
        end
        _G.OneGearCharDB.visibleScales = _G.OneGearCharDB.visibleScales or {}
        _G.OneGearCharDB.visibleScales[key] = self:GetChecked() and true or nil
        if Engine.SaveCurrentSpecScales then
            Engine.SaveCurrentSpecScales()
        end
        Engine.InvalidateCache()
    end

    local function rebuildScaleRows()
        for _, r in ipairs(scaleRows) do r:Hide() end
        local classFile = select(1, Compat.GetPlayerClass())
        local available = Engine.GetAvailableScales(classFile)
        local charDB = _G.OneGearCharDB or {}
        charDB.visibleScales = charDB.visibleScales or {}

        for idx, s in ipairs(available) do
            if idx <= 10 then
                local row = scaleRows[idx]
                if not row then
                    row = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
                    row:SetSize(24, 24)
                    local fs = row.Text or row.text or row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    fs:ClearAllPoints()
                    fs:SetFontObject(GameFontHighlightSmall)
                    fs:SetPoint("LEFT", row, "RIGHT", 4, 0)
                    fs:SetWidth(260)
                    fs:SetJustifyH("LEFT")
                    fs:SetWordWrap(false)
                    row._ogLbl = fs
                    row:SetHitRectInsets(0, -260, 0, 0)
                    row:SetScript("OnClick", onScaleRowClick)
                    scaleRows[idx] = row
                end
                local col = (idx > 5) and 308 or 6
                local rIdx = (idx - 1) % 5
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", col, -24 - rIdx * 24)

                row._ogScaleKey = s.scaleKey
                local tag = s.isCustom
                    and (" |cff33ff66" .. L["[Custom]"] .. "|r")
                    or string_format(" |cffaaaaaa(%s)|r", s.role)
                row._ogLbl:SetText(string_format("|cff%s%s|r%s", s.colorHex, s.label, tag))
                row:SetChecked(charDB.visibleScales[s.scaleKey] == true)
                row:Show()
            end
        end
    end

    local btnNew = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnNew:SetSize(130, 22)
    btnNew:SetPoint("TOPLEFT", 6, -152)
    btnNew:SetText(L["New Blank Scale"])
    btnNew:SetScript("OnClick", function()
        local classFile = select(1, Compat.GetPlayerClass())
        local newKey = Engine.CreateCustomScale(L["My Scale"], classFile, "MELEE", nil)
        if newKey then
            selectedWeightScaleKey = newKey
            selectTab(2)
        end
    end)

    local btnClone = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnClone:SetSize(165, 22)
    btnClone:SetPoint("LEFT", btnNew, "RIGHT", 8, 0)
    btnClone:SetText(L["Clone Active to Weights"])
    btnClone:SetScript("OnClick", function()
        local vis = Engine.GetVisibleScales()
        local src = vis[1]
        if src then
            local newKey = Engine.CreateCustomScale(src.label .. " (" .. L["Custom"] .. ")", src.class, src.role, src.scaleKey)
            if newKey then
                selectedWeightScaleKey = newKey
                selectTab(2)
            end
        end
    end)

    local cbAutoSpec = createCheckRow(
        panel,
        L["Save & switch scales per spec"],
        L["Remembers your checked Class & Custom Scales separately for each specialization / dual spec and switches automatically when you change spec."],
        function()
            return Engine.GetConfig().autoFollowSpec ~= false
        end,
        function(val)
            if _G.OneGearDB and _G.OneGearDB.settings then
                _G.OneGearDB.settings.autoFollowSpec = val
            end
            if val and Engine.SyncToActiveSpec then
                Engine.SyncToActiveSpec()
                rebuildScaleRows()
            end
            Engine.InvalidateCache()
        end,
        240
    )
    cbAutoSpec:SetPoint("LEFT", btnClone, "RIGHT", 14, 0)

    createSectionHeader(panel, L["Tooltip Display"], -188)

    local rows = {}
    local defs = {
        { L["Show score & Base/Effect summary"], L["Display raw numeric EP scores and the Base / Effect / Set breakdown line."], "showScoreSummary", false },
        { L["Always show detailed math (else hold Shift)"], L["Expand per-effect heuristic math without needing to hold Shift."], "detailedBreakdown", false },
        { L["Show downgrades on tooltips"], L["Also render OneGear lines on downgrades and currently equipped items."], "showDowngrades", false },
        { L["Show equipped baseline score (vs X.X)"], L["Append the currently equipped item score next to upgrade percentages."], "showEquippedBaseline", false },
        { L["Show green arrow on tooltip upgrades"], L["Prepend the green upgrade arrow next to +X.X% upgrade text."], "showTooltipArrow", true },
        { L["Compact header (hide OneGear title)"], L["Omit the 'OneGear vX.Y.Z' title line above tooltip results."], "compactHeader", true },
        { L["Hide unusable items (when Shift held)"], L["Suppress OneGear lines on armor or weapons your class cannot equip."], "hideUnusableItems", false },
        { L["Normalize scale scores (sum weights to 1.0)"], L["Divides displayed scores by each scale's total weight (like Pawn's Normalize values) so scores across specs and imported strings share a comparable scale."], "normalizeValues", false },
        { L["Ignore enchants & gems when comparing"], L["Strips enchants and socketed gems from items during evaluation so unenchanted drops compare fairly against your enchanted gear."], "ignoreEnchantsAndGems", false },
        { L["Show best enchant recommendation"], L["Displays the highest-scoring enchant for this slot and spec on tooltips."], "showEnchantRecs", true },
    }
    for i, d in ipairs(defs) do
        local key, defVal = d[3], d[4]
        local r = createCheckRow(
            panel, d[1], d[2],
            function()
                local v = Engine.GetConfig()[key]
                if v == nil then return defVal end
                return v == true
            end,
            function(val)
                if _G.OneGearDB and _G.OneGearDB.settings then
                    _G.OneGearDB.settings[key] = val
                end
                Engine.InvalidateCache(key ~= "ignoreEnchantsAndGems")
            end,
            540
        )
        r:SetPoint("TOPLEFT", 6, -210 - (i - 1) * 21)
        rows[i] = r
    end

    return function()
        rebuildScaleRows()
        cbAutoSpec:Refresh()
        for _, r in ipairs(rows) do r:Refresh() end
    end
end

-- Page 2: Custom Scale & Weight Builder
local STAT_GROUPS = {
    {
        title = "Primary Stats",
        stats = {
            { "Strength", "Strength" }, { "Agility", "Agility" },
            { "Stamina", "Stamina" },   { "Intellect", "Intellect" },
            { "Spirit", "Spirit" },
        },
    },
    {
        title = "Physical Offense",
        stats = {
            { "Ap", "Attack Power" },         { "Rap", "Ranged AP" },
            { "FeralAp", "Feral AP" },        { "MeleeDps", "Melee DPS" },
            { "RangedDps", "Ranged DPS" },    { "ArmorPenetration", "Armor Pen" },
        },
    },
    Compat.IS_RETAIL and {
        title = "Secondary & Tertiary Stats",
        stats = {
            { "CritRating", "Crit" },          { "HasteRating", "Haste" },
            { "MasteryRating", "Mastery" },    { "Versatility", "Versatility" },
            { "Leech", "Leech" },              { "Avoidance", "Avoidance" },
            { "Speed", "Speed" },              { "Socket", "Socket" },
        },
    } or {
        title = "Ratings (per 1% on Forever)",
        stats = {
            { "CritRating", "Crit %" },       { "HitRating", "Hit %" },
            { "HasteRating", "Haste %" },     { "ExpertiseRating", "Expertise %" },
        },
    },
    {
        title = "Spell & Healing",
        stats = {
            { "SpellDamage", "Spell Dmg" },        { "Healing", "Healing" },
            { "HolySpellDamage", "Holy Dmg" },     { "FireSpellDamage", "Fire Dmg" },
            { "FrostSpellDamage", "Frost Dmg" },   { "ArcaneSpellDamage", "Arcane Dmg" },
            { "NatureSpellDamage", "Nature Dmg" }, { "ShadowSpellDamage", "Shadow Dmg" },
            { "SpellPenetration", "Spell Pen" },
        },
    },
    {
        title = "Regen & Pools",
        stats = {
            { "Mp5", "Mana / 5s" }, { "Hp5", "Health / 5s" },
            { "Mana", "Mana" },     { "Health", "Health" },
        },
    },
    {
        title = "Defensive",
        stats = {
            { "Armor", "Armor" },               { "DefenseRating", "Defense" },
            { "DodgeRating", "Dodge %" },       { "ParryRating", "Parry %" },
            { "BlockRating", "Block %" },       { "BlockValue", "Block Value" },
            { "AllResist", "All Resist" },
        },
    },
    {
        title = "Special / Proc Conversions",
        stats = {
            { "ProcDps", "Proc DPS" }, { "ProcHps", "Proc HPS" },
        },
    },
}

local ROLES = {
    { id = "MELEE",  label = "MELEE" },
    { id = "RANGED", label = "RANGED" },
    { id = "CASTER", label = "CASTER" },
    { id = "HEALER", label = "HEALER" },
    { id = "TANK",   label = "TANK" },
}

local function buildWeightsPage(panel)
    local classFile = select(1, Compat.GetPlayerClass())
    local currentScaleRef = { s = nil }
    local syncEditor

    local function getCurrentScale()
        local available = Engine.GetAvailableScales(classFile)
        if #available == 0 then return nil, available, 1 end
        for i, s in ipairs(available) do
            if s.scaleKey == selectedWeightScaleKey then return s, available, i end
        end
        local vis = Engine.GetVisibleScales()
        local targetKey = vis[1] and vis[1].scaleKey or available[1].scaleKey
        for i, s in ipairs(available) do
            if s.scaleKey == targetKey then
                selectedWeightScaleKey = s.scaleKey
                return s, available, i
            end
        end
        selectedWeightScaleKey = available[1].scaleKey
        return available[1], available, 1
    end

    local scaleLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    scaleLbl:SetPoint("TOPLEFT", 4, -6)
    scaleLbl:SetText(L["Scales"] .. ":")

    local scaleDropdown = createNativeDropdown(
        panel, 220,
        function()
            local avail = Engine.GetAvailableScales(classFile)
            local items = {}
            for _, s in ipairs(avail) do
                local tag = s.isCustom and (" " .. L["[Custom]"]) or ""
                table_insert(items, { id = s.scaleKey, label = string_format("|cff%s%s|r%s", s.colorHex, s.label, tag) })
            end
            return items
        end,
        function()
            local s = getCurrentScale()
            return s and s.scaleKey or nil
        end,
        function(val)
            selectedWeightScaleKey = val
            syncEditor()
        end
    )
    scaleDropdown:SetPoint("LEFT", scaleLbl, "RIGHT", 8, 0)

    local btnDelete = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnDelete:SetSize(64, 22)
    btnDelete:SetPoint("TOPRIGHT", -2, -2)
    btnDelete:SetText(L["Delete"])

    local btnClone = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnClone:SetSize(64, 22)
    btnClone:SetPoint("RIGHT", btnDelete, "LEFT", -4, 0)
    btnClone:SetText(L["Clone"])

    local btnNew = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnNew:SetSize(56, 22)
    btnNew:SetPoint("RIGHT", btnClone, "LEFT", -4, 0)
    btnNew:SetText(L["New"])

    local nameLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nameLbl:SetPoint("TOPLEFT", 4, -36)
    nameLbl:SetText(L["Name:"])

    local nameBox = createInputBox(panel, 175, 20, false)
    nameBox:SetPoint("LEFT", nameLbl, "RIGHT", 10, 0)

    local roleLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    roleLbl:SetPoint("LEFT", nameBox, "RIGHT", 16, 0)
    roleLbl:SetText(L["Role:"])

    local roleDropdown = createNativeDropdown(
        panel, 120, ROLES,
        function() return currentScaleRef.s and currentScaleRef.s.role or "MELEE" end,
        function(newRole)
            local s = currentScaleRef.s
            if s and s.isCustom then
                Engine.UpdateCustomScaleMeta(s.scaleKey, nil, newRole)
            end
        end
    )
    roleDropdown:SetPoint("LEFT", roleLbl, "RIGHT", 8, 0)

    local readOnlyNote = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    readOnlyNote:SetPoint("TOPLEFT", 4, -60)
    readOnlyNote:SetText(L["Built-in scale (read-only). Click Clone to customize weights."])

    local listBox = CreateFrame("Frame", nil, panel, "InsetFrameTemplate")
    listBox:SetPoint("TOPLEFT", 0, -78)
    listBox:SetPoint("BOTTOMRIGHT", 0, 0)

    local scroll = CreateFrame("ScrollFrame", nil, listBox, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(560, 620)
    scroll:SetScrollChild(content)

    local statInputs = {}
    local y = -4
    for _, grp in ipairs(STAT_GROUPS) do
        local gHdr = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        gHdr:SetPoint("TOPLEFT", 6, y)
        gHdr:SetText(L[grp.title])
        y = y - 18

        for i, pair in ipairs(grp.stats) do
            local statKey, statLabel = pair[1], L[pair[2]]
            local col = ((i - 1) % 2) * 280
            local lbl = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            lbl:SetPoint("TOPLEFT", 12 + col, y - 3)
            lbl:SetWidth(155)
            lbl:SetJustifyH("LEFT")
            lbl:SetText(statLabel)

            local eb = createInputBox(content, 82, 20, false)
            eb:SetPoint("TOPLEFT", 174 + col, y)
            eb._ogStatKey = statKey
            statInputs[statKey] = eb

            if i % 2 == 0 or i == #grp.stats then
                y = y - 24
            end
        end
        y = y - 8
    end
    content:SetHeight(math_abs(y) + 10)

    nameBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local s = currentScaleRef.s
        if s and s.isCustom then
            Engine.UpdateCustomScaleMeta(s.scaleKey, self:GetText(), nil)
            syncEditor()
        end
    end)
    nameBox:SetScript("OnEditFocusLost", function(self)
        local s = currentScaleRef.s
        if s and s.isCustom and self:GetText() ~= s.label then
            Engine.UpdateCustomScaleMeta(s.scaleKey, self:GetText(), nil)
            syncEditor()
        end
    end)

    local function onStatEnterPressed(self)
        self:ClearFocus()
        local s = currentScaleRef.s
        if s and s.isCustom and self._ogStatKey then
            local num = tonumber(self:GetText()) or 0
            Engine.UpdateCustomScaleWeight(s.scaleKey, self._ogStatKey, num)
        end
    end

    local function onStatFocusLost(self)
        local s = currentScaleRef.s
        local statKey = self._ogStatKey
        if s and s.isCustom and statKey then
            local num = tonumber(self:GetText()) or 0
            local cur = (s.weights and s.weights[statKey]) or 0
            if math_abs(num - cur) > 0.0001 then
                Engine.UpdateCustomScaleWeight(s.scaleKey, statKey, num)
            end
        end
    end

    for _, eb in pairs(statInputs) do
        eb:SetScript("OnEnterPressed", onStatEnterPressed)
        eb:SetScript("OnEditFocusLost", onStatFocusLost)
    end

    syncEditor = function()
        local s = getCurrentScale()
        currentScaleRef.s = s
        if not s then return end
        scaleDropdown:Refresh()

        local editable = s.isCustom == true
        readOnlyNote:SetShown(not editable)
        btnDelete:SetEnabled(editable)
        nameBox:SetEnabled(editable)
        nameBox:SetText(s.label or "")
        roleDropdown:SetEnabled(editable)
        roleDropdown:Refresh()

        for statKey, eb in pairs(statInputs) do
            local val = s.weights and s.weights[statKey] or 0
            eb:SetText(val ~= 0 and string_format("%.4g", val) or "0")
            eb:SetEnabled(editable)
        end
    end

    btnNew:SetScript("OnClick", function()
        local key = Engine.CreateCustomScale(L["My Scale"], classFile, "MELEE", nil)
        if key then selectedWeightScaleKey = key; syncEditor() end
    end)
    btnClone:SetScript("OnClick", function()
        local s = getCurrentScale()
        if s then
            local key = Engine.CreateCustomScale(s.label .. " (" .. L["Custom"] .. ")", s.class, s.role, s.scaleKey)
            if key then selectedWeightScaleKey = key; syncEditor() end
        end
    end)
    btnDelete:SetScript("OnClick", function()
        local s = getCurrentScale()
        if s and s.isCustom then
            Engine.DeleteCustomScale(s.scaleKey)
            selectedWeightScaleKey = nil
            syncEditor()
        end
    end)

    return syncEditor
end

-- Page 3: Heuristics & Proc Math
local function buildHeuristicsPage(panel)
    createSectionHeader(panel, L["Proc & On-Use Evaluation"], 0)

    local sPPM = createNativeSlider(
        panel, L["Default Proc Rate (RPPM)"], 0.5, 4.0, 0.1, 360,
        function() return Engine.GetConfig().defaultPPM or 1.5 end,
        function(v)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.defaultPPM = v end
            Engine.InvalidateCache()
        end,
        function(v) return string_format(L["%.1f PPM"], v) end
    )
    sPPM:SetPoint("TOPLEFT", 6, -28)

    local sBurst = createNativeSlider(
        panel, L["On-Use Burst / CD Alignment Multiplier"], 1.0, 2.0, 0.05, 360,
        function() return Engine.GetConfig().burstMultiplier or 1.25 end,
        function(v)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.burstMultiplier = v end
            Engine.InvalidateCache()
        end,
        function(v) return string_format("x%.2f", v) end
    )
    sBurst:SetPoint("TOPLEFT", 6, -84)

    local sCond = createNativeSlider(
        panel, L["Zone / Creature Conditional Uptime Credit"], 0.0, 1.0, 0.05, 360,
        function() return Engine.GetConfig().conditionalUptime or 0.15 end,
        function(v)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.conditionalUptime = v end
            Engine.InvalidateCache()
        end,
        function(v) return string_format("%d%%", math_floor(v * 100 + 0.5)) end
    )
    sCond:SetPoint("TOPLEFT", 6, -140)

    createSectionHeader(panel, L["Special Mechanics"], -202)

    local swSet = createCheckRow(
        panel, L["Evaluate Set Bonus gains & breaks"],
        L["Credits completing new (N) Set thresholds and penalizes breaking active sets."],
        function() return Engine.GetConfig().enableSetBonuses ~= false end,
        function(v)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.enableSetBonuses = v end
            Engine.InvalidateCache()
        end,
        520
    )
    swSet:SetPoint("TOPLEFT", 6, -226)

    local swCurated = createCheckRow(
        panel, L["Use Curated item overrides"],
        L["Applies hand-tuned models for iconic trinkets and proc weapons before generic heuristics."],
        function() return Engine.GetConfig().enableCuratedOverrides ~= false end,
        function(v)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.enableCuratedOverrides = v end
            Engine.InvalidateCache()
        end,
        520
    )
    swCurated:SetPoint("TOPLEFT", 6, -254)

    local swCaps, sHitCap, sExpCap
    local resetY = -296
    if Compat.IS_FOREVER then
        swCaps = createCheckRow(
            panel, L["Cap Hit & Expertise at Forever caps"],
            L["Stops valuing extra Hit% or Expertise% once your equipped gear & talents reach cap."],
            function() return Engine.GetConfig().enforceStatCaps ~= false end,
            function(v)
                if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.enforceStatCaps = v end
                Engine.InvalidateCache()
            end,
            520
        )
        swCaps:SetPoint("TOPLEFT", 6, -282)

        sHitCap = createNativeSlider(
            panel, L["Hit Cap % (0 = Auto)"], 0.0, 16.0, 0.5, 270,
            function() return Engine.GetConfig().hitCapOverride or 0 end,
            function(v)
                if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.hitCapOverride = v end
                Engine.InvalidateCache()
            end,
            function(v) return (v <= 0) and L["Auto"] or string_format("%.1f%%", v) end
        )
        sHitCap:SetPoint("TOPLEFT", 6, -314)

        sExpCap = createNativeSlider(
            panel, L["Expertise Cap % (0 = Auto)"], 0.0, 10.0, 0.5, 270,
            function() return Engine.GetConfig().expertiseCapOverride or 0 end,
            function(v)
                if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.expertiseCapOverride = v end
                Engine.InvalidateCache()
            end,
            function(v) return (v <= 0) and L["Auto"] or string_format("%.1f%%", v) end
        )
        sExpCap:SetPoint("TOPLEFT", 308, -314)
        resetY = -372
    end

    local resetBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    resetBtn:SetSize(150, 24)
    resetBtn:SetPoint("TOPLEFT", 6, resetY)
    resetBtn:SetText(L["Reset All Defaults"])
    resetBtn:SetScript("OnClick", function()
        if _G.OneGearDB and _G.OneGearDB.settings then
            for k, v in pairs(Engine.DEFAULT_SETTINGS) do
                _G.OneGearDB.settings[k] = v
            end
        end
        if OG.CharacterButton and OG.CharacterButton.UpdatePosition then
            OG.CharacterButton.UpdatePosition()
        end
        if OG.MinimapButton and OG.MinimapButton.UpdateVisibility then
            OG.MinimapButton.UpdateVisibility()
        end
        Engine.InvalidateCache()
        if refreshCallbacks[3] then refreshCallbacks[3]() end
    end)

    return function()
        sPPM:Refresh(); sBurst:Refresh(); sCond:Refresh()
        swSet:Refresh(); swCurated:Refresh()
        if swCaps then swCaps:Refresh(); sHitCap:Refresh(); sExpCap:Refresh() end
    end
end

-- Page 4: Arrows & Native Interface
local CORNER_OPTIONS = {
    { id = "top_left",     label = "TL" },
    { id = "top_right",    label = "TR" },
    { id = "bottom_left",  label = "BL" },
    { id = "bottom_right", label = "BR" },
}

local CHAR_BUTTON_OPTIONS = {
    { id = "auto",   label = L["Auto"] },
    { id = "left",   label = L["Left"] },
    { id = "right",  label = L["Right"] },
    { id = "hidden", label = L["Off"] },
}

local function buildArrowsAndUIPage(panel)
    createSectionHeader(panel, L["Green Upgrade Arrows"], 0)

    local swDefs = {
        { L["Bags (Blizzard & DaylightUI)"], L["Show green upgrade arrows on items in your bags."], "showBagArrows" },
        { L["Quest reward choices"], L["Show green upgrade arrows on quest reward items."], "showQuestArrows" },
        { L["Merchant items"], L["Show green upgrade arrows on vendor gear."], "showMerchantArrows" },
        { L["Loot window slots"], L["Show green upgrade arrows on looted gear."], "showLootArrows" },
        { L["Need / Greed loot rolls"], L["Show green upgrade arrows on group loot roll frames."], "showRollArrows" },
        { L["Respect item required level"], L["Hide arrows on gear above your current character level."], "checkLevelForArrows" },
    }
    local switches = {}
    for i, d in ipairs(swDefs) do
        local key = d[3]
        local col = (i > 3) and 308 or 6
        local row = (i - 1) % 3
        local sw = createCheckRow(
            panel, d[1], d[2],
            function() return Engine.GetConfig()[key] ~= false end,
            function(v)
                if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings[key] = v end
                Engine.InvalidateCache()
            end,
            260
        )
        sw:SetPoint("TOPLEFT", col, -24 - row * 26)
        switches[i] = sw
    end

    local sMinPct = createNativeSlider(
        panel, L["Minimum Upgrade %"], 0.0, 10.0, 0.5, 270,
        function() return Engine.GetConfig().minUpgradePercent or 0.5 end,
        function(v)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.minUpgradePercent = v end
            Engine.InvalidateCache()
        end,
        function(v) return string_format("%.1f%%", v) end
    )
    sMinPct:SetPoint("TOPLEFT", 6, -118)

    local sScale = createNativeSlider(
        panel, L["Arrow Size"], 0.8, 1.6, 0.1, 270,
        function() return Engine.GetConfig().arrowScale or 1.1 end,
        function(v)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.arrowScale = v end
            Engine.InvalidateCache()
        end,
        function(v) return string_format("x%.1f", v) end
    )
    sScale:SetPoint("TOPLEFT", 308, -118)

    local cLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cLbl:SetPoint("TOPLEFT", 10, -182)
    cLbl:SetText(L["Icon Corner:"])

    local cornerDropdown = createNativeDropdown(
        panel, 130, CORNER_OPTIONS,
        function() return Engine.GetConfig().arrowCorner or "top_left" end,
        function(id)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.arrowCorner = id end
            Engine.InvalidateCache()
        end
    )
    cornerDropdown:SetPoint("LEFT", cLbl, "RIGHT", 12, 0)

    createSectionHeader(panel, L["Character Window Button:"], -224)

    local cbLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cbLbl:SetPoint("TOPLEFT", 10, -254)
    cbLbl:SetText(L["Character Window Button:"])

    local cbDropdown = createNativeDropdown(
        panel, 130, CHAR_BUTTON_OPTIONS,
        function() return Engine.GetConfig().charButtonPosition or "auto" end,
        function(id)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.charButtonPosition = id end
            if OG.CharacterButton and OG.CharacterButton.UpdatePosition then
                OG.CharacterButton.UpdatePosition()
            end
        end
    )
    cbDropdown:SetPoint("LEFT", cbLbl, "RIGHT", 12, 0)

    local swMinimap = createCheckRow(
        panel, L["Show minimap icon"], L["Show the OneGear button on the minimap."],
        function() return Engine.GetConfig().showMinimapButton ~= false end,
        function(v)
            if _G.OneGearDB and _G.OneGearDB.settings then _G.OneGearDB.settings.showMinimapButton = v end
            if OG.MinimapButton and OG.MinimapButton.UpdateVisibility then
                OG.MinimapButton.UpdateVisibility()
            end
        end,
        420
    )
    swMinimap:SetPoint("TOPLEFT", 6, -290)

    return function()
        for _, sw in ipairs(switches) do sw:Refresh() end
        sMinPct:Refresh(); sScale:Refresh(); cornerDropdown:Refresh()
        cbDropdown:Refresh(); swMinimap:Refresh()
    end
end

-- Page 5: Import / Export
local function buildImportExportPage(panel)
    createSectionHeader(panel, L["Pawn v1 & OneGear v1 Strings"], 0)

    local boxBg = CreateFrame("Frame", nil, panel, "InsetFrameTemplate")
    boxBg:SetPoint("TOPLEFT", 0, -24)
    boxBg:SetPoint("TOPRIGHT", 0, -24)
    boxBg:SetHeight(210)

    local scroll = CreateFrame("ScrollFrame", nil, boxBg, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)

    local editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetFontObject(ChatFontNormal)
    editBox:SetWidth(545)
    editBox:SetAutoFocus(false)
    editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    scroll:SetScrollChild(editBox)

    local previewTxt = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    previewTxt:SetPoint("TOPLEFT", 4, -242)
    previewTxt:SetPoint("TOPRIGHT", -4, -242)
    previewTxt:SetJustifyH("LEFT")
    previewTxt:SetText(L["Paste a Pawn v1 or OneGear v1 string above to preview."])

    local statusTxt = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    statusTxt:SetPoint("TOPLEFT", 4, -264)
    statusTxt:SetPoint("TOPRIGHT", -4, -264)
    statusTxt:SetJustifyH("LEFT")
    statusTxt:SetText("")

    editBox:SetScript("OnTextChanged", function(self)
        local text = self:GetText()
        if not text or text == "" then
            previewTxt:SetText(L["Paste a Pawn v1 or OneGear v1 string above to preview."])
            return
        end
        local ok, info = Engine.ParseImportString(text)
        if ok then
            previewTxt:SetText(string_format("|cff33ff66" .. L["Valid %s %s"] .. "|r: '%s' | %s | %s | %d | %d",
                info.format, info.version, info.label, info.class, info.role, info.statCount, info.overrideCount))
        else
            previewTxt:SetText("|cffffcc33" .. tostring(info) .. "|r")
        end
    end)

    local expLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    expLbl:SetPoint("TOPLEFT", 4, -300)
    expLbl:SetText(L["Export Scale:"])

    local function getExportScale()
        local avail = Engine.GetAvailableScales()
        if #avail == 0 then return nil end
        for _, s in ipairs(avail) do
            if s.scaleKey == selectedExportScaleKey then return s end
        end
        selectedExportScaleKey = avail[1].scaleKey
        return avail[1]
    end

    local expDropdown = createNativeDropdown(
        panel, 220,
        function()
            local avail = Engine.GetAvailableScales()
            local items = {}
            for _, s in ipairs(avail) do
                table_insert(items, { id = s.scaleKey, label = string_format("|cff%s%s|r", s.colorHex, s.label) })
            end
            return items
        end,
        function()
            local s = getExportScale()
            return s and s.scaleKey or nil
        end,
        function(val)
            selectedExportScaleKey = val
        end
    )
    expDropdown:SetPoint("LEFT", expLbl, "RIGHT", 10, 0)

    local btnImport = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnImport:SetSize(120, 24)
    btnImport:SetPoint("TOPLEFT", 4, -334)
    btnImport:SetText(L["Import Scale"])
    btnImport:SetScript("OnClick", function()
        local ok, msg, newKey = Engine.ImportString(editBox:GetText())
        if ok then
            statusTxt:SetText("|cff33ff66" .. msg .. "|r")
            if newKey then selectedWeightScaleKey = newKey end
            expDropdown:Refresh()
            printMsg(msg)
        else
            statusTxt:SetText("|cffff4444" .. L["Error: "] .. tostring(msg) .. "|r")
        end
    end)

    local btnExpOG = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnExpOG:SetSize(136, 24)
    btnExpOG:SetPoint("LEFT", btnImport, "RIGHT", 8, 0)
    btnExpOG:SetText(L["Export OneGear v1"])
    btnExpOG:SetScript("OnClick", function()
        local s = getExportScale()
        if s then
            local str = Engine.ExportString(s.scaleKey, "onegear")
            editBox:SetText(str or "")
            editBox:HighlightText()
            editBox:SetFocus()
            statusTxt:SetText(string_format(L["Exported '%s' (OneGear v1). Ctrl+C to copy."], s.label))
        end
    end)

    local btnExpPawn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnExpPawn:SetSize(124, 24)
    btnExpPawn:SetPoint("LEFT", btnExpOG, "RIGHT", 8, 0)
    btnExpPawn:SetText(L["Export Pawn v1"])
    btnExpPawn:SetScript("OnClick", function()
        local s = getExportScale()
        if s then
            local str = Engine.ExportString(s.scaleKey, "pawn")
            editBox:SetText(str or "")
            editBox:HighlightText()
            editBox:SetFocus()
            statusTxt:SetText(string_format(L["Exported '%s' (Pawn v1). Ctrl+C to copy."], s.label))
        end
    end)

    return function()
        expDropdown:Refresh()
    end
end

-- Page 6: Custom Item Overrides
local function buildOverridesPage(panel)
    createSectionHeader(panel, L["Add Item Override"], 0)

    local lblId = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblId:SetPoint("TOPLEFT", 6, -30)
    lblId:SetText(L["Item ID:"])
    local inId = createInputBox(panel, 86, 20, true)
    inId:SetPoint("LEFT", lblId, "RIGHT", 10, 0)

    local lblScore = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblScore:SetPoint("LEFT", inId, "RIGHT", 18, 0)
    lblScore:SetText(L["Bonus EP:"])
    local inScore = createInputBox(panel, 80, 20, false)
    inScore:SetPoint("LEFT", lblScore, "RIGHT", 10, 0)

    local lblNote = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblNote:SetPoint("TOPLEFT", 6, -60)
    lblNote:SetText(L["Note:"])
    local inNote = createInputBox(panel, 310, 20, false)
    inNote:SetPoint("LEFT", lblNote, "RIGHT", 22, 0)

    createSectionHeader(panel, L["Saved User Overrides"], -94)

    local listBox = CreateFrame("Frame", nil, panel, "InsetFrameTemplate")
    listBox:SetPoint("TOPLEFT", 0, -118)
    listBox:SetPoint("BOTTOMRIGHT", 0, 0)

    local rows = {}
    local refreshList
    local function onDeleteOverrideClick(self)
        local id = self._ogItemID
        if id and _G.OneGearDB and _G.OneGearDB.userOverrides then
            _G.OneGearDB.userOverrides[id] = nil
            Engine.InvalidateCache()
            refreshList()
        end
    end

    refreshList = function()
        for _, r in ipairs(rows) do r:Hide() end
        local ovs = (_G.OneGearDB and _G.OneGearDB.userOverrides) or {}
        local keys = {}
        for id in pairs(ovs) do table_insert(keys, id) end
        table_sort(keys)

        for i = 1, math_min(#keys, 10) do
            local id = keys[i]
            local ov = ovs[id]
            local row = rows[i]
            if not row then
                row = CreateFrame("Frame", nil, listBox)
                row:SetHeight(24)
                row.bg = row:CreateTexture(nil, "BACKGROUND")
                row.bg:SetAllPoints(row)
                row.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0.01)
                row.txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.txt:SetPoint("LEFT", 8, 0)
                row.txt:SetPoint("RIGHT", -34, 0)
                row.txt:SetJustifyH("LEFT")
                row.del = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
                row.del:SetSize(22, 20)
                row.del:SetPoint("RIGHT", -4, 0)
                row.del:SetText("X")
                row.del:SetScript("OnClick", onDeleteOverrideClick)
                rows[i] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 6, -8 - (i - 1) * 25)
            row:SetPoint("TOPRIGHT", -6, -8 - (i - 1) * 25)
            row.del._ogItemID = id
            local itemName = Compat.GetItemInfo(id) or ("Item #" .. id)
            row.txt:SetText(string_format("[%d] %s: |cff33ff66%+.1f|r (%s)", id, itemName, ov.score or 0, ov.note or "custom"))
            row:Show()
        end
    end

    local saveBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    saveBtn:SetSize(120, 22)
    saveBtn:SetPoint("LEFT", inNote, "RIGHT", 14, 0)
    saveBtn:SetText(L["Save Override"])
    saveBtn:SetScript("OnClick", function()
        local id = tonumber(inId:GetText())
        local sc = tonumber(inScore:GetText())
        if not id or not sc then
            printMsg(L["Enter valid Item ID and Bonus EP."])
            return
        end
        if _G.OneGearDB then
            _G.OneGearDB.userOverrides = _G.OneGearDB.userOverrides or {}
            _G.OneGearDB.userOverrides[id] = {
                score = sc,
                note = (inNote:GetText() ~= "" and inNote:GetText()) or L["User override"],
                replaceHeuristics = true,
            }
        end
        inId:SetText(""); inScore:SetText(""); inNote:SetText("")
        Engine.InvalidateCache()
        refreshList()
    end)

    return refreshList
end

-- Page 7: Two-Item Side-by-Side Compare
local STAT_DISPLAY_NAMES = {
    Strength = "Strength", Agility = "Agility", Stamina = "Stamina",
    Intellect = "Intellect", Spirit = "Spirit", Ap = "Attack Power",
    Rap = "Ranged AP", FeralAp = "Feral AP", MeleeDps = "Melee DPS",
    RangedDps = "Ranged DPS", CritRating = "Crit", HitRating = "Hit",
    HasteRating = "Haste", ExpertiseRating = "Expertise",
    ArmorPenetration = "Armor Pen", MasteryRating = "Mastery",
    Versatility = "Versatility", Leech = "Leech", Avoidance = "Avoidance",
    Speed = "Speed", Socket = "Socket", SpellDamage = "Spell Dmg",
    Healing = "Healing", SpellPenetration = "Spell Pen", Mp5 = "MP5",
    Hp5 = "HP5", Mana = "Mana", Health = "Health", Armor = "Armor",
    DefenseRating = "Defense", DodgeRating = "Dodge", ParryRating = "Parry",
    BlockRating = "Block", BlockValue = "Block Value", AllResist = "All Resist",
}

local function buildComparePage(panel)
    local linkA, linkB = nil, nil
    local selectedCompareScale = nil

    createSectionHeader(panel, L["Side-by-Side Item Comparison"], 0)

    local scaleLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleLbl:SetPoint("TOPLEFT", 6, -28)
    scaleLbl:SetText(L["Scale:"])

    local refreshCompare

    local ddScale = createNativeDropdown(
        panel,
        195,
        function()
            local out = {}
            local classFile = select(1, Compat.GetPlayerClass())
            for _, s in ipairs(Engine.GetAvailableScales(classFile)) do
                table_insert(out, { id = s.scaleKey, label = s.label })
            end
            return out
        end,
        function()
            if selectedCompareScale then return selectedCompareScale end
            local vis = Engine.GetVisibleScales()
            return vis[1] and vis[1].scaleKey or nil
        end,
        function(val)
            selectedCompareScale = val
            if refreshCompare then refreshCompare() end
        end
    )
    ddScale:SetPoint("LEFT", scaleLbl, "RIGHT", 8, 0)

    local btnSwap = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnSwap:SetSize(88, 22)
    btnSwap:SetPoint("LEFT", ddScale, "RIGHT", 10, 0)
    btnSwap:SetText(L["Swap A <-> B"])

    local btnEquipA = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btnEquipA:SetSize(128, 22)
    btnEquipA:SetPoint("LEFT", btnSwap, "RIGHT", 8, 0)
    btnEquipA:SetText(L["Load Equipped -> A"])

    local function createSlotCard(titleText, xOff, getLink, setLink)
        local card = CreateFrame("Frame", nil, panel)
        card:SetSize(292, 92)
        card:SetPoint("TOPLEFT", xOff, -56)

        local hdr = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        hdr:SetPoint("TOPLEFT", 0, 0)
        hdr:SetText(titleText)

        local iconBtn = CreateFrame("Button", nil, card)
        iconBtn:SetSize(36, 36)
        iconBtn:SetPoint("TOPLEFT", 0, -16)

        local bg = iconBtn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture("Interface\\Buttons\\UI-EmptySlot")

        local tex = iconBtn:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints()
        tex:Hide()

        local nameFS = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        nameFS:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", 8, -2)
        nameFS:SetPoint("RIGHT", card, "RIGHT", -4, 0)
        nameFS:SetJustifyH("LEFT")
        nameFS:SetWordWrap(false)
        nameFS:SetText("|cff888888" .. L["Drop item or enter ID/link"] .. "|r")

        local scoreFS = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        scoreFS:SetPoint("TOPLEFT", nameFS, "BOTTOMLEFT", 0, -3)
        scoreFS:SetPoint("RIGHT", card, "RIGHT", -4, 0)
        scoreFS:SetJustifyH("LEFT")
        scoreFS:SetText("")

        local eb = createInputBox(card, 200, 20, false)
        eb:SetPoint("TOPLEFT", iconBtn, "BOTTOMLEFT", 2, -8)

        local btnSet = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
        btnSet:SetSize(44, 20)
        btnSet:SetPoint("LEFT", eb, "RIGHT", 4, 0)
        btnSet:SetText(L["Set"])

        local btnClr = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
        btnClr:SetSize(36, 20)
        btnClr:SetPoint("LEFT", btnSet, "RIGHT", 2, 0)
        btnClr:SetText(L["Clr"])

        local function acceptCursor()
            if GetCursorInfo then
                local kind, itemID, itemLink = GetCursorInfo()
                if kind == "item" and (itemLink or itemID) then
                    if ClearCursor then ClearCursor() end
                    setLink(itemLink or ("item:" .. itemID))
                    return true
                end
            end
            return false
        end

        iconBtn:SetScript("OnReceiveDrag", acceptCursor)
        iconBtn:SetScript("OnClick", function()
            acceptCursor()
        end)
        iconBtn:SetScript("OnEnter", function(self)
            local cur = getLink()
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if cur and cur ~= "" then
                    local idNum = tonumber(cur)
                    GameTooltip:SetHyperlink(idNum and ("item:" .. idNum) or cur)
                else
                    GameTooltip:SetText(titleText, 1, 0.82, 0)
                    GameTooltip:AddLine(L["Drag an item here from your bags/character sheet, or paste an Item ID/link below."], 1, 1, 1, true)
                end
                GameTooltip:Show()
            end
        end)
        iconBtn:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)

        local function applyInput()
            local txt = (eb:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
            eb:ClearFocus()
            if txt == "" then
                setLink(nil)
            else
                setLink(txt)
            end
        end
        eb:SetScript("OnEnterPressed", applyInput)
        btnSet:SetScript("OnClick", applyInput)
        btnClr:SetScript("OnClick", function()
            eb:SetText("")
            setLink(nil)
        end)

        return {
            eb = eb,
            tex = tex,
            nameFS = nameFS,
            scoreFS = scoreFS,
        }
    end

    local cardA = createSlotCard(L["Item A"], 6, function() return linkA end, function(v)
        linkA = v
        if refreshCompare then refreshCompare() end
    end)
    local cardB = createSlotCard(L["Item B"], 316, function() return linkB end, function(v)
        linkB = v
        if refreshCompare then refreshCompare() end
    end)

    if _G.hooksecurefunc and _G.ChatEdit_InsertLink then
        _G.hooksecurefunc("ChatEdit_InsertLink", function(text)
            if not text then return end
            if cardA.eb:HasFocus() then
                cardA.eb:SetText(text)
                cardA.eb:ClearFocus()
                linkA = text
                if refreshCompare then refreshCompare() end
            elseif cardB.eb:HasFocus() then
                cardB.eb:SetText(text)
                cardB.eb:ClearFocus()
                linkB = text
                if refreshCompare then refreshCompare() end
            end
        end)
    end

    local verdictFS = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    verdictFS:SetPoint("TOPLEFT", 6, -154)
    verdictFS:SetPoint("TOPRIGHT", -6, -154)
    verdictFS:SetJustifyH("CENTER")
    verdictFS:SetText("|cffaaaaaa" .. L["Add two items above to compare stats and scores."] .. "|r")

    local hdrStat = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hdrStat:SetPoint("TOPLEFT", 10, -176)
    hdrStat:SetText(L["Stat"])
    local hdrA = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hdrA:SetPoint("TOPLEFT", 200, -176)
    hdrA:SetText(L["Item A"])
    local hdrB = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hdrB:SetPoint("TOPLEFT", 340, -176)
    hdrB:SetText(L["Item B"])
    local hdrDiff = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hdrDiff:SetPoint("TOPLEFT", 480, -176)
    hdrDiff:SetText(L["Diff (B vs A)"])

    local sf = CreateFrame("ScrollFrame", "OneGearCompareScrollFrame", panel, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 6, -194)
    sf:SetPoint("BOTTOMRIGHT", -28, 4)

    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(570, 10)
    sf:SetScrollChild(content)

    local rowPool = {}

    local function updateSlotVisual(card, link, res)
        if not link or link == "" then
            card.tex:Hide()
            card.nameFS:SetText("|cff888888Drop item or enter ID/link|r")
            card.scoreFS:SetText("")
            return
        end
        local itemID = Compat.GetItemIDFromLink(link)
        local icon = itemID and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
            or (GetItemIcon and itemID and GetItemIcon(itemID))
        if icon then
            card.tex:SetTexture(icon)
            card.tex:Show()
        else
            card.tex:Hide()
        end
        if res and res.parsed then
            local p = res.parsed
            local qc = (_G.ITEM_QUALITY_COLORS and p.quality and _G.ITEM_QUALITY_COLORS[p.quality])
            local hex = qc and qc.hex or "|cffffffff"
            card.nameFS:SetText(string_format("%s%s|r |cffaaaaaa(iLvl %d)|r", hex, p.name or link, p.itemLevel or 0))
            card.scoreFS:SetText(string_format("Score: |cffffffff%.1f|r  |cff888888(Base %.1f / Eff %+.1f)|r",
                res.totalScore, res.baseScore, res.effScore))
        else
            card.nameFS:SetText("|cffffaa33" .. L["Loading item..."] .. "|r")
            card.scoreFS:SetText("")
        end
    end

    refreshCompare = function()
        if ddScale and ddScale.Refresh then ddScale:Refresh() end
        for _, r in ipairs(rowPool) do r:Hide() end

        local scaleKey = selectedCompareScale
        if not scaleKey then
            local vis = Engine.GetVisibleScales()
            scaleKey = vis[1] and vis[1].scaleKey or nil
        end

        local cmp = Engine.EvaluatePair(linkA, linkB, scaleKey)
        updateSlotVisual(cardA, linkA, cmp and cmp.a)
        updateSlotVisual(cardB, linkB, cmp and cmp.b)

        if cmp and cmp.pending and C_Timer and C_Timer.After then
            C_Timer.After(0.5, function()
                if panel:IsShown() then refreshCompare() end
            end)
        end

        if not (cmp and cmp.a and cmp.b) then
            verdictFS:SetText("|cffaaaaaaAdd two items above to compare stats and scores.|r")
            content:SetHeight(10)
            return
        end

        if cmp.winner == "B" then
            verdictFS:SetText(string_format("|cff33ff66Item B is +%0.1f%% better|r (%+.1f score) for |cff%s%s|r",
                cmp.deltaPct, cmp.b.totalScore - cmp.a.totalScore, cmp.scale.colorHex, cmp.scale.label))
        elseif cmp.winner == "A" then
            verdictFS:SetText(string_format("|cff33ff66Item A is +%0.1f%% better|r (%+.1f score) for |cff%s%s|r",
                cmp.deltaPct, cmp.a.totalScore - cmp.b.totalScore, cmp.scale.colorHex, cmp.scale.label))
        else
            verdictFS:SetText(string_format("|cffffff66Evenly matched|r (%.1f vs %.1f) for |cff%s%s|r",
                cmp.a.totalScore, cmp.b.totalScore, cmp.scale.colorHex, cmp.scale.label))
        end

        local y = 0
        local rowIdx = 0
        local function addLineRow(c1, c2, c3, c4)
            rowIdx = rowIdx + 1
            local r = rowPool[rowIdx]
            if not r then
                r = CreateFrame("Frame", nil, content)
                r:SetSize(560, 18)
                r.c1 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.c1:SetPoint("LEFT", 4, 0); r.c1:SetWidth(185); r.c1:SetJustifyH("LEFT")
                r.c2 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.c2:SetPoint("LEFT", 194, 0); r.c2:SetWidth(130); r.c2:SetJustifyH("LEFT")
                r.c3 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.c3:SetPoint("LEFT", 334, 0); r.c3:SetWidth(130); r.c3:SetJustifyH("LEFT")
                r.c4 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.c4:SetPoint("LEFT", 474, 0); r.c4:SetWidth(90); r.c4:SetJustifyH("LEFT")
                rowPool[rowIdx] = r
            end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -y)
            r.c1:SetText(c1 or "")
            r.c2:SetText(c2 or "")
            r.c3:SetText(c3 or "")
            r.c4:SetText(c4 or "")
            r:Show()
            y = y + 18
        end

        for _, st in ipairs(cmp.stats) do
            local label = STAT_DISPLAY_NAMES[st.key] or st.key
            local diff = st.valB - st.valA
            local diffStr
            if diff > 0.001 then
                diffStr = string_format("|cff33ff66+%.1f|r", diff):gsub("%.0|", "|")
            elseif diff < -0.001 then
                diffStr = string_format("|cffff5555%.1f|r", diff):gsub("%.0|", "|")
            else
                diffStr = "|cff8888880|r"
            end
            local sA = string_format("%.1f", st.valA):gsub("%.0$", "")
            local sB = string_format("%.1f", st.valB):gsub("%.0$", "")
            addLineRow(label, sA, sB, diffStr)
        end

        if (#cmp.a.breakdown > 0) or (#cmp.b.breakdown > 0) then
            y = y + 6
            for _, line in ipairs(cmp.a.breakdown) do
                addLineRow("|cff66ccff[Effect A]|r", line, "", "")
            end
            for _, line in ipairs(cmp.b.breakdown) do
                addLineRow("|cff66ccff[Effect B]|r", "", line, "")
            end
        end

        content:SetHeight(math.max(20, y + 6))
    end

    btnSwap:SetScript("OnClick", function()
        linkA, linkB = linkB, linkA
        cardA.eb:SetText(linkA or "")
        cardB.eb:SetText(linkB or "")
        refreshCompare()
    end)

    btnEquipA:SetScript("OnClick", function()
        local ref = linkB or linkA
        if not ref then
            printMsg("Put an item in Item B first to load your equipped item for that slot.")
            return
        end
        local classFile = select(1, Compat.GetPlayerClass())
        local idNum = tonumber(ref)
        local norm = idNum and ("item:" .. idNum) or ref
        local _, _, _, equipLoc, _, _, subClassID = Compat.GetItemInfoInstant(norm)
        local slots = equipLoc and Compat.GetCompareSlots(equipLoc, classFile, nil, subClassID)
        if slots and slots[1] and GetInventoryItemLink then
            local eqLink = GetInventoryItemLink("player", slots[1])
            if eqLink then
                linkA = eqLink
                cardA.eb:SetText(eqLink)
                refreshCompare()
            else
                printMsg("Your equipped slot is currently empty.")
            end
        else
            printMsg("Could not determine an equipped slot for that item.")
        end
    end)

    return refreshCompare
end

local function updateCharBadge()
    if not charBadgeFS then return end
    local classFile, classLocal = Compat.GetPlayerClass()
    local hex = Compat.GetClassColorHex(classFile)
    local band = Engine.GetBand()
    local bandText = (band == "max")
        and Engine.GetBandLabel("max")
        or string_format(L["Lvl %d (%s)"], Compat.GetPlayerLevel(), Engine.GetBandShortLabel(band))
    charBadgeFS:SetText(string_format("|cff%s%s|r |cffaaaaaa— %s|r", hex, classLocal, bandText))
end

local function ensureWindow()
    if mainFrame then return end

    mainFrame = CreateFrame("Frame", "OneGearOptionsFrame", UIParent, "ButtonFrameTemplate") ---@type any
    mainFrame:SetSize(660, 520)
    mainFrame:SetPoint("CENTER")
    mainFrame:SetFrameStrata("HIGH")
    mainFrame:SetMovable(true)
    mainFrame:EnableMouse(true)
    mainFrame:SetClampedToScreen(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)
    mainFrame:SetScript("OnMouseDown", function(self) self:SetToplevel(true) end)

    if mainFrame.TitleContainer then
        mainFrame.TitleContainer:EnableMouse(true)
        mainFrame.TitleContainer:RegisterForDrag("LeftButton")
        mainFrame.TitleContainer:SetScript("OnDragStart", function() mainFrame:StartMoving() end)
        mainFrame.TitleContainer:SetScript("OnDragStop", function() mainFrame:StopMovingOrSizing() end)
    end

    local titleText = "OneGear v" .. OG.VERSION
    if mainFrame.SetTitle then
        mainFrame:SetTitle(titleText)
    elseif mainFrame.TitleText then
        mainFrame.TitleText:SetText(titleText)
    end

    local logoPath = OG.LOGO_TEXTURE or "Interface\\AddOns\\OneGear\\Textures\\Logo"
    if mainFrame.SetPortraitToAsset then
        mainFrame:SetPortraitToAsset(logoPath)
    elseif mainFrame.SetPortraitToTexture then
        mainFrame:SetPortraitToTexture(logoPath)
    elseif _G.SetPortraitToTexture and mainFrame.portrait then
        _G.SetPortraitToTexture(mainFrame.portrait, logoPath)
    end

    if UISpecialFrames then
        table_insert(UISpecialFrames, "OneGearOptionsFrame")
    end

    charBadgeFS = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    charBadgeFS:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 68, -36)
    charBadgeFS:SetJustifyH("LEFT")

    -- Bottom footer bar inside ButtonFrameTemplate
    local ftrTip = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ftrTip:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 12, 8)
    ftrTip:SetText(L["Hold Shift over items for full math"])

    local btnClose = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
    btnClose:SetSize(72, 22)
    btnClose:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -8, 4)
    btnClose:SetText(L["Close"])
    btnClose:SetScript("OnClick", function() mainFrame:Hide() end)

    local btnDiag = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
    btnDiag:SetSize(82, 22)
    btnDiag:SetPoint("RIGHT", btnClose, "LEFT", -6, 0)
    btnDiag:SetText(L["Run Diag"])
    btnDiag:SetScript("OnClick", function() UI.RunDiag() end)

    local btnBlizz = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
    btnBlizz:SetSize(124, 22)
    btnBlizz:SetPoint("RIGHT", btnDiag, "LEFT", -6, 0)
    btnBlizz:SetText(L["Blizzard Settings"])
    btnBlizz:SetScript("OnClick", function()
        if OG.BlizzardSettings and OG.BlizzardSettings.Open then OG.BlizzardSettings.Open() end
    end)

    -- Interior content area inside ButtonFrameTemplate.Inset
    local insetParent = mainFrame.Inset or mainFrame
    local body = CreateFrame("Frame", nil, mainFrame)
    body:SetPoint("TOPLEFT", insetParent, "TOPLEFT", 12, -10)
    body:SetPoint("BOTTOMRIGHT", insetParent, "BOTTOMRIGHT", -12, 8)

    local builders = {
        buildScalesPage,
        buildWeightsPage,
        buildHeuristicsPage,
        buildArrowsAndUIPage,
        buildImportExportPage,
        buildOverridesPage,
        buildComparePage,
    }

    for i = 1, #PAGES do
        local p = CreateFrame("Frame", nil, body)
        p:SetAllPoints(body)
        p:Hide()
        tabPanels[i] = p
        refreshCallbacks[i] = builders[i](p)

        local okTab, tab = pcall(CreateFrame, "Button", "OneGearOptionsFrameTab" .. i, mainFrame, "PanelTabButtonTemplate", i)
        if not okTab or not tab then
            tab = CreateFrame("Button", "OneGearOptionsFrameTab" .. i, mainFrame, "CharacterFrameTabButtonTemplate", i)
        end
        tab:SetID(i)
        tab:SetText(PAGES[i].label)
        if _G.PanelTemplates_TabResize then
            _G.PanelTemplates_TabResize(tab, 0)
        end
        if i == 1 then
            tab:SetPoint("TOPLEFT", mainFrame, "BOTTOMLEFT", 12, 2)
        else
            tab:SetPoint("LEFT", tabButtons[i - 1], "RIGHT", 3, 0)
        end
        tab:SetScript("OnClick", function(self)
            selectTab(self:GetID())
        end)
        tabButtons[i] = tab
    end

    mainFrame.numTabs = #PAGES
    if _G.PanelTemplates_SetNumTabs then
        _G.PanelTemplates_SetNumTabs(mainFrame, #PAGES)
    end
end

---@param tabIndex? number
function UI.OpenTab(tabIndex)
    ensureWindow()
    updateCharBadge()
    selectTab(tabIndex or 1)
    if mainFrame then
        mainFrame:Show()
    end
end

function UI.ToggleOptions()
    if mainFrame and mainFrame:IsShown() then
        mainFrame:Hide()
        return
    end
    UI.OpenTab(activeTab)
end

function UI.RefreshShown()
    if mainFrame and mainFrame:IsShown() then
        updateCharBadge()
        if refreshCallbacks[activeTab] then
            refreshCallbacks[activeTab]()
        end
    end
end

-- Diagnostic scan across equipped and bag items
local NON_COMBAT_EQUIP_LOCS = {
    INVTYPE_TABARD = true,
    INVTYPE_BODY = true,
    INVTYPE_BAG = true,
    INVTYPE_AMMO = true,
    INVTYPE_NON_EQUIP = true,
    INVTYPE_NON_EQUIP_IGNORE = true,
}

function UI.RunDiag()
    local classFile = select(1, Compat.GetPlayerClass())
    local itemsScanned = 0
    local unparsedCount = 0
    local samples = {}
    local report = {}

    local function inspect(link, tipData)
        if not link or not tipData then return end
        local _, _, _, equipLoc = Compat.GetItemInfoInstant(link)
        if not equipLoc or equipLoc == "" or NON_COMBAT_EQUIP_LOCS[equipLoc] then
            return
        end
        local p = Parser.ParseItem(link, tipData, classFile, nil)
        if p then
            itemsScanned = itemsScanned + 1
            if p.unparsedEffects and #p.unparsedEffects > 0 then
                table_insert(report, { itemID = p.itemID, link = link, unparsed = p.unparsedEffects })
                for _, line in ipairs(p.unparsedEffects) do
                    unparsedCount = unparsedCount + 1
                    if #samples < 12 then
                        table_insert(samples, string_format("%s -> %s", link, line))
                    end
                end
            end
        end
    end

    for slot = 1, 18 do
        if slot ~= 4 then
            local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
            if link then
                inspect(link, Compat.GetInventoryTooltipData("player", slot))
            end
        end
    end

    local maxBag = NUM_BAG_SLOTS or 4
    for bag = 0, maxBag do
        local n = Compat.GetContainerNumSlots(bag)
        for slot = 1, n do
            local link = Compat.GetContainerItemLink(bag, slot)
            if link then
                local _, _, _, _, _, classID = Compat.GetItemInfoInstant(link)
                if classID == 2 or classID == 4 then
                    inspect(link, Compat.GetBagTooltipData(bag, slot))
                end
            end
        end
    end

    if _G.OneGearDB then
        _G.OneGearDB.diag = {
            version = OG.VERSION,
            itemsScanned = itemsScanned,
            unparsedCount = unparsedCount,
            items = report,
        }
    end

    printMsg(string_format(L["Diag scanned %d gear items: %d unrecognized effect lines."], itemsScanned, unparsedCount))
    for _, s in ipairs(samples) do
        print("  " .. s)
    end
end

local function runArrowsDiag()
    local cfg = Engine.GetConfig()
    local st = OG.UpgradeArrows and OG.UpgradeArrows.GetStatus and OG.UpgradeArrows.GetStatus() or {}
    printMsg(string_format("Arrows: init=%s, bagPlugin=%s (DaylightUI=%s), betterBags=%s (%s), euiBags=%s, duiQuest=%s, duiRolls=%s, showBags=%s, rollHook=%s, showRolls=%s, minPct=%.1f%%, checkLvl=%s",
        tostring(st.initialized), tostring(st.baganatorRegistered), tostring(st.isDaylightBags),
        tostring(st.betterBagsRegistered), tostring(st.betterBagsProvider or "n/a"), tostring(st.ellesmereBagsRegistered), tostring(st.daylightNpcHooked), tostring(st.daylightRollsHooked), tostring(cfg.showBagArrows), tostring(st.rollFramesHooked),
        tostring(cfg.showRollArrows ~= false), cfg.minUpgradePercent or 0.5, tostring(cfg.checkLevelForArrows)))

    local level = Compat.GetPlayerLevel()
    local gearCount = 0
    local maxBag = NUM_BAG_SLOTS or 4
    for bag = 0, maxBag do
        local n = Compat.GetContainerNumSlots(bag)
        for slot = 1, n do
            local link = Compat.GetContainerItemLink(bag, slot)
            if link then
                local _, _, _, _, _, classID = Compat.GetItemInfoInstant(link)
                if classID == 2 or classID == 4 then
                    gearCount = gearCount + 1
                    local tipData = Compat.GetBagTooltipData(bag, slot)
                    local isUp = Engine.IsItemLinkUpgrade(link, cfg.checkLevelForArrows ~= false, tipData)
                    local eval = Engine.EvaluateItem(link, tipData, false, nil)
                    local verdict = "Not upgrade"
                    if isUp == true then
                        verdict = "|cff33ff66UPGRADE|r"
                    elseif isUp == nil then
                        verdict = "|cffffaa33Uncached|r"
                    elseif eval and eval.results and eval.results[1] then
                        local r = eval.results[1]
                        if not r.usable then
                            verdict = "|cffff8800Unusable (" .. (r.usabilityNote or "") .. ")|r"
                        else
                            local _, _, _, _, reqLvl = Compat.GetItemInfo(link)
                            if cfg.checkLevelForArrows ~= false and reqLvl and reqLvl > level then
                                verdict = string_format("|cffffaa33ReqLvl %d|r", reqLvl)
                            else
                                verdict = string_format("%+.1f%% (score %.1f vs %.1f)", r.deltaPct or 0, r.totalScore or 0, r.compareScore or 0)
                            end
                        end
                    end
                    print(string_format("  [Bag %d:%d] %s -> %s", bag, slot, link, verdict))
                end
            end
        end
    end
    if gearCount == 0 then
        print(string_format("  (No weapons or armor found in bags 0-%d.)", maxBag))
    end
end

local scanActive = false

local function runItemScan(startID, endID)
    if scanActive then
        printMsg("Scan already running. Type '/og scan stop' to cancel.")
        return
    end
    if not (C_Timer and C_Timer.After) then
        printMsg("C_Timer unavailable; cannot run async scan.")
        return
    end

    local ranges
    if startID and endID then
        ranges = { { startID, endID } }
    elseif Compat.IS_FOREVER then
        ranges = { { 1, 26000 }, { 280000, 300000 } }
    else
        ranges = { { 1, 250000 } }
    end

    local classFile = select(1, Compat.GetPlayerClass())
    local reqLoad = C_Item and C_Item.RequestLoadItemDataByID
    scanActive = true
    local rIdx = 1
    local cur = ranges[1][1]
    local scannedGear = 0
    local retryIDs = {}
    local BATCH_SIZE = 250

    local function countUnparsed()
        local seen = _G.OneGearDB and _G.OneGearDB.unparsedSeen
        local n = 0
        for _ in pairs(seen or {}) do n = n + 1 end
        return n
    end

    local function finishScan()
        scanActive = false
        printMsg(string_format("Scan complete: %d gear items parsed, %d unique unparsed lines collected. Run '/og unparsed' or '/reload' to save.", scannedGear, countUnparsed()))
    end

    local function processRetryPass()
        if not scanActive or #retryIDs == 0 then
            finishScan()
            return
        end
        local idx = 1
        local function stepRetry()
            if not scanActive then return end
            local limit = math_min(idx + 99, #retryIDs)
            for j = idx, limit do
                local id = retryIDs[j]
                local link = "item:" .. id
                local tipData = Compat.GetHyperlinkTooltipData(link)
                if tipData and tipData.lines and #tipData.lines > 0 then
                    Parser.ParseItem(link, tipData, classFile, nil)
                    scannedGear = scannedGear + 1
                end
            end
            idx = limit + 1
            if idx <= #retryIDs then
                C_Timer.After(0.02, stepRetry)
            else
                finishScan()
            end
        end
        C_Timer.After(0.5, stepRetry)
    end

    local function stepBatch()
        if not scanActive then
            printMsg("Scan stopped.")
            return
        end
        local rangeEnd = ranges[rIdx][2]
        local batchEnd = math_min(cur + BATCH_SIZE - 1, rangeEnd)
        for id = cur, batchEnd do
            local _, _, _, equipLoc, _, classID = Compat.GetItemInfoInstant(id)
            if (classID == 2 or classID == 4) and equipLoc and equipLoc ~= "" and not NON_COMBAT_EQUIP_LOCS[equipLoc] then
                if not (Compat.IS_RETAIL and equipLoc == "INVTYPE_RELIC") then
                    local link = "item:" .. id
                    local tipData = Compat.GetHyperlinkTooltipData(link)
                    if tipData and tipData.lines and #tipData.lines > 0 then
                        Parser.ParseItem(link, tipData, classFile, nil)
                        scannedGear = scannedGear + 1
                    elseif reqLoad then
                        pcall(reqLoad, id)
                        table_insert(retryIDs, id)
                    end
                end
            end
        end

        cur = batchEnd + 1
        if cur > rangeEnd then
            rIdx = rIdx + 1
            if rIdx <= #ranges then
                cur = ranges[rIdx][1]
                C_Timer.After(0.02, stepBatch)
            else
                processRetryPass()
            end
        else
            C_Timer.After(0.02, stepBatch)
        end
    end

    printMsg("Starting background gear scan (type '/og scan stop' to cancel)...")
    C_Timer.After(0.02, stepBatch)
end

function UI.RegisterSlashCommands()
    SLASH_ONEGEAR1 = "/og"
    SLASH_ONEGEAR2 = "/onegear"
    SlashCmdList.ONEGEAR = function(msg)
        msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
        local cmd, rest = msg:match("^(%S+)%s*(.*)$")
        cmd = cmd and cmd:lower() or ""

        if cmd == "" then
            UI.ToggleOptions()
        elseif cmd == "weights" then
            UI.OpenTab(2)
        elseif cmd == "heuristics" then
            UI.OpenTab(3)
        elseif cmd == "arrows" and rest == "" then
            runArrowsDiag()
        elseif cmd == "ui" then
            UI.OpenTab(4)
        elseif cmd == "import" then
            UI.OpenTab(5)
        elseif cmd == "overrides" then
            UI.OpenTab(6)
        elseif cmd == "compare" then
            UI.OpenTab(7)
        elseif cmd == "settings" then
            if OG.BlizzardSettings and OG.BlizzardSettings.Open then
                OG.BlizzardSettings.Open()
            else
                UI.ToggleOptions()
            end
        elseif cmd == "detail" or cmd == "details" then
            local db = _G.OneGearDB
            if db and db.settings then
                db.settings.detailedBreakdown = not db.settings.detailedBreakdown
                Engine.InvalidateCache(true)
                printMsg(L["Detailed tooltip breakdown: "] .. (db.settings.detailedBreakdown and L["ON"] or L["OFF"]))
            end
        elseif cmd == "diag" then
            UI.RunDiag()
        elseif cmd == "unparsed" then
            local db = _G.OneGearDB
            local seen = db and db.unparsedSeen
            if rest == "clear" then
                if db then db.unparsedSeen = nil end
                printMsg("Cleared collected unparsed lines.")
            else
                local n = 0
                for line, info in pairs(seen or {}) do
                    n = n + 1
                    if n <= 15 then
                        print(string_format("  [%s] %s", tostring(info.itemID or "?"), line))
                    end
                end
                printMsg(string_format("%d unique unparsed lines collected (saved in SavedVariables). '/og unparsed clear' resets.", n))
            end
        elseif cmd == "scan" then
            if rest == "stop" then
                scanActive = false
            else
                local s1, s2 = rest:match("^(%d+)%s+(%d+)$")
                runItemScan(tonumber(s1), tonumber(s2))
            end
        elseif cmd == "scale" then
            local classFile = select(1, Compat.GetPlayerClass())
            local key = rest and rest:lower() or ""
            local target = Engine.FindScale(classFile .. ":" .. key, classFile) or Engine.FindScale(rest, classFile)
            if target and _G.OneGearCharDB then
                _G.OneGearCharDB.visibleScales = _G.OneGearCharDB.visibleScales or {}
                local vis = _G.OneGearCharDB.visibleScales
                vis[target.scaleKey] = not vis[target.scaleKey]
                if Engine.SaveCurrentSpecScales then
                    Engine.SaveCurrentSpecScales()
                end
                Engine.InvalidateCache()
                printMsg(string_format(L["Scale '%s': %s"], target.label, vis[target.scaleKey] and L["ENABLED"] or L["DISABLED"]))
            else
                local names = {}
                for _, s in ipairs(Engine.GetAvailableScales(classFile)) do
                    table_insert(names, s.key)
                end
                printMsg(L["Available scales: "] .. table_concat(names, ", "))
            end
        elseif cmd == "override" then
            local db = _G.OneGearDB
            local sub, arg2 = rest:match("^(%S+)%s*(.*)$")
            if sub == "clear" then
                local id = tonumber(arg2)
                if id and db and db.userOverrides then
                    db.userOverrides[id] = nil
                    Engine.InvalidateCache()
                    printMsg(string_format(L["Cleared override for item %d"], id))
                end
            else
                local idStr, scoreStr, note = rest:match("^(%d+)%s+(%-?%d+%.?%d*)%s*(.*)$")
                local id, sc = tonumber(idStr), tonumber(scoreStr)
                if id and sc and db then
                    db.userOverrides = db.userOverrides or {}
                    db.userOverrides[id] = {
                        score = sc,
                        note = (note ~= "" and note) or L["User override"],
                        replaceHeuristics = true,
                    }
                    Engine.InvalidateCache()
                    printMsg(string_format(L["Set override [%d] = %+.1f (%s)"], id, sc, db.userOverrides[id].note))
                else
                    printMsg("Usage: /og override <itemID> <score> [note]  OR  /og override clear <itemID>")
                end
            end
        elseif cmd == "test" then
            local classFile = select(1, Compat.GetPlayerClass())
            local vis = Engine.GetVisibleScales()
            local labels = {}
            for _, s in ipairs(vis) do table_insert(labels, s.label) end
            local curatedCount = 0
            for _ in pairs((OG.Data and OG.Data.Overrides) or {}) do curatedCount = curatedCount + 1 end
            local customCount = 0
            for _ in pairs((_G.OneGearDB and _G.OneGearDB.userOverrides) or {}) do customCount = customCount + 1 end
            printMsg(string_format("v%s | Flavor=%s | Class=%s | Band=%s | Active=[%s] | Overrides=%d curated, %d custom",
                OG.VERSION, Compat.FLAVOR, classFile, Engine.GetBand(), table_concat(labels, ", "), curatedCount, customCount))
        else
            printMsg("Commands:")
            print("  /og - Open OneGear window")
            print("  /og weights - Open custom stat weight builder")
            print("  /og import - Open Pawn / OneGear import tab")
            print("  /og compare - Open 2-item side-by-side comparison tab")
            print("  /og settings - Open Blizzard AddOn Settings panel")
            print("  /og scale <key> - Toggle a scale for your class")
            print("  /og detail - Toggle detailed effect math")
            print("  /og diag - Scan gear for unparsed effect lines")
            print("  /og arrows - Debug upgrade arrow status & bag items")
            print("  /og override <itemID> <score> [note] - Set custom override")
            print("  /og test - Print active status summary")
        end
    end
end
