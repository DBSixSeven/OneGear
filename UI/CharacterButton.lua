---@type string, OneGearAddon
local _, OG = ...
local Engine = OG.Engine
local Theme = OG.Theme
local L = OG.L

local ipairs = ipairs
local type = type
local math_max = math.max
local table_insert = table.insert
local table_concat = table.concat
local hooksecurefunc = hooksecurefunc

local CharacterButton = {}
OG.CharacterButton = CharacterButton

local button = nil
local initialized = false
local daylightCharHooked = false

local function getDaylightFooterSetsButton()
    local DUI = _G.DaylightUI
    local charNS = DUI and DUI.Char
    if not (charNS and charNS.Slots and charNS.Slots.lent == true) then
        return nil
    end
    local win = charNS.window or _G.DaylightUICharacter
    local page = win and win.pages and win.pages.character
    local foot = page and page.foot
    if foot and foot.sets then
        return foot.sets
    end
    return nil
end

function CharacterButton.UpdatePosition()
    if not button then return end
    local cfg = Engine.GetConfig()
    local pos = cfg.charButtonPosition or "auto"

    if pos == "hidden" then
        button:Hide()
        return
    end

    local duiSets = getDaylightFooterSetsButton()
    local side = pos
    if side == "auto" then
        if duiSets then
            side = "right"
        else
            local pawnBtn = _G.PawnUI_InventoryPawnButton
            if pawnBtn and pawnBtn.IsShown and pawnBtn:IsShown() then
                side = "left"
            else
                side = "right"
            end
        end
    end

    local parent = button:GetParent()
    if not parent then return end
    button:ClearAllPoints()
    if duiSets and side == "right" then
        button:SetSize(84, 24)
        button:SetFrameLevel(math_max((duiSets:GetFrameLevel() or 1) + 2, (parent:GetFrameLevel() or 1) + 6))
        button:SetPoint("RIGHT", duiSets, "LEFT", -10, 0)
    else
        button:SetSize(84, 22)
        button:SetFrameLevel((parent:GetFrameLevel() or 1) + 6)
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
            for _, s in ipairs(vis) do table_insert(names, s.label) end
            GameTooltip:AddLine(L["Active: "] .. (#names > 0 and table_concat(names, ", ") or L["Default"]), 0.85, 0.88, 0.95, true)
            GameTooltip:AddLine(L["Left-click: Open OneGear"], 0.42, 0.85, 0.60)
            GameTooltip:AddLine(L["Right-click: Stat Weight Builder"], 0.42, 0.85, 0.60)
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

local function schedulePositionUpdate()
    CharacterButton.UpdatePosition()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, CharacterButton.UpdatePosition)
    end
end

local function hookDaylightCharacter()
    if daylightCharHooked then return end
    local DUI = _G.DaylightUI
    local charNS = DUI and DUI.Char
    if not charNS then return end

    local hookedAny = false
    if charNS.Slots then
        if type(charNS.Slots.Lend) == "function" then
            hooksecurefunc(charNS.Slots, "Lend", schedulePositionUpdate)
            hookedAny = true
        end
        if type(charNS.Slots.Return) == "function" then
            hooksecurefunc(charNS.Slots, "Return", schedulePositionUpdate)
            hookedAny = true
        end
    end
    if charNS.CharacterPage and type(charNS.CharacterPage.Place) == "function" then
        hooksecurefunc(charNS.CharacterPage, "Place", schedulePositionUpdate)
        hookedAny = true
    end
    if hookedAny then
        daylightCharHooked = true
    end
end

function CharacterButton.Initialize()
    if initialized then return end
    initialized = true

    createButton()
    CharacterButton.UpdatePosition()

    if _G.PaperDollFrame and _G.PaperDollFrame.HookScript then
        _G.PaperDollFrame:HookScript("OnShow", schedulePositionUpdate)
    end
    if _G.PaperDollItemsFrame and _G.PaperDollItemsFrame.HookScript then
        _G.PaperDollItemsFrame:HookScript("OnShow", schedulePositionUpdate)
    end

    hookDaylightCharacter()
    if not daylightCharHooked and C_Timer and C_Timer.After then
        C_Timer.After(0.5, function()
            hookDaylightCharacter()
            CharacterButton.UpdatePosition()
        end)
    end
end
