---@type string, OneGearAddon
local _, OG = ...

local pairs = pairs
local ipairs = ipairs
local pcall = pcall
local math_max = math.max
local math_min = math.min
local math_floor = math.floor
local setmetatable = setmetatable

local Theme = {}
OG.Theme = Theme

Theme.LOGO_TEXTURE = "Interface\\AddOns\\OneGear\\Textures\\Logo"
Theme.WHITE = "Interface\\Buttons\\WHITE8X8"

local BORDER_EDGES = { "top", "bottom", "left", "right" }

Theme.SCHEMES = {
    dusk = {
        bg        = { 0.095, 0.115, 0.178, 0.97 },
        panel     = { 0.110, 0.133, 0.203, 0.98 },
        panelAlt  = { 0.139, 0.166, 0.249, 1.00 },
        sidebar   = { 0.072, 0.088, 0.140, 1.00 },
        footer    = { 0.080, 0.097, 0.151, 1.00 },
        sky       = { 0.156, 0.196, 0.329, 1.00 },
        text      = { 0.967, 0.974, 0.991, 1.00 },
        textDim   = { 0.765, 0.793, 0.868, 1.00 },
        textMuted = { 0.606, 0.637, 0.726, 1.00 },
    },
    night = {
        bg        = { 0.039, 0.051, 0.086, 0.97 },
        panel     = { 0.051, 0.066, 0.110, 0.98 },
        panelAlt  = { 0.075, 0.094, 0.149, 1.00 },
        sidebar   = { 0.027, 0.035, 0.063, 1.00 },
        footer    = { 0.031, 0.040, 0.071, 1.00 },
        sky       = { 0.075, 0.106, 0.200, 1.00 },
        text      = { 0.960, 0.970, 0.990, 1.00 },
        textDim   = { 0.690, 0.720, 0.800, 1.00 },
        textMuted = { 0.500, 0.540, 0.630, 1.00 },
    },
    graphite = {
        bg        = { 0.131, 0.137, 0.146, 0.97 },
        panel     = { 0.150, 0.156, 0.165, 0.98 },
        panelAlt  = { 0.182, 0.190, 0.202, 1.00 },
        sidebar   = { 0.104, 0.109, 0.116, 1.00 },
        footer    = { 0.113, 0.118, 0.125, 1.00 },
        sky       = { 0.200, 0.215, 0.239, 1.00 },
        text      = { 0.974, 0.974, 0.974, 1.00 },
        textDim   = { 0.793, 0.801, 0.813, 1.00 },
        textMuted = { 0.635, 0.646, 0.663, 1.00 },
    },
}

Theme.SHARED = {
    accent       = { 0.90, 0.73, 0.40, 1.00 }, -- Accent Gold
    accentDim    = { 0.90, 0.73, 0.40, 0.18 },
    accentLine   = { 0.90, 0.73, 0.40, 0.48 },
    success      = { 0.42, 0.85, 0.60, 1.00 },
    successDim   = { 0.20, 0.58, 0.36, 0.90 },
    warning      = { 0.98, 0.75, 0.30, 1.00 },
    danger       = { 0.96, 0.45, 0.45, 1.00 },
    dangerDim    = { 0.65, 0.20, 0.22, 0.35 },
    border       = { 1.00, 1.00, 1.00, 0.11 },
    borderStrong = { 1.00, 1.00, 1.00, 0.20 },
    separator    = { 1.00, 1.00, 1.00, 0.08 },
    hover        = { 1.00, 1.00, 1.00, 0.06 },
    selected     = { 0.90, 0.73, 0.40, 0.13 },
    track        = { 1.00, 1.00, 1.00, 0.14 },
    inputBg      = { 0.03, 0.04, 0.07, 0.78 },
    knob         = { 0.97, 0.98, 1.00, 1.00 },
    onAccent     = { 0.05, 0.06, 0.10, 1.00 },
}

local painters = setmetatable({}, { __mode = "k" })

function Theme.GetSchemeKey()
    local db = _G.OneGearDB
    local k = db and db.settings and db.settings.uiTheme
    if k and Theme.SCHEMES[k] then return k end
    return "dusk"
