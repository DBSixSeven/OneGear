---@type string, OneGearAddon
local _, OG = ...
local Compat = OG.Compat
local Engine = OG.Engine
local Parser = OG.Parser
local Theme = OG.Theme
local L = OG.L

local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local tostring = tostring
local select = select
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
local navButtons = {}
local refreshCallbacks = {}
local headerTitleFS, headerDescFS, charBadgeFS
local selectedWeightScaleKey = nil
local selectedExportScaleKey = nil

local function printMsg(msg)
    print("|cff66ccffOneGear:|r " .. tostring(msg))
end

local PAGES = {
    { key = "scales",     label = L["Scales"],          title = L["Evaluation Scales"],       desc = L["Select active specs and customize what appears on item tooltips."] },
    { key = "weights",    label = L["Weights"],         title = L["Stat Weight Builder"],     desc = L["Clone built-in specs or build your own custom stat weights."] },
    { key = "heuristics", label = L["Heuristics"],      title = L["Heuristics & Proc Math"],  desc = L["Tune RPPM proc rates, on-use burst alignment, and set bonuses."] },
    { key = "arrows",     label = L["Arrows & UI"],     title = L["Arrows, Button & Theme"],  desc = L["Configure green upgrade arrows, Character button, and color scheme."] },
    { key = "import",     label = L["Import / Export"], title = L["Import & Export Strings"], desc = L["Paste Pawn v1 or OneGear v1 strings with live validation preview."] },
    { key = "overrides",  label = L["Overrides"],       title = L["Custom Item Overrides"],   desc = L["Pin manual Equivalence Point bonuses for specific item IDs."] },
}

local function selectTab(index)
    index = (index and PAGES[index]) and index or 1
    activeTab = index
    local meta = PAGES[index]
    if headerTitleFS then headerTitleFS:SetText(meta.title) end
    if headerDescFS then headerDescFS:SetText(meta.desc) end

    for i, panel in ipairs(tabPanels) do
        if i == index then
            panel:Show()
            if refreshCallbacks[i] then refreshCallbacks[i]() end
        else
            panel:Hide()
        end
    end

    for i, btn in ipairs(navButtons) do
        btn._ogActive = (i == index)
        if btn._ogPaint then btn._ogPaint() end
    end
end

-- Page 1: Scales & Tooltip Display
local function buildScalesPage(panel)
    local scalesCard = Theme.CreateCard(panel, L["Class & Custom Scales"])
    scalesCard:SetPoint("TOPLEFT", 0, 0)
    scalesCard:SetPoint("TOPRIGHT", 0, 0)
    scalesCard:SetHeight(178)

    local scaleRows = {}
    local function paintScaleRow(row)
        local key = row._ogScaleKey
        local on = key and _G.OneGearCharDB and _G.OneGearCharDB.visibleScales and _G.OneGearCharDB.visibleScales[key] == true
        if on then
            row._ogFill:SetVertexColor(Theme.Color("selected"))
            Theme.SetBorderColor(row, "accentLine")
            row.dot:SetVertexColor(Theme.Color("success"))
        else
            row._ogFill:SetVertexColor(Theme.Color("inputBg"))
            Theme.SetBorderColor(row, "separator")
            row.dot:SetVertexColor(Theme.Color("textMuted"))
        end
    end

    local function onScaleRowClick(self)
        local key = self._ogScaleKey
        if not key or not _G.OneGearCharDB then return end
        _G.OneGearCharDB.visibleScales = _G.OneGearCharDB.visibleScales or {}
        _G.OneGearCharDB.visibleScales[key] = not (_G.OneGearCharDB.visibleScales[key] == true)
        paintScaleRow(self)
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
                    row = CreateFrame("Button", nil, scalesCard)
                    row:SetSize(236, 22)
                    Theme.Fill(row, "panelAlt")
                    Theme.Border(row, "border", 1)

                    row.dot = row:CreateTexture(nil, "OVERLAY")
                    row.dot:SetSize(8, 8)
                    row.dot:SetPoint("LEFT", 7, 0)
                    row.dot:SetTexture(Theme.WHITE)

                    row.lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.lbl:SetPoint("LEFT", 20, 0)
                    row.lbl:SetPoint("RIGHT", -6, 0)
                    row.lbl:SetJustifyH("LEFT")
                    row.lbl:SetWordWrap(false)

                    row:SetScript("OnClick", onScaleRowClick)
                    scaleRows[idx] = row
                end
                local col = (idx > 5) and 254 or 10
                local rIdx = (idx - 1) % 5
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", col, -34 - rIdx * 24)

                row._ogScaleKey = s.scaleKey
                local tag = s.isCustom and (" |cff66ff99" .. L["[Custom]"] .. "|r") or string_format(" |cff8892a8(%s)|r", s.role)
                row.lbl:SetText(string_format("|cff%s%s|r%s", s.colorHex, s.label, tag))
                paintScaleRow(row)
                row:Show()
            end
        end
    end

    local btnNew = Theme.CreateButton(scalesCard, L["New Blank Scale"], 120, 22, "default", function()
        local classFile = select(1, Compat.GetPlayerClass())
        local newKey = Engine.CreateCustomScale(L["My Scale"], classFile, "MELEE", nil)
        if newKey then
            selectedWeightScaleKey = newKey
            selectTab(2)
        end
    end)
    btnNew:SetPoint("BOTTOMLEFT", 10, 8)

    local btnClone = Theme.CreateButton(scalesCard, L["Clone Active to Weights"], 155, 22, "accent", function()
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
    btnClone:SetPoint("LEFT", btnNew, "RIGHT", 8, 0)

    local tipCard = Theme.CreateCard(panel, L["Tooltip Display"])
    tipCard:SetPoint("TOPLEFT", scalesCard, "BOTTOMLEFT", 0, -8)
    tipCard:SetPoint("BOTTOMRIGHT", 0, 0)

    local rows = {}
    local defs = {
        { L["Show score & Base/Effect summary"], L["Display raw numeric EP scores and the Base / Effect / Set breakdown line."], "showScoreSummary", false },
        { L["Always show detailed math (else hold Shift)"], L["Expand per-effect heuristic math without needing to hold Shift."], "detailedBreakdown", false },
        { L["Show downgrades on tooltips"], L["Also render OneGear lines on downgrades and currently equipped items."], "showDowngrades", false },
        { L["Show equipped baseline score (vs X.X)"], L["Append the currently equipped item score next to upgrade percentages."], "showEquippedBaseline", false },
        { L["Show green arrow on tooltip upgrades"], L["Prepend the green upgrade arrow next to +X.X% upgrade text."], "showTooltipArrow", true },
        { L["Compact header (hide OneGear title)"], L["Omit the 'OneGear vX.Y.Z' title line above tooltip results."], "compactHeader", true },
        { L["Hide unusable items (when Shift held)"], L["Suppress OneGear lines on armor or weapons your class cannot equip."], "hideUnusableItems", false },
    }
    for i, d in ipairs(defs) do
        local key, defVal = d[3], d[4]
        local r = Theme.CreateSwitchRow(
            tipCard, d[1], d[2],
            function()
                local v = Engine.GetConfig()[key]
                if v == nil then return defVal end
                return v == true
            end,
            function(val)
                _G.OneGearDB.settings[key] = val
                Engine.InvalidateCache(true)
            end
        )
        r:SetPoint("TOPLEFT", 6, -30 - (i - 1) * 24)
        r:SetPoint("TOPRIGHT", -6, -30 - (i - 1) * 24)
        r:SetHeight(24)
        rows[i] = r
    end

    return function()
        rebuildScaleRows()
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
    { id = "MELEE",  label = "MEL" },
    { id = "RANGED", label = "RNG" },
    { id = "CASTER", label = "CST" },
    { id = "HEALER", label = "HLR" },
    { id = "TANK",   label = "TNK" },
}

