---@type string, OneGearAddon
local _, OG = ...
local Compat = OG.Compat
local L = OG.L

local pairs = pairs
local ipairs = ipairs
local tonumber = tonumber
local type = type
local math_max = math.max
local math_min = math.min
local string_format = string.format
local table_insert = table.insert

local Heuristics = {}
OG.Heuristics = Heuristics

local BAND_SWING_DPS = {
    lvl_1_19  = 30,
    lvl_20_39 = 65,
    lvl_40_49 = 115,
    lvl_50_59 = 165,
    max       = 220,
}

-- Shared immutable fast-path results (callers must never mutate these tables)
local EMPTY_EFFECT_RESULT = {
    totalScore = 0,
    breakdown = {},
    hasUnparsed = false,
    sourceTag = nil,
}

local EMPTY_SET_DELTA = {
    netScore = 0,
    gained = 0,
    lost = 0,
    notes = {},
}

---@param stats table<string, number>?
---@param weights table<string, number>?
---@return number
function Heuristics.ScoreStats(stats, weights)
    if not stats or not weights then return 0 end
    local total = 0
    for statKey, val in pairs(stats) do
        local w = weights[statKey]
        if w and w ~= 0 and type(val) == "number" then
            total = total + (val * w)
        end
    end
    return total
end

local function getProcDpsWeight(scale)
    local w = scale.weights
    if w.ProcDps then return w.ProcDps end
    if scale.role == "HEALER" then return 0.25 end
    if scale.role == "TANK" then return 1.8 end
    if w.SpellDamage and w.SpellDamage >= 0.8 then return w.SpellDamage * 2.2 end
    if w.Ap and w.Ap > 0 then return w.Ap * 6.5 end
    if w.Strength and w.Strength > 0 then return w.Strength * 3.0 end
    if w.Agility and w.Agility > 0 then return w.Agility * 2.8 end
    return 2.0
end

local function getProcHpsWeight(scale)
    local w = scale.weights
    if w.ProcHps then return w.ProcHps end
    if scale.role == "HEALER" then return (w.Healing or 1.0) * 2.5 end
    if scale.role == "TANK" then return 1.2 end
    return 0.15
end

local function estimateExtraAttackScore(pct, scale)
    if not pct or pct <= 0 then return 0 end
    local w = scale.weights
    local meleeW = w.MeleeDps or 0
    if meleeW <= 0 then
        if scale.role == "MELEE" then meleeW = 4.5
        elseif scale.role == "TANK" then meleeW = 1.5
        else return 0 end
    end
    -- Estimate effective base weapon+AP melee DPS contribution for an extra swing across leveling brackets
    local estSwingDps = BAND_SWING_DPS[scale.band] or 90
    -- Normalize against typical MeleeDps weight (~4.5) so dual-wield Rogues (15) don't inflate 3x
    local roleFactor = (scale.role == "MELEE" or scale.role == "TANK") and 1.0 or 0.1
    local procDpsW = getProcDpsWeight(scale)
    return pct * estSwingDps * roleFactor * (procDpsW * 0.65 + meleeW * 0.12)
end

local function resolveOverrideEntry(override, scale)
    if not override then return nil end
    local specLookup = scale.class .. ":" .. scale.key
    if override.perSpec and override.perSpec[specLookup] then
        return override.perSpec[specLookup]
    end
    if override.perRole then
        if override.perRole[scale.role] then
            return override.perRole[scale.role]
        end
        if override.perRole.DEFAULT then
            return override.perRole.DEFAULT
        end
    end
    return override
end