end

---@param name string
---@return number, number, number, number
function Theme.Color(name)
    local scheme = Theme.SCHEMES[Theme.GetSchemeKey()] or Theme.SCHEMES.dusk
    local c = scheme[name] or Theme.SHARED[name]
    if c then
        return c[1], c[2], c[3], c[4] or 1
    end
    return 1, 1, 1, 1
end

---@param obj table
---@param fn fun(obj: table)
function Theme.RegisterPainter(obj, fn)
    painters[obj] = fn
    fn(obj)
end

function Theme.RepaintAll()
    for obj, fn in pairs(painters) do
        if obj and fn then
            pcall(fn, obj)
        end
    end
end

---@param schemeKey string
function Theme.SetScheme(schemeKey)
    if not Theme.SCHEMES[schemeKey] then return end
    if _G.OneGearDB and _G.OneGearDB.settings then
        _G.OneGearDB.settings.uiTheme = schemeKey
    end
    Theme.RepaintAll()
end

function Theme.Fill(frame, colorKey, layer, subLevel)
    local tex = frame._ogFill
    if not tex then
        tex = frame:CreateTexture(nil, layer or "BACKGROUND", nil, subLevel or -6)
        tex:SetAllPoints(frame)
        tex:SetTexture(Theme.WHITE)
        frame._ogFill = tex
    end
    Theme.RegisterPainter(tex, function(t)
        t:SetVertexColor(Theme.Color(colorKey))
    end)
    return tex
end

function Theme.Gradient(frame, topKey, botKey)
    local tex = frame._ogGrad
    if not tex then
        tex = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
        tex:SetAllPoints(frame)
        tex:SetTexture(Theme.WHITE)
        frame._ogGrad = tex
    end
    Theme.RegisterPainter(tex, function(t)
        local r1, g1, b1, a1 = Theme.Color(topKey)
        local r2, g2, b2, a2 = Theme.Color(botKey)
        if CreateColor and t.SetGradient then
            t:SetGradient("VERTICAL", CreateColor(r2, g2, b2, a2), CreateColor(r1, g1, b1, a1))
        else
            t:SetVertexColor(r1, g1, b1, a1)
        end
    end)
    return tex
end

function Theme.Border(frame, colorKey, thickness)
    thickness = thickness or 1
    local b = frame._ogBorder
    if not b then
        b = {}
        for _, edge in ipairs(BORDER_EDGES) do
            local t = frame:CreateTexture(nil, "BORDER", nil, 1)
            t:SetTexture(Theme.WHITE)
            b[edge] = t
        end
        b.top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        b.top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
        b.top:SetHeight(thickness)

        b.bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
        b.bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
        b.bottom:SetHeight(thickness)

        b.left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -thickness)
        b.left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, thickness)
        b.left:SetWidth(thickness)

        b.right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -thickness)
        b.right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, thickness)
        b.right:SetWidth(thickness)

        frame._ogBorder = b
    end
    frame._ogBorderKey = colorKey or "border"
    Theme.RegisterPainter(b, function()
        local r, g, bCol, a = Theme.Color(frame._ogBorderKey)
        for _, edge in ipairs(BORDER_EDGES) do
            b[edge]:SetVertexColor(r, g, bCol, a)
        end
    end)
    return b
end

function Theme.SetBorderColor(frame, colorKey)
    frame._ogBorderKey = colorKey or "border"
    local b = frame._ogBorder
    if not b then return end
    local r, g, bCol, a = Theme.Color(frame._ogBorderKey)
    for _, edge in ipairs(BORDER_EDGES) do
        b[edge]:SetVertexColor(r, g, bCol, a)
    end
end

function Theme.ColorText(fs, colorKey)
    fs._ogColorKey = colorKey or "text"
    Theme.RegisterPainter(fs, function(f)
        f:SetTextColor(Theme.Color(f._ogColorKey))
    end)
    return fs
end