local function buildWeightsPage(panel)
    local classFile = select(1, Compat.GetPlayerClass())

    local topCard = Theme.CreateCard(panel, nil)
    topCard:SetPoint("TOPLEFT", 0, 0)
    topCard:SetPoint("TOPRIGHT", 0, 0)
    topCard:SetHeight(84)

    local btnPrev = Theme.CreateButton(topCard, "<", 24, 22, "default")
    btnPrev:SetPoint("TOPLEFT", 10, -8)
    local btnNext = Theme.CreateButton(topCard, ">", 24, 22, "default")
    btnNext:SetPoint("LEFT", btnPrev, "RIGHT", 4, 0)

    local scaleTitle = topCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    scaleTitle:SetPoint("LEFT", btnNext, "RIGHT", 10, 0)
    scaleTitle:SetWidth(235)
    scaleTitle:SetJustifyH("LEFT")

    local btnNew = Theme.CreateButton(topCard, L["New"], 48, 22, "default")
    btnNew:SetPoint("TOPRIGHT", -124, -8)
    local btnClone = Theme.CreateButton(topCard, L["Clone"], 54, 22, "accent")
    btnClone:SetPoint("LEFT", btnNew, "RIGHT", 4, 0)
    local btnDelete = Theme.CreateButton(topCard, L["Delete"], 56, 22, "danger")
    btnDelete:SetPoint("LEFT", btnClone, "RIGHT", 4, 0)

    local nameLbl = topCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nameLbl:SetPoint("TOPLEFT", 10, -39)
    nameLbl:SetText(L["Name:"])
    Theme.ColorText(nameLbl, "textDim")

    local nameBox = Theme.CreateInput(topCard, 150, 20, false)
    nameBox:SetPoint("LEFT", nameLbl, "RIGHT", 6, 0)

    local roleLbl = topCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    roleLbl:SetPoint("LEFT", nameBox, "RIGHT", 12, 0)
    roleLbl:SetText(L["Role:"])
    Theme.ColorText(roleLbl, "textDim")

    local currentScaleRef = { s = nil }
    local roleSeg = Theme.CreateSegmented(topCard, ROLES, 210, 20,
        function() return currentScaleRef.s and currentScaleRef.s.role or "MELEE" end,
        function(newRole)
            local s = currentScaleRef.s
            if s and s.isCustom then
                Engine.UpdateCustomScaleMeta(s.scaleKey, nil, newRole)
            end
        end
    )
    roleSeg:SetPoint("LEFT", roleLbl, "RIGHT", 6, 0)

    local readOnlyNote = topCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    readOnlyNote:SetPoint("BOTTOMLEFT", 10, 6)
    readOnlyNote:SetText(L["Built-in scale (read-only). Click Clone to customize weights."])
    Theme.ColorText(readOnlyNote, "warning")

    -- Scrollable stat editor card
    local scrollCard = Theme.CreateCard(panel, nil)
    scrollCard:SetPoint("TOPLEFT", topCard, "BOTTOMLEFT", 0, -8)
    scrollCard:SetPoint("BOTTOMRIGHT", 0, 0)

    local scroll = CreateFrame("ScrollFrame", nil, scrollCard, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -26, 6)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(465, 620)
    scroll:SetScrollChild(content)

    local statInputs = {}
    local y = -4
    for _, grp in ipairs(STAT_GROUPS) do
        local gHdr = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        gHdr:SetPoint("TOPLEFT", 6, y)
        gHdr:SetText(L[grp.title])
        Theme.ColorText(gHdr, "accent")
        y = y - 18

        for i, pair in ipairs(grp.stats) do
            local statKey, statLabel = pair[1], L[pair[2]]
            local col = ((i - 1) % 2) * 228
            local lbl = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            lbl:SetPoint("TOPLEFT", 10 + col, y - 3)
            lbl:SetWidth(124)
            lbl:SetJustifyH("LEFT")
            lbl:SetText(statLabel)
            Theme.ColorText(lbl, "textDim")

            local eb = Theme.CreateInput(content, 74, 20, false)
            eb:SetPoint("TOPLEFT", 136 + col, y)
            eb.EditBox._ogStatKey = statKey
            eb.EditBox._ogWrap = eb
            statInputs[statKey] = eb

            if i % 2 == 0 or i == #grp.stats then
                y = y - 24
            end
        end
        y = y - 8
    end
    content:SetHeight(math_abs(y) + 10)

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

    local syncEditor

    nameBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local s = currentScaleRef.s
        if s and s.isCustom then
            Engine.UpdateCustomScaleMeta(s.scaleKey, self:GetText(), nil)
            syncEditor()
        end
    end)
    nameBox:SetScript("OnEditFocusLost", function(self)
        Theme.SetBorderColor(nameBox, "border")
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
        if self._ogWrap then
            Theme.SetBorderColor(self._ogWrap, "border")
        end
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
        local tag = s.isCustom and ("|cff66ff99" .. L["[Custom]"] .. "|r") or ("|cff8892a8" .. L["[Built-in]"] .. "|r")
        scaleTitle:SetText(string_format("|cff%s%s|r %s", s.colorHex, s.label, tag))

        local editable = s.isCustom == true
        readOnlyNote:SetShown(not editable)
        btnDelete:SetEnabled(editable)
        nameBox:SetEnabled(editable)
        nameBox:SetText(s.label or "")
        roleSeg:SetAlpha(editable and 1 or 0.5)
        roleSeg:Refresh()

        for statKey, eb in pairs(statInputs) do
            local val = s.weights and s.weights[statKey] or 0
            eb:SetText(val ~= 0 and string_format("%.4g", val) or "0")
            eb:SetEnabled(editable)
        end
    end

    btnPrev:SetScript("OnClick", function()
        local _, avail, idx = getCurrentScale()
        if #avail > 1 then
            selectedWeightScaleKey = avail[((idx - 2) % #avail) + 1].scaleKey
            syncEditor()
        end
    end)
    btnNext:SetScript("OnClick", function()
        local _, avail, idx = getCurrentScale()
        if #avail > 1 then
            selectedWeightScaleKey = avail[(idx % #avail) + 1].scaleKey
            syncEditor()
        end
    end)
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
    local modelCard = Theme.CreateCard(panel, L["Proc & On-Use Evaluation"])
    modelCard:SetPoint("TOPLEFT", 0, 0)
    modelCard:SetPoint("TOPRIGHT", 0, 0)
    modelCard:SetHeight(208)

    local sPPM = Theme.CreateSliderRow(
        modelCard, L["Default Proc Rate (RPPM)"], 0.5, 4.0, 0.1,
        function() return Engine.GetConfig().defaultPPM or 1.5 end,
        function(v) _G.OneGearDB.settings.defaultPPM = v; Engine.InvalidateCache() end,
        function(v) return string.format(L["%.1f PPM"], v) end
    )
    sPPM:SetPoint("TOPLEFT", 8, -32)
    sPPM:SetPoint("TOPRIGHT", -8, -32)

    local sBurst = Theme.CreateSliderRow(
        modelCard, L["On-Use Burst / CD Alignment Multiplier"], 1.0, 2.0, 0.05,
        function() return Engine.GetConfig().burstMultiplier or 1.25 end,
        function(v) _G.OneGearDB.settings.burstMultiplier = v; Engine.InvalidateCache() end,
        function(v) return string.format("x%.2f", v) end
    )
    sBurst:SetPoint("TOPLEFT", 8, -82)
    sBurst:SetPoint("TOPRIGHT", -8, -82)

    local sCond = Theme.CreateSliderRow(
        modelCard, L["Zone / Creature Conditional Uptime Credit"], 0.0, 1.0, 0.05,
        function() return Engine.GetConfig().conditionalUptime or 0.15 end,
        function(v) _G.OneGearDB.settings.conditionalUptime = v; Engine.InvalidateCache() end,
        function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end
    )
    sCond:SetPoint("TOPLEFT", 8, -132)
    sCond:SetPoint("TOPRIGHT", -8, -132)

    local mechCard = Theme.CreateCard(panel, L["Special Mechanics"])
    mechCard:SetPoint("TOPLEFT", modelCard, "BOTTOMLEFT", 0, -10)
    mechCard:SetPoint("TOPRIGHT", modelCard, "BOTTOMRIGHT", 0, -10)
    mechCard:SetHeight(112)

    local swSet = Theme.CreateSwitchRow(
        mechCard, L["Evaluate Set Bonus gains & breaks"],
        L["Credits completing new (N) Set thresholds and penalizes breaking active sets."],
        function() return Engine.GetConfig().enableSetBonuses ~= false end,
        function(v) _G.OneGearDB.settings.enableSetBonuses = v; Engine.InvalidateCache() end
    )
    swSet:SetPoint("TOPLEFT", 6, -32)
    swSet:SetPoint("TOPRIGHT", -6, -32)

    local swCurated = Theme.CreateSwitchRow(
        mechCard, L["Use Curated item overrides"],
        L["Applies hand-tuned models for iconic trinkets and proc weapons before generic heuristics."],
        function() return Engine.GetConfig().enableCuratedOverrides ~= false end,
        function(v) _G.OneGearDB.settings.enableCuratedOverrides = v; Engine.InvalidateCache() end
    )
    swCurated:SetPoint("TOPLEFT", 6, -64)
    swCurated:SetPoint("TOPRIGHT", -6, -64)

    local resetBtn = Theme.CreateButton(panel, L["Reset All Defaults"], 140, 24, "default", function()
        for k, v in pairs(Engine.DEFAULT_SETTINGS) do
            _G.OneGearDB.settings[k] = v
        end
        Theme.RepaintAll()
        if OG.CharacterButton and OG.CharacterButton.UpdatePosition then
            OG.CharacterButton.UpdatePosition()
        end
        Engine.InvalidateCache()
        if refreshCallbacks[3] then refreshCallbacks[3]() end
    end)
    resetBtn:SetPoint("BOTTOMLEFT", 0, 4)

    return function()
        sPPM:Refresh(); sBurst:Refresh(); sCond:Refresh()
        swSet:Refresh(); swCurated:Refresh()
    end
end

-- Page 4: Arrows, Character Button & Theme
local function buildArrowsAndUIPage(panel)
    local arrowCard = Theme.CreateCard(panel, L["Green Upgrade Arrows"])
    arrowCard:SetPoint("TOPLEFT", 0, 0)
    arrowCard:SetPoint("TOPRIGHT", 0, 0)
    arrowCard:SetHeight(248)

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
        local sw = Theme.CreateSwitchRow(
            arrowCard, d[1], d[2],
            function() return Engine.GetConfig()[key] ~= false end,
            function(v) _G.OneGearDB.settings[key] = v; Engine.InvalidateCache() end
        )
        sw:SetPoint("TOPLEFT", 6, -28 - (i - 1) * 22)
        sw:SetPoint("TOPRIGHT", -6, -28 - (i - 1) * 22)
        sw:SetHeight(22)
        switches[i] = sw
    end

    local sMinPct = Theme.CreateSliderRow(
        arrowCard, L["Minimum Upgrade %"], 0.0, 10.0, 0.5,
        function() return Engine.GetConfig().minUpgradePercent or 0.5 end,
        function(v) _G.OneGearDB.settings.minUpgradePercent = v; Engine.InvalidateCache() end,
        function(v) return string.format("%.1f%%", v) end
    )
    sMinPct:SetPoint("TOPLEFT", 6, -162)
    sMinPct:SetWidth(238)

    local sScale = Theme.CreateSliderRow(
        arrowCard, L["Arrow Size"], 0.8, 1.6, 0.1,
        function() return Engine.GetConfig().arrowScale or 1.1 end,
        function(v) _G.OneGearDB.settings.arrowScale = v; Engine.InvalidateCache() end,
        function(v) return string.format("x%.1f", v) end
    )
    sScale:SetPoint("TOPLEFT", 254, -162)
    sScale:SetWidth(240)

    local cLbl = arrowCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cLbl:SetPoint("TOPLEFT", 14, -216)
    cLbl:SetText(L["Icon Corner:"])
    Theme.ColorText(cLbl, "textDim")

    local cornerSeg = Theme.CreateSegmented(
        arrowCard,
        {
            { id = "top_left", label = "TL" }, { id = "top_right", label = "TR" },
            { id = "bottom_left", label = "BL" }, { id = "bottom_right", label = "BR" },
        },
        160, 22,
        function() return Engine.GetConfig().arrowCorner or "top_left" end,
        function(id) _G.OneGearDB.settings.arrowCorner = id; Engine.InvalidateCache() end
    )
    cornerSeg:SetPoint("LEFT", cLbl, "RIGHT", 10, 0)

    -- Bottom card: Character Window Button & Interface Theme
    local uiCard = Theme.CreateCard(panel, L["Character Button & Interface Theme"])
    uiCard:SetPoint("TOPLEFT", arrowCard, "BOTTOMLEFT", 0, -10)
    uiCard:SetPoint("BOTTOMRIGHT", 0, 0)

    local cbLbl = uiCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cbLbl:SetPoint("TOPLEFT", 14, -34)
    cbLbl:SetText(L["Character Window Button:"])
    Theme.ColorText(cbLbl, "text")

    local cbSeg = Theme.CreateSegmented(
        uiCard,
        {
            { id = "auto", label = L["Auto"] }, { id = "left", label = L["Left"] },
            { id = "right", label = L["Right"] }, { id = "hidden", label = L["Off"] },
        },
        220, 22,
        function() return Engine.GetConfig().charButtonPosition or "auto" end,
        function(id)
            _G.OneGearDB.settings.charButtonPosition = id
            if OG.CharacterButton and OG.CharacterButton.UpdatePosition then
                OG.CharacterButton.UpdatePosition()
            end
        end
    )
    cbSeg:SetPoint("TOPRIGHT", -14, -30)

    local thLbl = uiCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    thLbl:SetPoint("TOPLEFT", 14, -64)
    thLbl:SetText(L["Color Scheme:"])
    Theme.ColorText(thLbl, "text")

    local thSeg = Theme.CreateSegmented(
        uiCard,
        {
            { id = "dusk", label = L["Dusk"] },
            { id = "night", label = L["Night"] },
            { id = "graphite", label = L["Graphite"] },
        },
        220, 22,
        function() return Theme.GetSchemeKey() end,
        function(id) Theme.SetScheme(id) end
    )
    thSeg:SetPoint("TOPRIGHT", -14, -60)

    local swMinimap = Theme.CreateSwitchRow(
        uiCard, L["Show minimap icon"], L["Show the OneGear button on the minimap."],
        function() return Engine.GetConfig().showMinimapButton ~= false end,
        function(v)
            _G.OneGearDB.settings.showMinimapButton = v
            if OG.MinimapButton and OG.MinimapButton.UpdateVisibility then
                OG.MinimapButton.UpdateVisibility()
            end
        end
    )
    swMinimap:SetPoint("TOPLEFT", 6, -90)
    swMinimap:SetPoint("TOPRIGHT", -6, -90)
    swMinimap:SetHeight(22)

    return function()
        for _, sw in ipairs(switches) do sw:Refresh() end
        sMinPct:Refresh(); sScale:Refresh(); cornerSeg:Refresh()
        cbSeg:Refresh(); thSeg:Refresh(); swMinimap:Refresh()
    end
end

-- Page 5: Import / Export
local function buildImportExportPage(panel)
    local card = Theme.CreateCard(panel, L["Pawn v1 & OneGear v1 Strings"])
    card:SetAllPoints(panel)

    local boxBg = CreateFrame("Frame", nil, card)
    boxBg:SetPoint("TOPLEFT", 10, -34)
    boxBg:SetPoint("TOPRIGHT", -10, -34)
    boxBg:SetHeight(210)
    Theme.Fill(boxBg, "inputBg")
    Theme.Border(boxBg, "border", 1)

    local scroll = CreateFrame("ScrollFrame", nil, boxBg, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -26, 8)

    local editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetFontObject(ChatFontNormal)
    editBox:SetWidth(445)
    editBox:SetAutoFocus(false)
    editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    scroll:SetScrollChild(editBox)

    local previewTxt = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    previewTxt:SetPoint("TOPLEFT", 12, -252)
    previewTxt:SetPoint("TOPRIGHT", -12, -252)
    previewTxt:SetJustifyH("LEFT")
    previewTxt:SetText(L["Paste a Pawn v1 or OneGear v1 string above to preview."])
    Theme.ColorText(previewTxt, "textDim")

    local statusTxt = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusTxt:SetPoint("TOPLEFT", 12, -274)
    statusTxt:SetPoint("TOPRIGHT", -12, -274)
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
            previewTxt:SetText(string.format("|cff66ff99" .. L["Valid %s %s"] .. "|r: '%s' | %s | %s | %d | %d",
                info.format, info.version, info.label, info.class, info.role, info.statCount, info.overrideCount))
        else
            previewTxt:SetText("|cffffaa33" .. tostring(info) .. "|r")
        end
    end)

    local expLbl = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    expLbl:SetPoint("BOTTOMLEFT", 12, 46)
    expLbl:SetText(L["Export Scale:"])
    Theme.ColorText(expLbl, "textDim")

    local expPrev = Theme.CreateButton(card, "<", 22, 20, "default")
    expPrev:SetPoint("LEFT", expLbl, "RIGHT", 6, 0)
    local expNext = Theme.CreateButton(card, ">", 22, 20, "default")
    expNext:SetPoint("LEFT", expPrev, "RIGHT", 4, 0)
    local expName = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    expName:SetPoint("LEFT", expNext, "RIGHT", 8, 0)

    local function getExportScale()
        local avail = Engine.GetAvailableScales()
        if #avail == 0 then return nil, avail, 1 end
        for i, s in ipairs(avail) do
            if s.scaleKey == selectedExportScaleKey then return s, avail, i end
        end
        selectedExportScaleKey = avail[1].scaleKey
        return avail[1], avail, 1
    end

    local function syncExportLabel()
        local s = getExportScale()
        if s then
            expName:SetText(string.format("|cff%s%s|r", s.colorHex, s.label))
        end
    end

    expPrev:SetScript("OnClick", function()
        local _, avail, idx = getExportScale()
        if #avail > 1 then
            selectedExportScaleKey = avail[((idx - 2) % #avail) + 1].scaleKey
            syncExportLabel()
        end
    end)
    expNext:SetScript("OnClick", function()
        local _, avail, idx = getExportScale()
        if #avail > 1 then
            selectedExportScaleKey = avail[(idx % #avail) + 1].scaleKey
            syncExportLabel()
        end
    end)

    local btnImport = Theme.CreateButton(card, L["Import Scale"], 118, 24, "accent", function()
        local ok, msg, newKey = Engine.ImportString(editBox:GetText())
        if ok then
            statusTxt:SetText("|cff66ff99" .. msg .. "|r")
            if newKey then selectedWeightScaleKey = newKey end
            printMsg(msg)
        else
            statusTxt:SetText("|cffff6666" .. L["Error: "] .. tostring(msg) .. "|r")
        end
    end)
    btnImport:SetPoint("BOTTOMLEFT", 12, 12)

    local btnExpOG = Theme.CreateButton(card, L["Export OneGear v1"], 136, 24, "default", function()
        local s = getExportScale()
        if s then
            local str = Engine.ExportString(s.scaleKey, "onegear")
            editBox:SetText(str or "")
            editBox:HighlightText()
            editBox:SetFocus()
            statusTxt:SetText(string_format(L["Exported '%s' (OneGear v1). Ctrl+C to copy."], s.label))
        end
    end)
    btnExpOG:SetPoint("LEFT", btnImport, "RIGHT", 8, 0)

    local btnExpPawn = Theme.CreateButton(card, L["Export Pawn v1"], 122, 24, "default", function()
        local s = getExportScale()
        if s then
            local str = Engine.ExportString(s.scaleKey, "pawn")
            editBox:SetText(str or "")
            editBox:HighlightText()
            editBox:SetFocus()
            statusTxt:SetText(string_format(L["Exported '%s' (Pawn v1). Ctrl+C to copy."], s.label))
        end
    end)
    btnExpPawn:SetPoint("LEFT", btnExpOG, "RIGHT", 8, 0)

    return syncExportLabel
end

-- Page 6: Custom Item Overrides
local function buildOverridesPage(panel)
    local addCard = Theme.CreateCard(panel, L["Add Item Override"])
    addCard:SetPoint("TOPLEFT", 0, 0)
    addCard:SetPoint("TOPRIGHT", 0, 0)
    addCard:SetHeight(98)

    local lblId = addCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblId:SetPoint("TOPLEFT", 12, -38)
    lblId:SetText(L["Item ID:"])
    Theme.ColorText(lblId, "textDim")
    local inId = Theme.CreateInput(addCard, 78, 22, true)
    inId:SetPoint("LEFT", lblId, "RIGHT", 6, 0)

    local lblScore = addCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblScore:SetPoint("LEFT", inId, "RIGHT", 14, 0)
    lblScore:SetText(L["Bonus EP:"])
    Theme.ColorText(lblScore, "textDim")
    local inScore = Theme.CreateInput(addCard, 72, 22, false)
    inScore:SetPoint("LEFT", lblScore, "RIGHT", 6, 0)

    local lblNote = addCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lblNote:SetPoint("TOPLEFT", 12, -68)
    lblNote:SetText(L["Note:"])
    Theme.ColorText(lblNote, "textDim")
    local inNote = Theme.CreateInput(addCard, 275, 22, false)
    inNote:SetPoint("LEFT", lblNote, "RIGHT", 20, 0)

    local listCard = Theme.CreateCard(panel, L["Saved User Overrides"])
    listCard:SetPoint("TOPLEFT", addCard, "BOTTOMLEFT", 0, -10)
    listCard:SetPoint("BOTTOMRIGHT", 0, 0)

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

        for i = 1, math_min(#keys, 9) do
            local id = keys[i]
            local ov = ovs[id]
            local row = rows[i]
            if not row then
                row = CreateFrame("Frame", nil, listCard)
                row:SetHeight(24)
                Theme.Fill(row, "inputBg")
                Theme.Border(row, "separator", 1)
                row.txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.txt:SetPoint("LEFT", 8, 0)
                row.txt:SetPoint("RIGHT", -32, 0)
                row.txt:SetJustifyH("LEFT")
                row.del = Theme.CreateButton(row, "X", 22, 20, "danger", onDeleteOverrideClick)
                row.del:SetPoint("RIGHT", -2, 0)
                rows[i] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 10, -32 - (i - 1) * 26)
            row:SetPoint("TOPRIGHT", -10, -32 - (i - 1) * 26)
            row.del._ogItemID = id
            local itemName = Compat.GetItemInfo(id) or ("Item #" .. id)
            row.txt:SetText(string_format("[%d] %s: |cff66ff99%+.1f|r (%s)", id, itemName, ov.score or 0, ov.note or "custom"))
            row:Show()
        end
    end

    local saveBtn = Theme.CreateButton(addCard, L["Save Override"], 118, 22, "accent", function()
        local id = tonumber(inId:GetText())
        local sc = tonumber(inScore:GetText())
        if not id or not sc then
            printMsg(L["Enter valid Item ID and Bonus EP."])
            return
        end
        _G.OneGearDB.userOverrides[id] = {
            score = sc,
            note = (inNote:GetText() ~= "" and inNote:GetText()) or L["User override"],
            replaceHeuristics = true,
        }
        inId:SetText(""); inScore:SetText(""); inNote:SetText("")
        Engine.InvalidateCache()
        refreshList()
    end)
    saveBtn:SetPoint("LEFT", inNote, "RIGHT", 14, 0)

    return refreshList
end

local function updateCharBadge()
    if not charBadgeFS then return end
    local classFile, classLocal = Compat.GetPlayerClass()
    local hex = Compat.GetClassColorHex(classFile)
    local band = Engine.GetBand()
    local bandText = (band == "max") and Engine.GetBandLabel("max") or string.format(L["Lvl %d (%s)"], Compat.GetPlayerLevel(), Engine.GetBandShortLabel(band))
    charBadgeFS:SetText(string.format("|cff%s%s|r\n|cff9aa6c0%s|r", hex, classLocal, bandText))
end

local function ensureWindow()
    if mainFrame then return end

    mainFrame = CreateFrame("Frame", "OneGearOptionsFrame", UIParent)
    mainFrame:SetSize(700, 500)
    mainFrame:SetPoint("CENTER")
    mainFrame:SetFrameStrata("DIALOG")
    mainFrame:SetMovable(true)
    mainFrame:EnableMouse(true)
    mainFrame:SetClampedToScreen(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)
    Theme.Fill(mainFrame, "bg")
    Theme.Border(mainFrame, "borderStrong", 1)

    if UISpecialFrames then
        table.insert(UISpecialFrames, "OneGearOptionsFrame")
    end

    -- Left Sidebar (165px)
    local sidebar = CreateFrame("Frame", nil, mainFrame)
    sidebar:SetPoint("TOPLEFT", 1, -1)
    sidebar:SetPoint("BOTTOMLEFT", 1, 1)
    sidebar:SetWidth(165)
    Theme.Fill(sidebar, "sidebar")

    local sideDiv = sidebar:CreateTexture(nil, "BORDER")
    sideDiv:SetTexture(Theme.WHITE)
    sideDiv:SetWidth(1)
    sideDiv:SetPoint("TOPRIGHT", sidebar, "TOPRIGHT", 0, 0)
    sideDiv:SetPoint("BOTTOMRIGHT", sidebar, "BOTTOMRIGHT", 0, 0)
    Theme.RegisterPainter(sideDiv, function(t) t:SetVertexColor(Theme.Color("separator")) end)

    local logo = sidebar:CreateTexture(nil, "ARTWORK")
    logo:SetSize(36, 36)
    logo:SetPoint("TOPLEFT", 12, -12)
    logo:SetTexture(Theme.LOGO_TEXTURE)

    local brandTitle = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    brandTitle:SetPoint("TOPLEFT", 54, -14)
    brandTitle:SetText("OneGear")
    Theme.ColorText(brandTitle, "text")

    local brandSub = sidebar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    brandSub:SetPoint("TOPLEFT", 54, -32)
    brandSub:SetText(L["Gear Advisor"])
    Theme.ColorText(brandSub, "textMuted")

    local verPill = CreateFrame("Frame", nil, sidebar)
    verPill:SetSize(56, 16)
    verPill:SetPoint("TOPLEFT", 12, -56)
    Theme.Fill(verPill, "accentDim")
    Theme.Border(verPill, "accentLine", 1)
    local verTxt = verPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    verTxt:SetPoint("CENTER", 0, 0)
    verTxt:SetText("v" .. OG.VERSION)
    Theme.ColorText(verTxt, "accent")

    local brandRule = sidebar:CreateTexture(nil, "ARTWORK")
    brandRule:SetTexture(Theme.WHITE)
    brandRule:SetHeight(1)
    brandRule:SetPoint("TOPLEFT", 10, -80)
    brandRule:SetPoint("TOPRIGHT", -10, -80)
    Theme.RegisterPainter(brandRule, function(t) t:SetVertexColor(Theme.Color("separator")) end)

    -- Navigation Items
    for i, meta in ipairs(PAGES) do
        local nb = CreateFrame("Button", nil, sidebar)
        nb:SetSize(149, 28)
        nb:SetPoint("TOPLEFT", 8, -90 - (i - 1) * 32)
        nb._ogHovered = false
        nb._ogActive = false

        local bg = nb:CreateTexture(nil, "BACKGROUND", nil, -3)
        bg:SetAllPoints(nb)
        bg:SetTexture(Theme.WHITE)

        local bar = nb:CreateTexture(nil, "OVERLAY", nil, 2)
        bar:SetSize(2, 18)
        bar:SetPoint("LEFT", nb, "LEFT", 0, 0)
        bar:SetTexture(Theme.WHITE)

        local lbl = nb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("LEFT", 12, 0)
        lbl:SetText(meta.label)

        local function paintNav()
            if nb._ogActive then
                bg:SetVertexColor(Theme.Color("selected"))
                bar:SetVertexColor(Theme.Color("accent"))
                bar:Show()
                lbl:SetTextColor(Theme.Color("accent"))
            elseif nb._ogHovered then
                bg:SetVertexColor(Theme.Color("hover"))
                bar:Hide()
                lbl:SetTextColor(Theme.Color("text"))
            else
                bg:SetVertexColor(0, 0, 0, 0)
                bar:Hide()
                lbl:SetTextColor(Theme.Color("textDim"))
            end
        end
        nb._ogPaint = paintNav
        Theme.RegisterPainter(nb, paintNav)

        nb:SetScript("OnEnter", function(self) self._ogHovered = true; paintNav() end)
        nb:SetScript("OnLeave", function(self) self._ogHovered = false; paintNav() end)
        nb:SetScript("OnClick", function() selectTab(i) end)
        navButtons[i] = nb
    end

    -- Bottom character badge
    local badgeBox = CreateFrame("Frame", nil, sidebar)
    badgeBox:SetPoint("BOTTOMLEFT", 10, 10)
    badgeBox:SetPoint("BOTTOMRIGHT", -10, 10)
    badgeBox:SetHeight(42)
    Theme.Fill(badgeBox, "panel")
    Theme.Border(badgeBox, "separator", 1)
    charBadgeFS = badgeBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    charBadgeFS:SetPoint("LEFT", 8, 0)
    charBadgeFS:SetJustifyH("LEFT")

    -- Right Header Band
    local header = CreateFrame("Frame", nil, mainFrame)
    header:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 0, 0)
    header:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -1, -1)
    header:SetHeight(56)
    Theme.Gradient(header, "sky", "bg")

    local hdrRule = header:CreateTexture(nil, "BORDER")
    hdrRule:SetTexture(Theme.WHITE)
    hdrRule:SetHeight(1)
    hdrRule:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    hdrRule:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    Theme.RegisterPainter(hdrRule, function(t) t:SetVertexColor(Theme.Color("separator")) end)

    headerTitleFS = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    headerTitleFS:SetPoint("TOPLEFT", 14, -10)
    Theme.ColorText(headerTitleFS, "text")

    headerDescFS = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    headerDescFS:SetPoint("TOPLEFT", 14, -32)
    Theme.ColorText(headerDescFS, "textDim")

    local closeBtn = Theme.CreateButton(header, "X", 24, 24, "ghost", function() mainFrame:Hide() end)
    closeBtn:SetPoint("TOPRIGHT", -10, -12)

    -- Subtle Logo Watermark
    local watermark = mainFrame:CreateTexture(nil, "BACKGROUND", nil, -4)
    watermark:SetSize(112, 112)
    watermark:SetPoint("BOTTOMRIGHT", -18, 46)
    watermark:SetTexture(Theme.LOGO_TEXTURE)
    watermark:SetAlpha(0.05)

    -- Footer Bar
    local footer = CreateFrame("Frame", nil, mainFrame)
    footer:SetPoint("BOTTOMLEFT", sidebar, "BOTTOMRIGHT", 0, 0)
    footer:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -1, 1)
    footer:SetHeight(36)
    Theme.Fill(footer, "footer")

    local ftrRule = footer:CreateTexture(nil, "BORDER")
    ftrRule:SetTexture(Theme.WHITE)
    ftrRule:SetHeight(1)
    ftrRule:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
    ftrRule:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
    Theme.RegisterPainter(ftrRule, function(t) t:SetVertexColor(Theme.Color("separator")) end)

    local ftrTip = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ftrTip:SetPoint("LEFT", 14, 0)
    ftrTip:SetText(L["Hold Shift over items for full math"])
    Theme.ColorText(ftrTip, "textMuted")

    local btnCloseFtr = Theme.CreateButton(footer, L["Close"], 66, 22, "default", function() mainFrame:Hide() end)
    btnCloseFtr:SetPoint("RIGHT", -10, 0)
    local btnDiagFtr = Theme.CreateButton(footer, L["Run Diag"], 76, 22, "default", function() UI.RunDiag() end)
    btnDiagFtr:SetPoint("RIGHT", btnCloseFtr, "LEFT", -6, 0)
    local btnBlizzFtr = Theme.CreateButton(footer, L["Blizzard Settings"], 114, 22, "default", function()
        if OG.BlizzardSettings and OG.BlizzardSettings.Open then OG.BlizzardSettings.Open() end
    end)
    btnBlizzFtr:SetPoint("RIGHT", btnDiagFtr, "LEFT", -6, 0)

    -- Page Container
    local body = CreateFrame("Frame", nil, mainFrame)
    body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 12, -10)
    body:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", -12, 10)

    local builders = {
        buildScalesPage,
        buildWeightsPage,
        buildHeuristicsPage,
        buildArrowsAndUIPage,
        buildImportExportPage,
        buildOverridesPage,
    }

    for i = 1, #PAGES do
        local p = CreateFrame("Frame", nil, body)
        p:SetAllPoints(body)
        p:Hide()
        tabPanels[i] = p
        refreshCallbacks[i] = builders[i](p)
    end
end

---@param tabIndex? number
function UI.OpenTab(tabIndex)
    ensureWindow()
    updateCharBadge()
    selectTab(tabIndex or 1)
    mainFrame:Show()
end

function UI.ToggleOptions()
    if mainFrame and mainFrame:IsShown() then
        mainFrame:Hide()
        return
    end
    UI.OpenTab(activeTab)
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
                table.insert(report, { itemID = p.itemID, link = link, unparsed = p.unparsedEffects })
                for _, line in ipairs(p.unparsedEffects) do
                    unparsedCount = unparsedCount + 1
                    if #samples < 12 then
                        table.insert(samples, string.format("%s -> %s", link, line))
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

    printMsg(string.format(L["Diag scanned %d gear items: %d unrecognized effect lines."], itemsScanned, unparsedCount))
    for _, s in ipairs(samples) do
        print("  " .. s)
    end
end

local function runArrowsDiag()
    local cfg = Engine.GetConfig()
    local st = OG.UpgradeArrows and OG.UpgradeArrows.GetStatus and OG.UpgradeArrows.GetStatus() or {}
    printMsg(string.format("Arrows: init=%s, bagPlugin=%s (DaylightUI=%s), betterBags=%s (%s), euiBags=%s, duiQuest=%s, duiRolls=%s, showBags=%s, rollHook=%s, showRolls=%s, minPct=%.1f%%, checkLvl=%s",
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
                                verdict = string.format("|cffffaa33ReqLvl %d|r", reqLvl)
                            else
                                verdict = string.format("%+.1f%% (score %.1f vs %.1f)", r.deltaPct or 0, r.totalScore or 0, r.compareScore or 0)
                            end
                        end
                    end
                    print(string.format("  [Bag %d:%d] %s -> %s", bag, slot, link, verdict))
                end
            end
        end
    end
    if gearCount == 0 then
        print(string_format("  (No weapons or armor found in bags 0-%d.)", maxBag))
    end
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
        elseif cmd == "scale" then
            local classFile = select(1, Compat.GetPlayerClass())
            local key = rest and rest:lower() or ""
            local target = Engine.FindScale(classFile .. ":" .. key, classFile) or Engine.FindScale(rest, classFile)
            if target and _G.OneGearCharDB then
                _G.OneGearCharDB.visibleScales = _G.OneGearCharDB.visibleScales or {}
                local vis = _G.OneGearCharDB.visibleScales
                vis[target.scaleKey] = not vis[target.scaleKey]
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
