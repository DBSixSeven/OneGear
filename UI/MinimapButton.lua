---@type string, OneGearAddon
local _, OG = ...
local Engine = OG.Engine
local Theme = OG.Theme
local L = OG.L

local ipairs = ipairs
local tonumber = tonumber
local math_rad = math.rad
local math_cos = math.cos
local math_sin = math.sin
local math_deg = math.deg
local math_atan2 = math.atan2
local table_insert = table.insert
local table_concat = table.concat

local MinimapButton = {}
OG.MinimapButton = MinimapButton

local button = nil
local initialized = false
local isDragging = false

local function updateAnglePosition()
    if not button then return end
    local minimap = _G.Minimap
    if not minimap or button:GetParent() ~= minimap then
        return
    end
    local cfg = Engine.GetConfig()
    local deg = tonumber(cfg.minimapAngle) or 220
    local rad = math_rad(deg)
    local radius = ((minimap:GetWidth() or 140) / 2) + 8
    button:ClearAllPoints()
    button:SetPoint("CENTER", minimap, "CENTER", math_cos(rad) * radius, math_sin(rad) * radius)
end

local function onDragUpdate()
    local minimap = _G.Minimap
    if not minimap then return end
    local mx, my = minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = minimap:GetEffectiveScale() or 1
    if mx and my and cx and cy then
        local dx = (cx / scale) - mx
        local dy = (cy / scale) - my
        local angle = math_deg(math_atan2(dy, dx))
        if _G.OneGearDB and _G.OneGearDB.settings then
            _G.OneGearDB.settings.minimapAngle = angle
        end
        updateAnglePosition()
    end
end

local function stopDragging(self)
    if not isDragging then return end
    isDragging = false
    self:UnlockHighlight()
    self:SetScript("OnUpdate", nil)
end

function MinimapButton.UpdatePosition()
    updateAnglePosition()
end

function MinimapButton.UpdateVisibility()
    if not button then return end
    local cfg = Engine.GetConfig()
    if cfg.showMinimapButton == false then
        button:Hide()
    else
        button:Show()
        updateAnglePosition()
    end
end

local function createMinimapButton()
    if button then return end
    local minimap = _G.Minimap
    if not minimap then return end

    button = CreateFrame("Button", "OneGearMinimapButton", minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:SetClampedToScreen(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local isModernMinimap = (_G.AddonCompartmentFrame ~= nil) or (OG.Compat and OG.Compat.IS_RETAIL)

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(isModernMinimap and 24 or 20, isModernMinimap and 24 or 20)
    bg:SetPoint("CENTER", 0, 0)
    bg:SetTexture(136467)
    button.background = bg

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexture((Theme and Theme.LOGO_TEXTURE) or "Interface\\AddOns\\OneGear\\Textures\\Logo")
    icon:SetTexCoord(0, 1, 0, 1)
    button.icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(isModernMinimap and 50 or 53, isModernMinimap and 50 or 53)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture(136430)
    button.border = border

    button:SetHighlightTexture(136477)

    button:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText("OneGear v" .. OG.VERSION, 0.90, 0.73, 0.40)
            local vis = Engine.GetVisibleScales()
            local names = {}
            for _, s in ipairs(vis) do table_insert(names, s.label) end
            GameTooltip:AddLine(L["Active: "] .. (#names > 0 and table_concat(names, ", ") or L["Default"]), 0.85, 0.88, 0.95, true)
            GameTooltip:AddLine(L["Left-click: Open OneGear"], 0.42, 0.85, 0.60)
            GameTooltip:AddLine(L["Right-click: Stat Weight Builder"], 0.42, 0.85, 0.60)
            GameTooltip:AddLine(L["Drag: Move minimap icon"], 0.65, 0.72, 0.82)
            GameTooltip:Show()
        end
    end)

    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    button:SetScript("OnClick", function(_, mouseBtn)
        if isDragging then return end
        if mouseBtn == "RightButton" then
            if OG.UI and OG.UI.OpenTab then OG.UI.OpenTab(2) end
        else
            if OG.UI and OG.UI.ToggleOptions then OG.UI.ToggleOptions() end
        end
    end)

    button:SetScript("OnDragStart", function(self)
        if self:GetParent() ~= _G.Minimap then return end
        isDragging = true
        self:LockHighlight()
        self:SetScript("OnUpdate", onDragUpdate)
    end)

    button:SetScript("OnDragStop", stopDragging)
    button:SetScript("OnHide", stopDragging)
end

function MinimapButton.Initialize()
    if initialized then return end
    initialized = true
    createMinimapButton()
    MinimapButton.UpdateVisibility()
end