-- Raised section card with optional gold header & 1px divider
function Theme.CreateCard(parent, title)
    local card = CreateFrame("Frame", nil, parent)
    Theme.Fill(card, "panel")
    Theme.Border(card, "border", 1)

    if title and title ~= "" then
        local hdr = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        hdr:SetPoint("TOPLEFT", 12, -9)
        hdr:SetText(title:upper())
        Theme.ColorText(hdr, "accent")

        local rule = card:CreateTexture(nil, "ARTWORK")
        rule:SetTexture(Theme.WHITE)
        rule:SetHeight(1)
        rule:SetPoint("TOPLEFT", 10, -25)
        rule:SetPoint("TOPRIGHT", -10, -25)
        Theme.RegisterPainter(rule, function(t)
            t:SetVertexColor(Theme.Color("separator"))
        end)

        card.Header = hdr
        card.BodyTop = -31
    else
        card.BodyTop = -10
    end

    return card
end

-- Flat button ("default", "accent", "danger", "ghost")
function Theme.CreateButton(parent, text, w, h, variant, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(w or 90, h or 24)
    btn._ogVariant = variant or "default"
    btn._ogActive = false
    btn._ogHovered = false

    local bg = btn:CreateTexture(nil, "BACKGROUND", nil, -4)
    bg:SetAllPoints(btn)
    bg:SetTexture(Theme.WHITE)
    btn._ogBg = bg

    Theme.Border(btn, "border", 1)

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", 0, 0)
    fs:SetText(text or "")
    btn._ogText = fs

    local function paint()
        local v = btn._ogVariant
        local enabled = btn:IsEnabled()
        local active = btn._ogActive
        local hov = btn._ogHovered

        if active or v == "accent" then
            if hov and enabled then
                bg:SetVertexColor(0.90, 0.73, 0.40, 0.28)
            else
                bg:SetVertexColor(Theme.Color("accentDim"))
            end
            Theme.SetBorderColor(btn, "accentLine")
            fs:SetTextColor(Theme.Color("accent"))
        elseif v == "danger" then
            if hov and enabled then
                bg:SetVertexColor(0.75, 0.22, 0.24, 0.45)
                Theme.SetBorderColor(btn, "danger")
                fs:SetTextColor(Theme.Color("text"))
            else
                bg:SetVertexColor(Theme.Color("panelAlt"))
                Theme.SetBorderColor(btn, "border")
                fs:SetTextColor(Theme.Color("danger"))
            end
        elseif v == "ghost" then
            if hov and enabled then
                bg:SetVertexColor(Theme.Color("hover"))
                Theme.SetBorderColor(btn, "borderStrong")
            else
                bg:SetVertexColor(0, 0, 0, 0)
                Theme.SetBorderColor(btn, "separator")
            end
            fs:SetTextColor(Theme.Color(enabled and "textDim" or "textMuted"))
        else
            if not enabled then
                bg:SetVertexColor(Theme.Color("sidebar"))
                Theme.SetBorderColor(btn, "separator")
                fs:SetTextColor(Theme.Color("textMuted"))
            elseif hov then
                bg:SetVertexColor(Theme.Color("hover"))
                Theme.SetBorderColor(btn, "accentLine")
                fs:SetTextColor(Theme.Color("text"))
            else
                bg:SetVertexColor(Theme.Color("panelAlt"))
                Theme.SetBorderColor(btn, "border")
                fs:SetTextColor(Theme.Color("text"))
            end
        end
    end

    Theme.RegisterPainter(btn, paint)

    btn:SetScript("OnEnter", function(self)
        self._ogHovered = true
        paint()
    end)
    btn:SetScript("OnLeave", function(self)
        self._ogHovered = false
        paint()
    end)
    btn:HookScript("OnEnable", paint)
    btn:HookScript("OnDisable", paint)

    if onClick then
        btn:SetScript("OnClick", onClick)
    end

    function btn:SetText(newText)
        self._ogText:SetText(newText or "")
    end
    function btn:GetText()
        return self._ogText:GetText()
    end
    function btn:SetActive(flag)
        self._ogActive = flag and true or false
        paint()
    end

    return btn
end

-- Pill toggle switch (34x18)
function Theme.CreateSwitch(parent, getter, setter)
    local sw = CreateFrame("Button", nil, parent)
    sw:SetSize(34, 18)

    local track = sw:CreateTexture(nil, "BACKGROUND", nil, -3)
    track:SetAllPoints(sw)
    track:SetTexture(Theme.WHITE)
    Theme.Border(sw, "border", 1)

    local knob = sw:CreateTexture(nil, "OVERLAY", nil, 2)
    knob:SetSize(12, 12)
    knob:SetTexture(Theme.WHITE)

    local function paint()
        local on = getter() and true or false
        if on then
            track:SetVertexColor(Theme.Color("successDim"))
            Theme.SetBorderColor(sw, "success")
            knob:ClearAllPoints()
            knob:SetPoint("RIGHT", sw, "RIGHT", -3, 0)
            knob:SetVertexColor(Theme.Color("knob"))
        else
            track:SetVertexColor(Theme.Color("track"))
            Theme.SetBorderColor(sw, "borderStrong")
            knob:ClearAllPoints()
            knob:SetPoint("LEFT", sw, "LEFT", 3, 0)
            knob:SetVertexColor(Theme.Color("textDim"))
        end
    end

    Theme.RegisterPainter(sw, paint)

    sw:SetScript("OnClick", function()
        local cur = getter() and true or false
        setter(not cur)
        paint()
    end)

    function sw:Refresh()
        paint()
    end

    return sw
end

-- Full-width setting row with label + optional tooltip + pill switch
function Theme.CreateSwitchRow(parent, label, desc, getter, setter)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(28)

    local hoverBg = row:CreateTexture(nil, "BACKGROUND", nil, -4)
    hoverBg:SetAllPoints(row)
    hoverBg:SetTexture(Theme.WHITE)
    hoverBg:SetVertexColor(0, 0, 0, 0)

    local lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", 8, 0)
    lbl:SetPoint("RIGHT", -48, 0)
    lbl:SetJustifyH("LEFT")
    lbl:SetWordWrap(false)
    lbl:SetText(label)
    Theme.ColorText(lbl, "text")

    local sw = Theme.CreateSwitch(row, getter, function(v)
        setter(v)
        row:Refresh()
    end)
    sw:SetPoint("RIGHT", -6, 0)

    row:SetScript("OnClick", function()
        sw:Click()
    end)
    row:SetScript("OnEnter", function(self)
        hoverBg:SetVertexColor(Theme.Color("hover"))
        if desc and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(label, 0.90, 0.73, 0.40)
            GameTooltip:AddLine(desc, 0.85, 0.88, 0.95, true)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function()
        hoverBg:SetVertexColor(0, 0, 0, 0)
        if GameTooltip then GameTooltip:Hide() end
    end)

    function row:Refresh()
        sw:Refresh()
    end

    return row
end

-- Flat slider row
function Theme.CreateSliderRow(parent, label, minV, maxV, step, getter, setter, fmt)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(46)

    local lbl = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("TOPLEFT", 8, -4)
    lbl:SetText(label)
    Theme.ColorText(lbl, "text")

    local valTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valTxt:SetPoint("TOPRIGHT", -8, -4)
    Theme.ColorText(valTxt, "accent")

    local slider = CreateFrame("Slider", nil, row)
    slider:SetPoint("TOPLEFT", 8, -22)
    slider:SetPoint("TOPRIGHT", -8, -22)
    slider:SetHeight(16)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minV, maxV)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:EnableMouse(true)

    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetTexture(Theme.WHITE)
    track:SetHeight(4)
    track:SetPoint("LEFT", slider, "LEFT", 0, 0)
    track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
    Theme.RegisterPainter(track, function(t)
        t:SetVertexColor(Theme.Color("track"))
    end)

    local fill = slider:CreateTexture(nil, "ARTWORK")
    fill:SetTexture(Theme.WHITE)
    fill:SetHeight(4)
    fill:SetPoint("LEFT", track, "LEFT", 0, 0)
    Theme.RegisterPainter(fill, function(t)
        t:SetVertexColor(Theme.Color("accent"))
    end)

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(Theme.WHITE)
    thumb:SetSize(10, 14)
    Theme.RegisterPainter(thumb, function(t)
        t:SetVertexColor(Theme.Color("knob"))
    end)
    slider:SetThumbTexture(thumb)

    local syncing = false
    local function syncVisuals(val)
        local pct = 0
        if maxV > minV then
            pct = math_max(0, math_min(1, (val - minV) / (maxV - minV)))
        end
        local w = slider:GetWidth()
        if w and w > 4 then
            fill:SetWidth(math_max(1, pct * w))
        end
        valTxt:SetText(fmt(val))
    end

    slider:SetScript("OnSizeChanged", function()
        syncVisuals(getter() or minV)
    end)

    slider:SetScript("OnValueChanged", function(_, value)
        if syncing then return end
        local rounded = math_floor((value / step) + 0.5) * step
        setter(rounded)
        syncVisuals(rounded)
    end)

    function row:Refresh()
        syncing = true
        local cur = getter() or minV
        slider:SetValue(cur)
        syncVisuals(cur)
        syncing = false
    end

    return row
