local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Meter = FS.Meter
local W = FS.W

---------------------------------------------------------------------------
-- Damage and healing done, where addons can't read the combat log (WoW: Forever and Retail).
-- The game keeps its own damage meter there (C_DamageMeter) with one session per fight, and lets
-- addons read it once the fight is over. After every fight we add what YOU did in it.
--   * Amounts are hidden ("secret") during combat, so an unfinished read is simply tried again.
--   * Only a session's growth since the last read counts, so nothing is counted twice, also not
--     after a /reload (the game keeps its sessions then, and so do we: db.char.meter).
--   * If the game offers "Total damage done" as a statistic, that number is used instead.
---------------------------------------------------------------------------

local TYPES = { damage = { "DamageDone", 0 }, healing = { "HealingDone", 2 } }
local RETRY, MAX_SESSIONS = 3, 300

local function TypeId(key)
    local e = Enum and Enum.DamageMeterType
    return type(e) == "table" and rawget(e, TYPES[key][1]) or TYPES[key][2]
end

local function Api()
    local api = C_DamageMeter
    return type(api) == "table" and type(rawget(api, "GetAvailableCombatSessions")) == "function"
        and type(rawget(api, "GetCombatSessionFromID")) == "function" and api or nil
end

function Meter:Data()
    local c = FS.db.char
    if type(c.meter) ~= "table" then c.meter = {} end
    if type(c.meter.counted) ~= "table" then c.meter.counted = {} end
    return c.meter
end

-- Is the game's own damage meter switched on? nil when it can't tell.
function Meter:SwitchedOn()
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    if type(get) ~= "function" then return nil end
    local ok, v = pcall(get, "damageMeterEnabled")
    if not ok or v == nil or FS.IsSecret(v) then return nil end
    return tostring(v) == "1"
end

-- What you did in one session: amount, or nil and "hidden" when the game won't say yet.
local function Mine(api, id, key)
    local ok, session = pcall(api.GetCombatSessionFromID, id, TypeId(key))
    if not ok or session == nil then return 0 end
    if FS.IsSecret(session) or type(session) ~= "table" then return nil, "hidden" end
    local list = session.combatSources
    if list == nil then return 0 end
    if FS.IsSecret(list) or type(list) ~= "table" then return nil, "hidden" end
    for _, source in ipairs(list) do
        if FS.IsSecret(source) or type(source) ~= "table" then return nil, "hidden" end
        local me = source.isLocalPlayer
        if FS.IsSecret(me) then return nil, "hidden" end
        if me then
            local amount = source.totalAmount
            if FS.IsSecret(amount) then return nil, "hidden" end
            return math.max(0, tonumber(amount) or 0)
        end
    end
    return 0
end

