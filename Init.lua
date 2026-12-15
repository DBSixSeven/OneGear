---@type string, OneGearAddon
local ADDON_NAME, OG = ...
local Compat = OG.Compat
local Engine = OG.Engine
local Tooltip = OG.Tooltip
local UpgradeArrows = OG.UpgradeArrows
local VersionCheck = OG.VersionCheck
local UI = OG.UI
local CharacterButton = OG.CharacterButton
local MinimapButton = OG.MinimapButton
local BlizzardSettings = OG.BlizzardSettings

local pairs = pairs
local type = type
local select = select
local tonumber = tonumber
local pcall = pcall
local string_format = string.format

local DEFAULTS_DB = {
    version = OG.VERSION,
    settings = Engine.DEFAULT_SETTINGS,
    customScales = {},
    userOverrides = {},
}

local function ensureDefaults(tbl, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(tbl[k]) ~= "table" then
                tbl[k] = {}
            end
            ensureDefaults(tbl[k], v)
        elseif tbl[k] == nil then
            tbl[k] = v
        end
    end
end

local lastBand = nil

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
f:RegisterEvent("PLAYER_LEVEL_UP")
pcall(f.RegisterEvent, f, "CHARACTER_POINTS_CHANGED")
pcall(f.RegisterEvent, f, "PLAYER_SPECIALIZATION_CHANGED")
pcall(f.RegisterEvent, f, "TRAIT_CONFIG_UPDATED")
pcall(f.RegisterEvent, f, "ACTIVE_TALENT_GROUP_CHANGED")
pcall(f.RegisterEvent, f, "PLAYER_TALENT_UPDATE")

f:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        self:UnregisterEvent("ADDON_LOADED")
        _G.OneGearDB = _G.OneGearDB or {}
        _G.OneGearCharDB = _G.OneGearCharDB or {}
        local prevVersion = _G.OneGearDB.version
        ensureDefaults(_G.OneGearDB, DEFAULTS_DB)
        if not prevVersion or prevVersion == "0.0.1" or prevVersion == "0.1.0" or prevVersion == "0.1.1" then
            _G.OneGearDB.settings.showDowngrades = false
            _G.OneGearDB.settings.compactHeader = true
            _G.OneGearDB.settings.showScoreSummary = false
        end
        _G.OneGearDB.version = OG.VERSION

        if type(_G.OneGearCharDB.visibleScales) ~= "table" then
            _G.OneGearCharDB.visibleScales = {}
        end
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        local classFile = select(1, Compat.GetPlayerClass())
        if not _G.OneGearCharDB.initialized then
            _G.OneGearCharDB.initialized = true
            local defaultSpec = Compat.DetectDefaultSpecKey(classFile)
            local defKey = classFile .. ":" .. defaultSpec
            _G.OneGearCharDB.visibleScales[defKey] = true
            if Engine.SyncToActiveSpec then
                Engine.SyncToActiveSpec()
            end
        elseif Engine.SyncToActiveSpec then
            Engine.SyncToActiveSpec()
        end

        lastBand = Engine.GetBand()
        Tooltip.Initialize()
        if UpgradeArrows and UpgradeArrows.Initialize then
            UpgradeArrows.Initialize()
        end
        if VersionCheck and VersionCheck.Initialize then
            VersionCheck.Initialize()
        end
        if CharacterButton and CharacterButton.Initialize then
            CharacterButton.Initialize()
        end
        if MinimapButton and MinimapButton.Initialize then
            MinimapButton.Initialize()
        end
        if BlizzardSettings and BlizzardSettings.Initialize then
            BlizzardSettings.Initialize()
        end
        UI.RegisterSlashCommands()

        local vis = Engine.GetVisibleScales()
        local activeName = vis[1] and vis[1].label or "Default"
        print(string_format("|cff66ccffOneGear v%s|r loaded (%s, %s). Type |cffffffff/og|r for options.",
            OG.VERSION, Compat.FLAVOR, activeName))
    elseif event == "PLAYER_SPECIALIZATION_CHANGED" or event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
        if event ~= "PLAYER_SPECIALIZATION_CHANGED" or arg1 == nil or arg1 == "player" then
            local switched = Engine.SyncToActiveSpec and Engine.SyncToActiveSpec()
            if not switched then
                Engine.InvalidateCache()
            elseif UI and UI.RefreshShown then
                UI.RefreshShown()
            end
        end
    elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "CHARACTER_POINTS_CHANGED" or event == "TRAIT_CONFIG_UPDATED" then
        Engine.InvalidateCache()
    elseif event == "PLAYER_LEVEL_UP" then
        -- PLAYER_LEVEL_UP passes the new level in arg1 before UnitLevel("player") updates
        local newBand = Engine.GetBand(tonumber(arg1))
        if newBand ~= lastBand then
            lastBand = newBand
            Engine.InvalidateCache()
            print(string_format("|cff66ccffOneGear:|r Switched weights to %s band.", Engine.GetBandLabel(newBand)))
        else
            Engine.InvalidateCache()
        end
    end
end)