end

-- Flat segmented pill selector
function Theme.CreateSegmented(parent, options, w, h, getter, setter)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(w or 220, h or 22)
    Theme.Fill(holder, "inputBg")
    Theme.Border(holder, "border", 1)

    local btns = {}
    local segW = math_floor((w or 220) / #options)

    for i, opt in ipairs(options) do
        local b = CreateFrame("Button", nil, holder)
        b:SetSize(i == #options and ((w or 220) - segW * (#options - 1)) or segW, (h or 22) - 2)
        b:SetPoint("LEFT", holder, "LEFT", (i - 1) * segW, 0)
        b.optId = opt.id

        local bg = b:CreateTexture(nil, "BACKGROUND", nil, -3)
        bg:SetAllPoints(b)
        bg:SetTexture(Theme.WHITE)
        b._bg = bg

        local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("CENTER", 0, 0)
        fs:SetText(opt.label)
        b._fs = fs

        b:SetScript("OnClick", function()
            setter(opt.id)
            holder:Refresh()
        end)
        btns[i] = b
    end

    function holder:Refresh()
        local cur = getter()
        for _, b in ipairs(btns) do
            if b.optId == cur then
                b._bg:SetVertexColor(Theme.Color("accentDim"))
                b._fs:SetTextColor(Theme.Color("accent"))
            else
                b._bg:SetVertexColor(0, 0, 0, 0)
                b._fs:SetTextColor(Theme.Color("textDim"))
            end
        end
    end

    Theme.RegisterPainter(holder, function() holder:Refresh() end)
    return holder
end

-- Flat input box (replaces beveled InputBoxTemplate)
function Theme.CreateInput(parent, w, h, numeric)
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetSize(w or 120, h or 22)
    Theme.Fill(wrap, "inputBg")
    Theme.Border(wrap, "border", 1)

    local eb = CreateFrame("EditBox", nil, wrap)
    eb:SetPoint("TOPLEFT", 6, -2)
    eb:SetPoint("BOTTOMRIGHT", -6, 2)
    eb:SetFontObject(ChatFontNormal)
    eb:SetAutoFocus(false)
    if numeric then eb:SetNumeric(true) end
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEditFocusGained", function()
        Theme.SetBorderColor(wrap, "accentLine")
    end)
    eb:SetScript("OnEditFocusLost", function()
        Theme.SetBorderColor(wrap, "border")
    end)

    wrap.EditBox = eb
    function wrap:GetText() return eb:GetText() end
    function wrap:SetText(t) eb:SetText(t or "") end
    function wrap:SetEnabled(flag)
        eb:SetEnabled(flag)
        eb:SetTextColor(Theme.Color(flag and "text" or "textMuted"))
    end
    function wrap:SetTextColor(r, g, b) eb:SetTextColor(r, g, b) end
    function wrap:SetScript(ev, fn) eb:SetScript(ev, fn) end
    function wrap:ClearFocus() eb:ClearFocus() end

    return wrap
end