-- Reads every session that isn't finished yet. baseline: mark them as counted without adding.
-- Returns false when something was still hidden.
function Meter:Read(baseline)
    local api = Api()
    if not api or InCombatLockdown() then return false end
    local ok, sessions = pcall(api.GetAvailableCombatSessions)
    if not ok or FS.IsSecret(sessions) or type(sessions) ~= "table" then return false end
    local ids, newest = {}, 0
    for _, s in ipairs(sessions) do
        local id = type(s) == "table" and s.sessionID
        if id and not FS.IsSecret(id) and tonumber(id) then ids[#ids + 1] = id; newest = math.max(newest, id) end
    end
    local counted, complete, added = self:Data().counted, true, false
    for _, id in ipairs(ids) do
        local c = counted[id]
        if type(c) ~= "table" then c = {}; counted[id] = c end
        if not c.done then
            local all = true
            for key in pairs(TYPES) do
                local amount, why = Mine(api, id, key)
                if why then
                    all = false
                else
                    local before = tonumber(c[key]) or 0
                    local more = amount >= before and amount - before or amount -- lower: a new fight under an old number
                    c[key] = amount
                    if more > 0 and not baseline and not (FS.Tracker.hasStatistic and FS.Tracker.hasStatistic[key]) then
                        FS.Tracker:Add(key, more)
                        added = true
                    end
                end
            end
            if all and id < newest then c.done = true end -- only the newest fight can still grow
            if not all then complete = false end
        end
    end
    for id in pairs(counted) do if id < newest - MAX_SESSIONS then counted[id] = nil end end
    self.lastRead = time()
    if added then FS:QueueUIRefresh() end
    return complete
end

-- Something changed: read it as soon as the fight is over.
function Meter:Later(delay)
    self.dirty = true
    if self.timer then return end
    self.timer = FS:ScheduleTimer(function()
        self.timer = nil
        if not self.dirty or InCombatLockdown() then return end -- the end of the fight asks again
        if self:Read() then self.dirty = false else self:Later(RETRY) end
    end, delay or 1)
end

function Meter:Enable()
    if FS.Tracker.useCombatLog or not Api() then return false end
    local f = CreateFrame("Frame")
    if not pcall(f.RegisterEvent, f, "DAMAGE_METER_COMBAT_SESSION_UPDATED") then return false end
    pcall(f.RegisterEvent, f, "DAMAGE_METER_RESET")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_LOGOUT")
    f:SetScript("OnEvent", function(_, event, isLogin)
        if event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" then
            self.dirty = true
            if not InCombatLockdown() then self:Later() end
        elseif event == "DAMAGE_METER_RESET" then
            self:Data().counted = {}
        elseif event == "PLAYER_ENTERING_WORLD" then
            if isLogin then -- fights from before this login are not new
                self:Data().counted = {}
                self:Read(true)
            else
                self:Later(2)
            end
        elseif event == "PLAYER_LOGOUT" then
            if self.dirty then self:Read() end
        else
            self:Later(1)
        end
    end)
    self.frame = f
    self.active = true
    return true
end

-- Why damage and healing may be empty, for the leaderboards. nil when there is nothing to say.
function Meter:Hint()
    if not self.active or self:SwitchedOn() ~= false then return nil end
    return W.T("To track this, turn on the game's Damage Meter: Esc > Options, and search for Damage Meter.")
end

-- /fsync damage: where the numbers come from, for finding out what is wrong.
function Meter:Status()
    local st, api = FS.db.char.stats, Api()
    local lines = {}
    local function Add(...) lines[#lines + 1] = string.format(...) end
    Add("Damage done: %s. Healing done: %s.", W.Plain(W.Num(st.damage or 0)), W.Plain(W.Num(st.healing or 0)))
    if FS.Tracker.useCombatLog then Add("Source: the combat log.") return lines end
    for key in pairs(TYPES) do
        if FS.Tracker.hasStatistic and FS.Tracker.hasStatistic[key] then Add("The game's own statistic is used for %s.", key) end
    end
    if not api then Add("This game version has no damage meter for addons.") return lines end
    local ok, usable, why = pcall(api.IsDamageMeterAvailable or function() return true end)
    local on = self:SwitchedOn()
    Add("Source: the game's damage meter. Available: %s%s. Switched on: %s. Listening: %s.",
        ok and usable and "yes" or "no", ok and type(why) == "string" and not FS.IsSecret(why) and why ~= "" and (" (" .. why .. ")") or "",
        on == nil and "unknown" or (on and "yes" or "no"), self.active and "yes" or "no")
    local fine, sessions = pcall(api.GetAvailableCombatSessions)
    local n = fine and type(sessions) == "table" and not FS.IsSecret(sessions) and #sessions or 0
    Add("Fights in the meter: %d. Last read: %s%s.", n, self.lastRead and date("%H:%M:%S", self.lastRead) or "never",
        self.dirty and ", waiting for the fight to end" or "")
    return lines
end

function Meter:PrintStatus() for _, l in ipairs(self:Status()) do FS:Print(l) end end
