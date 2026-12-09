---@type string, OneGearAddon
local _, OG = ...

local rawset = rawset
local setmetatable = setmetatable

OG.LOCALE = (GetLocale and GetLocale()) or "enUS"

---@type table<string, string>
local L = setmetatable({}, {
    __index = function(t, k)
        if k == nil then return "" end
        rawset(t, k, k)
        return k
    end,
})

OG.L = L