local function scoreSingleEffect(eff, scale, config, parsed)
    local w = scale.weights
    local burstMult = config.burstMultiplier or 1.25
    local defaultPPM = config.defaultPPM or 1.5
    local condUptime = config.conditionalUptime or 0.15
    local procDpsW = getProcDpsWeight(scale)
    local procHpsW = getProcHpsWeight(scale)

    local kind = eff.kind

    if kind == "use_stat" then
        local dur = eff.duration or 15
        local cd = math_max(1, eff.cooldown or 120)
        local uptime = math_min(1, dur / cd)
        local raw = Heuristics.ScoreStats(eff.stats, w)
        local score = raw * uptime * burstMult
        local note = string_format("Use buff %ds/%ds x%.2f -> +%.1f", dur, cd, burstMult, score)
        return score, note
    elseif kind == "use_damage" then
        local cd = math_max(1, eff.cooldown or 120)
        local avg = ((eff.damageMin or 0) + (eff.damageMax or eff.damageMin or 0)) / 2
        local dps = avg / cd
        local score = dps * 1.15 * procDpsW
        return score, string_format("Use dmg %.0f/%ds (%.1f DPS) -> +%.1f", avg, cd, dps, score)
    elseif kind == "use_mana" then
        local cd = math_max(1, eff.cooldown or 120)
        local avg = ((eff.manaMin or 0) + (eff.manaMax or eff.manaMin or 0)) / 2
        local eqMp5 = (avg / cd) * 5
        local score = eqMp5 * (w.Mp5 or 0)
        return score, string_format("Use mana %.0f/%ds (~%.1f MP5) -> +%.1f", avg, cd, eqMp5, score)
    elseif kind == "use_heal" then
        local cd = math_max(1, eff.cooldown or 120)
        local avg = ((eff.healMin or 0) + (eff.healMax or eff.healMin or 0)) / 2
        local eqHp5 = (avg / cd) * 5
        local score = eqHp5 * math_max(w.Hp5 or 0, procHpsW * 0.2)
        return score, string_format("Use heal %.0f/%ds -> +%.1f", avg, cd, score)
    elseif kind == "use_absorb" then
        local cd = math_max(1, eff.cooldown or 120)
        local avg = eff.absorb or 0
        local eqHp5 = (avg / cd) * 5
        local score = eqHp5 * math_max((w.Hp5 or 0) * 1.2 + (w.Stamina or 0) * 0.1, procHpsW * 0.25)
        return score, string_format("Use absorb %.0f/%ds -> +%.1f", avg, cd, score)
    elseif kind == "proc_stat" then
        local dur = eff.duration or 10
        local ppm = (eff.ppm and eff.ppm > 0) and eff.ppm or defaultPPM
        if eff.procChance and not (eff.ppm and eff.ppm > 0) then
            local eventsPerMin = (scale.role == "CASTER" or scale.role == "HEALER") and 24 or 30
            ppm = math_max(0.3, math_min(6.0, eff.procChance * eventsPerMin))
        end
        local uptime = math_min(0.95, (dur * ppm) / 60)
        local stackMult = (eff.stacks and eff.stacks > 1) and (eff.stacks * 0.65) or 1.0
        local raw = Heuristics.ScoreStats(eff.stats, w)
        local score = raw * uptime * stackMult
        return score, string_format("Proc stat ~%.1f PPM (%.0f%% up) -> +%.1f", ppm, uptime * 100, score)
    elseif kind == "proc_extra_attack" then
        local pct = eff.procChance or 0.02
        local count = eff.extraAttack or 1
        local score = estimateExtraAttackScore(pct * count, scale)
        return score, string_format("Proc extra swing (~%.1f%%) -> +%.1f", pct * count * 100, score)
    elseif kind == "proc_damage" or kind == "proc_lifesteal" then
        local avgDmg = ((eff.damageMin or 0) + (eff.damageMax or eff.damageMin or 0)) / 2
        local ppm = (eff.ppm and eff.ppm > 0) and eff.ppm or defaultPPM
        if eff.procChance and not (eff.ppm and eff.ppm > 0) then
            local eventsPerMin = (scale.role == "CASTER") and 24 or 28
            ppm = math_max(0.3, math_min(8.0, eff.procChance * eventsPerMin))
        end
        local dps = avgDmg * (ppm / 60)
        local score = dps * procDpsW
        if kind == "proc_lifesteal" then
            local avgHeal = ((eff.healMin or 0) + (eff.healMax or eff.healMin or 0)) / 2
            score = score + (avgHeal * (ppm / 60)) * procHpsW
        end
        return score, string_format("Proc dmg ~%.0f @ %.1f PPM (%.1f DPS) -> +%.1f", avgDmg, ppm, dps, score)
    elseif kind == "proc_heal" then
        local avgHeal = ((eff.healMin or 0) + (eff.healMax or eff.healMin or 0)) / 2
        local ppm = (eff.ppm and eff.ppm > 0) and eff.ppm
            or (eff.procChance and math_max(0.3, math_min(6.0, eff.procChance * 22)) or defaultPPM)
        local hps = avgHeal * (ppm / 60)
        local score = hps * procHpsW
        return score, string_format("Proc heal ~%.0f @ %.1f PPM (%.1f HPS) -> +%.1f", avgHeal, ppm, hps, score)
    elseif kind == "proc_absorb" then
        local avgAbs = eff.absorb or 0
        local ppm = (eff.ppm and eff.ppm > 0) and eff.ppm
            or (eff.procChance and math_max(0.3, math_min(6.0, eff.procChance * 22)) or defaultPPM)
        local hps = avgAbs * (ppm / 60)
        local score = hps * procHpsW
        return score, string_format("Proc absorb ~%.0f @ %.1f PPM (%.1f HPS) -> +%.1f", avgAbs, ppm, hps, score)
    elseif kind == "proc_generic_stat" then
        local ilvl = (parsed and parsed.itemLevel) or 100
        local estStat = math_max(10, ilvl * 1.1)
        local primaryW = math_max(w.Strength or 0, w.Agility or 0, w.Intellect or 0, 1.0)
        local ppm = eff.lowChance and (defaultPPM * 0.7) or defaultPPM
        local uptime = math_min(0.60, ((eff.duration or 20) * ppm) / 60)
        local score = estStat * primaryW * uptime * 0.65
        return score, string_format("Proc combat buff (~%.0f%% up) -> +%.1f", uptime * 100, score)
    elseif kind == "proc_mana" then
        local avgMana = ((eff.manaMin or 0) + (eff.manaMax or eff.manaMin or 0)) / 2
        local ppm = (eff.ppm and eff.ppm > 0) and eff.ppm
            or (eff.procChance and math_max(0.3, math_min(6.0, eff.procChance * 22)) or defaultPPM)
        local eqMp5 = avgMana * (ppm / 12)
        local score = eqMp5 * (w.Mp5 or 0)
        return score, string_format("Proc mana ~%.0f @ %.1f PPM (~%.1f MP5) -> +%.1f", avgMana, ppm, eqMp5, score)
    elseif kind == "proc_thorns" then
        local avg = eff.thornsDmg or 0
        local hitsPerMin = (scale.role == "TANK") and 15 or 1.5
        local dps = avg * (eff.procChance or 1.0) * (hitsPerMin / 60)
        local score = dps * procDpsW
        return score, string_format("Thorns ~%.0f/hit (%.1f DPS) -> +%.1f", avg, dps, score)
    elseif kind == "conditional_stat" then
        local raw = Heuristics.ScoreStats(eff.stats, w)
        local score = raw * condUptime
        if score <= 0 then return 0, nil end
        return score, string_format("Zone/Type bonus (%.0f%% up) -> +%.1f", condUptime * 100, score)
    elseif kind == "equip_cost_reduction" then
        local amt = eff.amount or 0
        local spellName = eff.spell or "spell"
        local res = eff.resource or "mana"
        if res == "mana" then
            local manaSaved = eff.isPercent and (amt * 2.5) or amt
            local cadence = spellName:find("shapeshift") and 15 or 8
            local eqMp5 = (manaSaved / cadence) * 5
            local mp5W = math_max(w.Mp5 or 0, 0.25)
            local score = eqMp5 * mp5W
            local unit = eff.isPercent and "%" or " mana"
            return score, string_format("Cost -%.0f%s (%s) -> +%.1f", amt, unit, spellName, score)
        elseif res == "energy" then
            local roleMult = (scale.role == "MELEE") and 1.0 or 0.1
            local score = amt * 3.5 * roleMult
            return score, string_format("Cost -%.0f energy (%s) -> +%.1f", amt, spellName, score)
        elseif res == "rage" then
            local roleMult = (scale.role == "MELEE" or scale.role == "TANK") and 1.0 or 0.1
            local score = amt * 2.5 * roleMult
            return score, string_format("Cost -%.0f rage (%s) -> +%.1f", amt, spellName, score)
        end
    elseif kind == "equip_spell_bonus" then
        local amt = eff.amount or 0
        local sub = eff.subkind
        local spellName = eff.spell or "spell"
        if sub == "damage" then
            local roleMult = (scale.role == "HEALER") and 0.1 or 1.0
            local baseW = math_max(w.SpellDamage or 0, w.Ap or 0, 0.5)
            local score = (eff.isPercent and (amt * 2.5) or (amt * 0.35 * baseW)) * roleMult
            local unit = eff.isPercent and "%" or ""
            return score, string_format("Spell dmg +%.0f%s (%s) -> +%.1f", amt, unit, spellName, score)
        elseif sub == "healing" then
            local healW = (scale.role == "HEALER") and math_max(w.Healing or 0, 0.8) or 0.1
            local score = eff.isPercent and (amt * 2.0 * healW) or (amt * 0.35 * healW)
            local unit = eff.isPercent and "%" or ""
            return score, string_format("Spell heal +%.0f%s (%s) -> +%.1f", amt, unit, spellName, score)
        elseif sub == "crit" then
            local score = amt * 0.30 * math_max(w.CritRating or 0, 6.0)
            return score, string_format("Spell crit +%.1f%% (%s) -> +%.1f", amt, spellName, score)
        elseif sub == "ap" then
            local score = amt * 0.60 * math_max(w.Ap or 0, 0.3)
            return score, string_format("Spell AP +%.0f (%s) -> +%.1f", amt, spellName, score)
        elseif sub == "duration" then
            local score = amt * 1.5
            return score, string_format("Duration +%.1fs (%s) -> +%.1f", amt, spellName, score)
        end
    end

    return 0, nil
