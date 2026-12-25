-- Damage and healing from the game's own damage meter (Forever and Retail).
local SECRET = setmetatable({}, { __index = function() error("read a hidden value") end })
issecretvalue = function(v) return v == SECRET end
local fights, hidden = {}, false
C_DamageMeter = {
    IsDamageMeterAvailable = function() return true, "" end,
    GetAvailableCombatSessions = function() local o = {} for id in pairs(fights) do o[#o + 1] = { sessionID = id, name = hidden and SECRET or "x" } end return o end,
    GetCombatSessionFromID = function(id, kind)
        local f = fights[id]
        local mine = kind == 0 and f.dmg or kind == 2 and f.heal or 0
        return { combatSources = { { isLocalPlayer = false, totalAmount = hidden and SECRET or 99999 },
                                   { isLocalPlayer = true, totalAmount = (hidden or f.hidden) and SECRET or mine } } }
    end,
}
dofile("./load.lua")
local Meter, st = FS.Meter, FS.db.char.stats
local fails = 0
local function check(c, m) if not c then fails = fails + 1; io.write("FAIL " .. m .. "\n") end end
local function have(d, h, m) check((st.damage or 0) == d and (st.healing or 0) == h, m .. ": " .. tostring(st.damage) .. " / " .. tostring(st.healing)) end
if FS.HAS_COMBAT_LOG then
    check(not Meter.active, "the combat log is better where it exists")
    if not Meter.active then io.write("meter: failed=" .. fails .. " errors=0\n") return end
end
check(Meter.active, "listening")
local on = Meter.frame:GetScript("OnEvent")
FS.Tracker.hasStatistic = nil
st.damage, st.healing = 0, 0
fights[1] = { dmg = 500, heal = 20 }
on(Meter.frame, "PLAYER_ENTERING_WORLD", true); have(0, 0, "fights from before the login don't count")
fights[1].dmg = 600; check(Meter:Read(), "read"); have(100, 0, "but what is added to them does")
fights[2] = { dmg = 1000.5, heal = 200 }
hidden = true; check(not Meter:Read(), "hidden: try again"); have(100, 0, "nothing while hidden")
hidden = false; Meter:Read(); have(1100.5, 200, "after the fight"); Meter:Read(); have(1100.5, 200, "never twice")
fights[2].dmg = 1500; Meter:Read(); have(1600, 200, "a fight that goes on")
fights[3] = { dmg = 10, heal = 0, hidden = true }; fights[4] = { dmg = 7, heal = 0 }
check(not Meter:Read(), "one fight still hidden"); have(1607, 200, "the others count")
fights[3].hidden = nil; Meter:Read(); have(1617, 200, "the hidden one is read later")
on(Meter.frame, "PLAYER_ENTERING_WORLD", false); Meter:Read(); have(1617, 200, "a /reload changes nothing")
fights = { [1] = { dmg = 50, heal = 5 } }; on(Meter.frame, "DAMAGE_METER_RESET"); Meter:Read(); have(1667, 205, "after a reset")
fights = { [1] = { dmg = 30, heal = 1 } }; Meter:Read(); have(1697, 206, "a new fight under an old number")
FS.Tracker.hasStatistic = { damage = true }; fights[2] = { dmg = 100, heal = 100 }; Meter:Read(); have(1697, 306, "the game's statistic wins")
FS.Tracker.hasStatistic = nil
C_CVar = { GetCVar = function() return "0" end }; check(Meter:Hint(), "says when the meter is off")
C_CVar = { GetCVar = function() return "1" end }; check(not Meter:Hint(), "quiet when it is on")
check(#Meter:Status() >= 3, "status")
C_DamageMeter.GetAvailableCombatSessions = function() error("changed") end
check(Meter:Read() == false, "a changed game gives no error")
FS.Tracker:Snapshot(); check(FS:GetMyRecord().damage == 1697, "on the leaderboard")
io.write("meter: failed=" .. fails .. " errors=0\n")
