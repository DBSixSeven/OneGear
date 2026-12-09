---@type string, OneGearAddon
local _, OG = ...
local Compat = OG.Compat
local L = OG.L

local tonumber = tonumber
local tostring = tostring
local type = type
local pcall = pcall
local string_format = string.format

local VersionCheck = {}
OG.VersionCheck = VersionCheck

local ADDON_PREFIX = "OneGear"
local THROTTLE_SECONDS = 60
local VALID_ECHO_CHANNELS = {
    GUILD = true,
    PARTY = true,
    RAID = true,
    INSTANCE_CHAT = true,
}

local initialized = false
local notifiedThisSession = false
local groupBroadcastPending = false
local lastSentByChannel = {}

local function parseSemVer(str)
    if type(str) ~= "string" then return nil end
    local maj, min, pat = str:match("^(%d+)%.(%d+)%.?(%d*)$")
    if not maj or not min then return nil end
    return tonumber(maj), tonumber(min), tonumber(pat) or 0
end

---@param remoteVer string
---@param localVer string
---@return boolean
function VersionCheck.IsNewerVersion(remoteVer, localVer)
    local r1, r2, r3 = parseSemVer(remoteVer)
    local l1, l2, l3 = parseSemVer(localVer)
    if not r1 or not l1 then return false end
    if r1 ~= l1 then return r1 > l1 end
    if r2 ~= l2 then return r2 > l2 end
    return r3 > l3
end

local function isOwnSender(sender)
    if type(sender) ~= "string" or sender == "" then return false end
    local playerName = Compat.SafeText(UnitName and UnitName("player"))
    if not playerName then return false end
    local shortSender = sender:match("^([^%-]+)") or sender
    return shortSender == playerName
end

local function notifyIfOutdated(remoteVer)
    if notifiedThisSession then return end
    if not VersionCheck.IsNewerVersion(remoteVer, OG.VERSION) then return end
    notifiedThisSession = true
    print(string_format(
        "|cff66ccffOneGear:|r " .. L["A newer version (|cff33ff66v%s|r) is available! You are running v%s — update on CurseForge or GitHub."],
        remoteVer, OG.VERSION
    ))
end

local function registerPrefix()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, ADDON_PREFIX)
    elseif RegisterAddonMessagePrefix then
        pcall(RegisterAddonMessagePrefix, ADDON_PREFIX)
    end
end

local function sendToChannel(channel)
    if not channel or channel == "" then return end
    local now = GetTime and GetTime() or 0
    local last = lastSentByChannel[channel] or 0
    if now > 0 and (now - last) < THROTTLE_SECONDS then
        return
    end
    lastSentByChannel[channel] = now

    local payload = "V:" .. tostring(OG.VERSION)
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        pcall(C_ChatInfo.SendAddonMessage, ADDON_PREFIX, payload, channel)
    elseif SendAddonMessage then
        pcall(SendAddonMessage, ADDON_PREFIX, payload, channel)
    end
end

local function getActiveGroupChannel()
    if IsInGroup then
        if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
            return "INSTANCE_CHAT"
        end
    end
    if IsInRaid and IsInRaid() then
        return "RAID"
    end
    if IsInGroup and IsInGroup() then
        return "PARTY"
    end
    return nil
end

function VersionCheck.Broadcast()
    if IsInGuild and IsInGuild() then
        sendToChannel("GUILD")
    end
    local grp = getActiveGroupChannel()
    if grp then
        sendToChannel(grp)
    end
end

---@return table
function VersionCheck.GetStatus()
    local db = _G.OneGearDB
    return {
        initialized = initialized,
        notifiedThisSession = notifiedThisSession,
        latestSeenVersion = db and db.latestSeenVersion or nil,
        currentVersion = OG.VERSION,
    }
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
    if event == "CHAT_MSG_ADDON" then
        local prefix = Compat.SafeText(arg1)
        if prefix ~= ADDON_PREFIX then return end
        local msg = Compat.SafeText(arg2)
        if not msg then return end
        local sender = Compat.SafeText(arg4)
        if sender and isOwnSender(sender) then return end

        local remoteVer = msg:match("^V:(%d+%.%d+%.?%d*)$")
        if not remoteVer then return end

        if VersionCheck.IsNewerVersion(remoteVer, OG.VERSION) then
            local db = _G.OneGearDB
            if db and (not db.latestSeenVersion or VersionCheck.IsNewerVersion(remoteVer, db.latestSeenVersion)) then
                db.latestSeenVersion = remoteVer
            end
            notifyIfOutdated(remoteVer)
        elseif VersionCheck.IsNewerVersion(OG.VERSION, remoteVer) then
            local channel = Compat.SafeText(arg3)
            if channel and VALID_ECHO_CHANNELS[channel] then
                sendToChannel(channel)
            end
        end
    elseif event == "GROUP_ROSTER_UPDATE" then
        local grp = getActiveGroupChannel()
        if grp and not groupBroadcastPending then
            if C_Timer and C_Timer.After then
                groupBroadcastPending = true
                C_Timer.After(2, function()
                    groupBroadcastPending = false
                    local ch = getActiveGroupChannel()
                    if ch then sendToChannel(ch) end
                end)
            else
                sendToChannel(grp)
            end
        end
    end
end)

function VersionCheck.Initialize()
    if initialized then return end
    initialized = true

    registerPrefix()
    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")

    local db = _G.OneGearDB
    if db and db.latestSeenVersion then
        if VersionCheck.IsNewerVersion(db.latestSeenVersion, OG.VERSION) then
            local seen = db.latestSeenVersion
            if C_Timer and C_Timer.After then
                C_Timer.After(2, function() notifyIfOutdated(seen) end)
            else
                notifyIfOutdated(seen)
            end
        else
            db.latestSeenVersion = nil
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(3, VersionCheck.Broadcast)
    else
        VersionCheck.Broadcast()
    end
end
