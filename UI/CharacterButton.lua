local _, OG = ...
local Engine = OG.Engine
local Theme = OG.Theme

local CharacterButton = {}
OG.CharacterButton = CharacterButton

local button = nil
local initialized = false

function CharacterButton.UpdatePosition()
    if not button then return end
    local cfg = Engine.GetConfig()
    local pos = cfg.charButtonPosition or "auto"

    if pos == "hidden" then
        button:Hide()
        return
    end

    local side = pos
    if side == "auto" then
        local pawnBtn = _G.PawnUI_InventoryPawnButton
        if pawnBtn and pawnBtn.IsShown and pawnBtn:IsShown() then
            side = "left"
        else
            side = "right"
        end
    end

    local parent = button:GetParent()
    button:ClearAllPoints()
    if side == "left" then
        if _G.CharacterWristSlot then
            button:SetPoint("TOPLEFT", _G.CharacterWristSlot, "BOTTOMLEFT", 1, -8)
        else
            button:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 18, 30)
        end
    else
        if _G.CharacterTrinket1Slot then
            button:SetPoint("TOPRIGHT", _G.CharacterTrinket1Slot, "BOTTOMRIGHT", -1, -8)
        else
            button:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -18, 30)
        end
    end

    button:Show()
end

local function createButton()
    if button then return end
    local parent = _G.PaperDollItemsFrame or _G.PaperDollFrame
    if not parent then return end

    button = CreateFrame("Button", "OneGearCharacterButton", parent)
    button:SetSize(84, 22)
    button:SetFrameLevel((parent:GetFrameLevel() or 1) + 6)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    Theme.Fill(button, "panel")
    Theme.Border(button, "accentLine", 1)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("LEFT", 4, 0)
    icon:SetTexture(Theme.LOGO_TEXTURE)

    local lbl = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    lbl:SetText("OneGear")
    Theme.ColorText(lbl, "text")

    button:SetScript("OnEnter", function(self)
        self._ogFill:SetVertexColor(Theme.Color("panelAlt"))
        Theme.SetBorderColor(self, "accent")
        lbl:SetTextColor(Theme.Color("accent"))

        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("OneGear v" .. OG.VERSION, 0.90, 0.73, 0.40)
            local vis = Engine.GetVisibleScales()
            local names = {}
            for _, s in ipairs(vis) do table.insert(names, s.label) end
            GameTooltip:AddLine("Active: " .. (#names > 0 and table.concat(names, ", ") or "Default"), 0.85, 0.88, 0.95, true)
            GameTooltip:AddLine("Left-click: Open OneGear", 0.42, 0.85, 0.60)
            GameTooltip:AddLine("Right-click: Stat Weight Builder", 0.42, 0.85, 0.60)
            GameTooltip:Show()
        end
    end)

    button:SetScript("OnLeave", function(self)
        self._ogFill:SetVertexColor(Theme.Color("panel"))
        Theme.SetBorderColor(self, "accentLine")
        lbl:SetTextColor(Theme.Color("text"))
        if GameTooltip then GameTooltip:Hide() end
    end)

    button:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            if OG.UI and OG.UI.OpenTab then OG.UI.OpenTab(2) end
        else
            if OG.UI and OG.UI.ToggleOptions then OG.UI.ToggleOptions() end
        end
    end)
end

function CharacterButton.Initialize()
    if initialized then return end
    initialized = true

    createButton()
    CharacterButton.UpdatePosition()

    local function onShow()
        CharacterButton.UpdatePosition()
        if C_Timer and C_Timer.After then
            C_Timer.After(0, CharacterButton.UpdatePosition)
        end
    end

    if _G.PaperDollFrame and _G.PaperDollFrame.HookScript then
        _G.PaperDollFrame:HookScript("OnShow", onShow)
    end
    if _G.PaperDollItemsFrame and _G.PaperDollItemsFrame.HookScript then
        _G.PaperDollItemsFrame:HookScript("OnShow", onShow)
    end
end
