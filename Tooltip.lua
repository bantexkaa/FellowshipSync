-- FellowshipSync: your own game tooltip lines.
-- Off by default. Players pick which lines show, in which order, and how they look
-- (Options > Tooltip). Any stat from the stat registry can be added as a line.

local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Tooltip = FS.Tooltip

local function IsSecret(v) return FS.IsSecret and FS.IsSecret(v) end

-- Built-in lines. Each returns label, value, value colour (hex) or nil to skip the line.
-- ctx = { rec = network record or nil, person = People record or nil }
Tooltip.LINES = {
    { id = "gs", label = "GearScore", on = true, get = function(ctx)
        local r = ctx.rec
        if not r or (tonumber(r.gs) or 0) <= 0 then return end
        return "GearScore", string.format("%s  (%.1f iLvl)", FS.W.Num(r.gs), tonumber(r.ilvl) or 0), "a335ee"
    end },
    { id = "kills", label = "Kills", on = true, get = function(ctx)
        if ctx.rec then return "Kills", FS.W.Num(FS:GetValue(ctx.rec, "kills", "all")), "ffffff" end
    end },
    { id = "deaths", label = "Deaths", on = true, get = function(ctx)
        if ctx.rec then return "Deaths", FS.W.Num(FS:GetValue(ctx.rec, "deaths", "all")), "ffffff" end
    end },
    { id = "nemesis", label = "Nemesis (what kills them most)", on = false, get = function(ctx)
        local best, n = nil, 0
        for name, count in pairs(ctx.rec and ctx.rec.killers or {}) do
            if (tonumber(count) or 0) > n then best, n = name, tonumber(count) end
        end
        if best then return "Nemesis", string.format("%s (%d)", best, n), "ff6666" end
    end },
    { id = "award", label = "Guild award", on = false, get = function(ctx)
        if not ctx.rec or not (FS.Officer and FS.Officer.AwardsFor) then return end
        local award = FS.Officer:AwardsFor(ctx.rec.fullName)[1]
        if award then return "Award", tostring(award.title), "ffd100" end
    end },
    { id = "titles", label = "Titles", on = false, get = function(ctx)
        if not ctx.rec or not (FS.Progress and FS.Progress.TitlesFor) then return end
        local titles = FS.Progress:TitlesFor(ctx.rec.fullName)
        if #titles == 0 then return end
        local max = tonumber(Tooltip:Settings().maxTitles) or 2
        local text
        if max > 0 and #titles > max then
            local shown = {}
            for i = 1, max do shown[i] = titles[i] end
            text = table.concat(shown, ", ") .. string.format(" +%d", #titles - max)
        else
            text = table.concat(titles, ", ")
        end
        return #titles == 1 and "Title" or "Titles", text, "ff99d9"
    end },
    { id = "legacy", label = "Legacy / achievement points", on = false, points = true, get = function(ctx)
        if ctx.rec and (tonumber(ctx.rec.legacy) or 0) > 0 then
            return FS.POINTS.long, FS.W.Num(ctx.rec.legacy), "00e6ff"
        end
    end },
    { id = "player", label = "Player (account name)", on = false, get = function(ctx)
        if ctx.rec and ctx.rec.owner then return "Player", tostring(ctx.rec.owner), "cccccc" end
    end },
    { id = "updated", label = "Last synced", on = false, get = function(ctx)
        if ctx.rec and ctx.rec.lastUpdate then return "Synced", FS.W.Plain(FS.W.Ago(ctx.rec.lastUpdate)), "999999" end
    end },
    { id = "met", label = "People I've Met: how often and where", on = false, get = function(ctx)
        local p = ctx.person
        if not p or (p.met or 0) < 2 and not (FS.People.Interacted and FS.People.Interacted(p)) and not p.ink then return end
        local text = string.format("%d times, first %s", p.met or 1, FS.W.Plain(FS.W.Ago(p.first)))
        if p.firstZone then text = text .. " in " .. p.firstZone end
        return "Met", text, "bfd9ff"
    end },
    { id = "note", label = "People I've Met: your note", on = false, get = function(ctx)
        if ctx.person and ctx.person.note then return "Note", "\"" .. ctx.person.note .. "\"", "99ff99" end
    end },
}
Tooltip.BY_ID = {}
for _, l in ipairs(Tooltip.LINES) do Tooltip.BY_ID[l.id] = l end

---------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------

function Tooltip:Settings()
    local p = FS.db.profile
    p.tooltip = p.tooltip or {}
    return p.tooltip
end

-- A stat line is "stat:<key>"; built-ins use their id.
function Tooltip:Known(id)
    if self.BY_ID[id] then return not self.BY_ID[id].points or FS.HAS_POINTS end
    local key = type(id) == "string" and id:match("^stat:(.+)$")
    return key ~= nil and FS.STATS[key] ~= nil
end

-- The order the player chose, cleaned up: unknown ids dropped, new built-ins appended.
function Tooltip:Order()
    local set = self:Settings()
    local out, seen = {}, {}
    for _, id in ipairs(type(set.order) == "table" and set.order or {}) do
        if not seen[id] and self:Known(id) then table.insert(out, id); seen[id] = true end
    end
    for _, l in ipairs(self.LINES) do
        if not seen[l.id] and self:Known(l.id) then table.insert(out, l.id); seen[l.id] = true end
    end
    set.order = out
    return out
end

function Tooltip:IsOn(id)
    local on = self:Settings().on
    if type(on) == "table" and on[id] ~= nil then return on[id] and true or false end
    local l = self.BY_ID[id]
    if l then return l.on end
    return true -- stat lines are on when added
end

function Tooltip:SetOn(id, value)
    local set = self:Settings()
    set.on = type(set.on) == "table" and set.on or {}
    set.on[id] = value and true or false
end

function Tooltip:Move(id, delta)
    local order = self:Order()
    for i, v in ipairs(order) do
        if v == id then
            local j = i + delta
            if j >= 1 and j <= #order then order[i], order[j] = order[j], order[i] end
            return
        end
    end
end

function Tooltip:AddStat(key)
    if not FS.STATS[key] then return end
    local id = "stat:" .. key
    local order = self:Order()
    for _, v in ipairs(order) do if v == id then self:SetOn(id, true) return end end
    table.insert(order, id)
    self:SetOn(id, true)
end

function Tooltip:Remove(id)
    if self.BY_ID[id] then self:SetOn(id, false) return end
    local order = self:Order()
    for i, v in ipairs(order) do if v == id then table.remove(order, i) break end end
    local on = self:Settings().on
    if type(on) == "table" then on[id] = nil end
end

function Tooltip:Label(id)
    local l = self.BY_ID[id]
    if l then return l.label end
    local def = FS.STATS[id:match("^stat:(.+)$") or ""]
    return def and def.label or id
end

---------------------------------------------------------------------------
-- Building the lines
---------------------------------------------------------------------------

-- Returns { {label, value, hex}, ... } for a record and/or People entry.
function Tooltip:Lines(rec, person)
    local ctx, out = { rec = rec, person = person }, {}
    for _, id in ipairs(self:Order()) do
        if self:IsOn(id) then
            local label, value, hex
            local l = self.BY_ID[id]
            if l then
                local ok, a, b, c = pcall(l.get, ctx)
                if ok then label, value, hex = a, b, c end
            elseif rec then
                local key = id:match("^stat:(.+)$")
                local def = FS.STATS[key]
                local ok, v = pcall(FS.GetValue, FS, rec, key, "all")
                if def and ok and (tonumber(v) or 0) ~= 0 then
                    label, value, hex = def.label, FS.W.Plain(FS.W.FormatStat(key, v)), "ffffff"
                end
            end
            if label and value then table.insert(out, { FS.W.T(label), value, hex or "ffffff" }) end
        end
    end
    return out
end

local function HexRGB(hex)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

-- Writes lines into a tooltip (or any object with AddLine/AddDoubleLine).
function Tooltip:Write(tt, lines)
    local set = self:Settings()
    if set.spacer ~= false then tt:AddLine(" ") end
    if set.header ~= false then tt:AddLine("|cffffd100Fellowship|rSync", 1, 1, 1) end
    local lr, lg, lb = 0.7, 0.7, 0.7
    for _, line in ipairs(lines) do
        local vr, vg, vb = HexRGB(line[3])
        if set.layout == "inline" then
            tt:AddLine(string.format("|cffb3b3b3%s:|r |cff%s%s|r", line[1], line[3], line[2]), 1, 1, 1, true)
        else
            tt:AddDoubleLine(line[1], line[2], lr, lg, lb, vr, vg, vb)
        end
    end
end

-- Preview text for the options page, with colour codes.
function Tooltip:PreviewText(rec, person)
    local set = self:Settings()
    local lines = self:Lines(rec, person)
    if #lines == 0 then return "|cff999999" .. FS.W.T("(No lines to show for this player.)") .. "|r" end
    local out = {}
    if set.header ~= false then table.insert(out, "|cffffd100Fellowship|r|cffffffffSync|r") end
    for _, line in ipairs(lines) do
        if set.layout == "inline" then
            table.insert(out, string.format("|cffb3b3b3%s:|r |cff%s%s|r", line[1], line[3], line[2]))
        else
            table.insert(out, string.format("|cffb3b3b3%s|r   |cff%s%s|r", line[1], line[3], line[2]))
        end
    end
    return table.concat(out, "\n")
end

-- A record to preview with: the first synced player, else a made-up one.
function Tooltip:SampleRecord()
    for _, r in pairs(FS.db.global.characters) do
        if type(r) == "table" and not r.isMyChar and not r.isMock and (tonumber(r.gs) or 0) > 0 then return r end
    end
    return { fullName = "Example-PvE", owner = "Example", gs = 1284, ilvl = 62.1, kills = 2511, deaths = 14,
             legacy = 18, killers = { Hogger = 3 }, lastUpdate = time() - 7200, stats = {} }
end

---------------------------------------------------------------------------
-- Game tooltip hook
---------------------------------------------------------------------------

function Tooltip:AddUnit(tt, resize)
    if not FS.db or not tt or not tt.GetUnit then return end
    local set = self:Settings()
    if not set.enabled then return end
    if set.combat ~= true and InCombatLockdown and InCombatLockdown() then return end
    local ok, _, unit = pcall(tt.GetUnit, tt)
    if not ok or not unit or IsSecret(unit) then return end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or IsSecret(isPlayer) or not isPlayer then return end
    local okMe, isMe = pcall(UnitIsUnit, unit, "player")
    if okMe and not IsSecret(isMe) and isMe then return end

    local key = FS.Fellowship and FS.Fellowship.MemberKey and FS.Fellowship:MemberKey(unit)
    local rec = key and FS.db.global.characters[key]
    if rec and (rec.isMock or rec.isMyChar) then rec = nil end
    if set.who == "guild" then
        -- their guild as the game shows it, or as they last synced it when the game hides it
        local okG, guild = pcall(GetGuildInfo, unit)
        if not okG or IsSecret(guild) then guild = rec and rec.guildName end
        local myGuild = FS:MyGuildName()
        if not myGuild or guild ~= myGuild then return end
    end
    local person
    if FS.People and FS.People.UnitKey then
        local pk = FS.People:UnitKey(unit)
        person = pk and FS.People:Data()[pk] or nil
    end
    if not rec and not person then return end
    local lines = self:Lines(rec, person)
    if #lines == 0 then return end
    self:Write(tt, lines)
    if resize then tt:Show() end -- older tooltips need a resize; the modern tooltip lays itself out
end

function Tooltip:Enable()
    if self.hooked then return end
    self.hooked = true
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tt)
            if tt == GameTooltip then Tooltip:AddUnit(tt) end
        end)
    elseif GameTooltip and GameTooltip.HookScript and (not GameTooltip.HasScript or GameTooltip:HasScript("OnTooltipSetUnit")) then
        GameTooltip:HookScript("OnTooltipSetUnit", function(tt) Tooltip:AddUnit(tt, true) end)
    end
end
