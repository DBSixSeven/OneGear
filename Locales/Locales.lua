local _, OG = ...

OG.LOCALE = (GetLocale and GetLocale()) or "enUS"

local L = setmetatable({}, {
    __index = function(t, k)
        if k == nil then return "" end
        rawset(t, k, k)
        return k
    end,
})

OG.L = L