end

---@param parsed OneGearParsedItem
---@param scale OneGearScale
---@param config OneGearConfig
---@param userOverrides? table<number, table>
---@return table
function Heuristics.EvaluateEffects(parsed, scale, config, userOverrides)
    local itemID = parsed.itemID
    local userOv = itemID and userOverrides and userOverrides[itemID]
    local allowCurated = (not config) or (config.enableCuratedOverrides ~= false)
    local curatedOv = allowCurated and itemID and OG.Data and OG.Data.Overrides and OG.Data.Overrides[itemID] or nil
    local effects = parsed.effects
    local unparsed = parsed.unparsedEffects

    -- Zero-allocation fast path for plain stat gear with no overrides, effects, or unparsed lines
    if not userOv and not curatedOv
        and (not effects or #effects == 0)
        and (not unparsed or #unparsed == 0) then
        return EMPTY_EFFECT_RESULT
    end

    local total = 0
    local breakdown = {}
    local sourceTag = nil
    local skipHeuristics = false

    if userOv then
        local score = tonumber(userOv.score) or 0
        total = total + score
        sourceTag = L["Custom"]
        table_insert(breakdown, string_format(L["Custom override (%s) -> %+.1f"], userOv.note or "user", score))
        if userOv.replaceHeuristics ~= false then
            skipHeuristics = true
        end
    elseif curatedOv then
        local fp = curatedOv.fingerprint
        local isStale = Compat.IS_ENGLISH and fp and fp ~= "" and parsed.rawTextLower and parsed.rawTextLower ~= ""
            and not parsed.rawTextLower:find(fp:lower(), 1, true)
        if isStale then
            table_insert(breakdown, L["Curated override outdated (tooltip changed) -> using Est"])
            sourceTag = "Est*"
        else
            local roleEntry = resolveOverrideEntry(curatedOv, scale)
            local ovScore = 0
            if roleEntry then
                if roleEntry.bonusStats then
                    ovScore = ovScore + Heuristics.ScoreStats(roleEntry.bonusStats, scale.weights)
                end
                if roleEntry.procDps then
                    ovScore = ovScore + roleEntry.procDps * getProcDpsWeight(scale)
                end
                if roleEntry.procHps then
                    ovScore = ovScore + roleEntry.procHps * getProcHpsWeight(scale)
                end
                if roleEntry.extraAttackPct then
                    ovScore = ovScore + estimateExtraAttackScore(roleEntry.extraAttackPct, scale)
                end
                if roleEntry.bonusEP then
                    ovScore = ovScore + roleEntry.bonusEP
                end
                local note = roleEntry.note or curatedOv.note or curatedOv.name or "Curated"
                table_insert(breakdown, string_format("%s -> %+.1f", note, ovScore))
            end
            total = total + ovScore
            sourceTag = curatedOv.source or "Curated"
            if curatedOv.replaceHeuristics then
                skipHeuristics = true
            end
        end
    end

    if not skipHeuristics and effects then
        for _, eff in ipairs(effects) do
            local s, note = scoreSingleEffect(eff, scale, config, parsed)
            total = total + s
            if note and s ~= 0 then
                table_insert(breakdown, note)
            end
            if not sourceTag and not eff.isConditional then
                sourceTag = "Est"
            end
        end
        if not sourceTag and #breakdown > 0 then
            sourceTag = "Est"
        end
    end

    local hasUnparsed = (not skipHeuristics) and unparsed and (#unparsed > 0) or false
    return {
        totalScore = total,
        breakdown = breakdown,
        hasUnparsed = hasUnparsed,
        sourceTag = sourceTag,
    }
end

local function scoreSetBonusEntry(entry, scale, config)
    local score = Heuristics.ScoreStats(entry.parsedStats, scale.weights)
    for _, eff in ipairs(entry.parsedEffects or {}) do
        local es = scoreSingleEffect(eff, scale, config)
        score = score + es
    end
    return score
end

---Compute net set-bonus delta when equipping `parsed` in place of `replacedParsedList`.
---@param parsed OneGearParsedItem
---@param replacedParsedList OneGearParsedItem[]?
---@param scale OneGearScale
---@param config OneGearConfig
---@param equippedSetMap? table<string|number, number>
---@return table
function Heuristics.EvaluateSetDelta(parsed, replacedParsedList, scale, config, equippedSetMap)
    if config and config.enableSetBonuses == false then
        return EMPTY_SET_DELTA
    end

    local targetSet = parsed and (parsed.setName or parsed.setID)
    local hasAnyReplacedSet = false
    if replacedParsedList then
        for _, rep in ipairs(replacedParsedList) do
            if rep and (rep.setName or rep.setID) then
                hasAnyReplacedSet = true
                break
            end
        end
    end
    if not targetSet and not hasAnyReplacedSet then
        return EMPTY_SET_DELTA
    end

    local gained, lost = 0, 0
    local notes = {}
    local replacedSameSet = 0
    local lostSets = {}

    if hasAnyReplacedSet and replacedParsedList then
        for _, rep in ipairs(replacedParsedList) do
            if rep then
                local repSet = rep.setName or rep.setID
                if repSet then
                    if targetSet and repSet == targetSet then
                        replacedSameSet = replacedSameSet + 1
                    else
                        lostSets[repSet] = (lostSets[repSet] or 0) + 1
                    end
                end
            end
        end
    end

    -- Check if equipping `parsed` activates a new set threshold
    if targetSet and parsed.setBonuses and #parsed.setBonuses > 0 then
        local curEquipped = (equippedSetMap and equippedSetMap[targetSet]) or parsed.setEquippedCount or 0
        -- If this item isn't already one of the equipped pieces being inspected
        local newCount = curEquipped + 1 - replacedSameSet
        for _, bonus in ipairs(parsed.setBonuses) do
            if curEquipped < bonus.threshold and newCount >= bonus.threshold then
                local val = scoreSetBonusEntry(bonus, scale, config)
                if val ~= 0 then
                    gained = gained + val
                    table_insert(notes, string_format(L["(%d) Set gained -> +%.1f"], bonus.threshold, val))
                end
            end
        end
    end

    -- Check if replacing an equipped set item breaks an active threshold
    if hasAnyReplacedSet and replacedParsedList then
        for _, rep in ipairs(replacedParsedList) do
            local repSet = rep and (rep.setName or rep.setID)
            if repSet and repSet ~= targetSet and rep.setBonuses then
                local curEquipped = (equippedSetMap and equippedSetMap[repSet]) or rep.setEquippedCount or 0
                local afterCount = curEquipped - (lostSets[repSet] or 0)
                for _, bonus in ipairs(rep.setBonuses) do
                    if curEquipped >= bonus.threshold and afterCount < bonus.threshold then
                        local val = scoreSetBonusEntry(bonus, scale, config)
                        if val ~= 0 then
                            lost = lost + val
                            table_insert(notes, string_format(L["(%d) Set broken -> -%.1f"], bonus.threshold, val))
                        end
                    end
                end
            end
        end
    end

    return {
        netScore = gained - lost,
        gained = gained,
        lost = lost,
        notes = notes,
    }
end
