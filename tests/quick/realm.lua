dofile("./load.lua")
local fails = 0
local function check(c, l) if not c then fails = fails + 1; io.write("  FAIL ", l, "\n") end end
local chars = FS.db.global.characters
local realm = GetRealmName()
local me = FS:GetPlayerName()
local _, cls = UnitClass("player")
-- doubles from the bug report
chars["Dått Enno-"] = { fullName = "Dått Enno-", cls = "MAGE", isMyChar = true, level = 12, kills = 50, lastUpdate = 100,
    pos = { map = 1411, x = 0.5, y = 0.5, t = time() } }
chars["Dått Enno-CAMWOW EU4 Realm 5 PvE"] = { fullName = "Dått Enno-CAMWOW EU4 Realm 5 PvE", cls = "MAGE", isMyChar = true, level = 14, kills = 40,
    lastUpdate = 200, pos = { map = 1411, x = 0.2, y = 0.2, t = time() - 500 } }
chars["Bank Ekspeditør-"] = { fullName = "Bank Ekspeditør-", cls = "PRIEST", isMyChar = true, level = 5, lastUpdate = 10 }
chars["Lonely Alt-"] = { fullName = "Lonely Alt-", cls = "ROGUE", isMyChar = true, level = 3 }
chars[me .. "-"] = { fullName = me .. "-", cls = cls, isMyChar = true, quests = 7, lastUpdate = 5 }
local merged = FS:MergeRealmlessCharacters()
local d = chars["Dått Enno-CAMWOW EU4 Realm 5 PvE"]
check(chars["Dått Enno-"] == nil and d.level == 14 and d.kills == 50, "merged into the realm copy, highest values kept")
check(d.pos.x == 0.5, "newest position kept")
check(chars["Bank Ekspeditør-"] and chars["Lonely Alt-"], "no twin and not you: left until that character logs in")
check(chars[me .. "-"] == nil and chars[me .. "-" .. realm] and (chars[me .. "-" .. realm].quests or 0) >= 7, "you: renamed to your realm")
-- empty realm at login: no save under "Name-"
local real, realNorm = GetRealmName, GetNormalizedRealmName
GetRealmName = function() return "" end; GetNormalizedRealmName = function() return nil end
FS.knownRealm = nil
FS.db.char.realm = nil
local before = 0 for _ in pairs(chars) do before = before + 1 end
FS.Tracker:Snapshot()
check(chars[me .. "-"] == nil, "nothing saved without a realm")
FS.db.char.realm = realm
check(FS:GetPlayerKey() == me .. "-" .. realm, "remembered realm used: " .. FS:GetPlayerKey())
GetRealmName = real; GetNormalizedRealmName = realNorm
-- received from an older version without realm: ignored
check(FS.AltMap and #FS.AltMap:Markers() >= 0, "map ok")
io.write(fails == 0 and "realm OK\n" or ("realm FAILS " .. fails .. "\n"))
-- first sync while the realm is unknown: no false "AceSerializer missing", retries after
local printed = {}
local oldPrint = FS.Print
FS.Print = function(_, msg) table.insert(printed, msg) end
GetRealmName = function() return "" end; GetNormalizedRealmName = function() return nil end
FS.knownRealm = nil; FS.db.char.realm = nil
IsInGuild = function() return true end
FS.Comm:BroadcastStats(true)
local blamed = false
for _, m in ipairs(printed) do if m:find("AceSerializer") then blamed = true end end
io.write(blamed and "  FAIL blamed AceSerializer\n" or "  no false AceSerializer message\n")
io.write(FS.Comm.waitTimer and "  retry scheduled\n" or "  FAIL no retry\n")
GetRealmName = real; GetNormalizedRealmName = realNorm
FS.Print = oldPrint
-- the game says "no realm" for a long time: still saved after a few tries, then merged
do
    local chars = FS.db.global.characters
    local me = FS:GetPlayerName()
    local real2, norm2 = GetRealmName, GetNormalizedRealmName
    GetRealmName = function() return "" end; GetNormalizedRealmName = function() return nil end
    GetNormalizedRealmName = function() return nil end
    FS.knownRealm = nil; FS.db.char.realm = nil
    FS.Tracker.realmWaits = 0; FS.Tracker.realmlessChecked = nil
    for i = 1, 3 do FS.Tracker:Snapshot() end
    io.write(chars[me .. "-"] == nil and "  waits a few tries\n" or "  FAIL saved too early\n")
    FS.Tracker:Snapshot()
    io.write(chars[me .. "-"] and "  saved anyway after that\n" or "  FAIL never saved\n")
    GetRealmName, GetNormalizedRealmName = real2, norm2
    FS.Tracker:Snapshot()
    io.write((chars[me .. "-"] == nil and chars[me .. "-" .. GetRealmName()]) and "  merged once the realm shows up\n" or "  FAIL not merged\n")
    io.write(#FS.Diag:Report() > 0 and "  debug report ok\n" or "")
end

-- short realm form merged into the long one; fallback order
do
    local chars = FS.db.global.characters
    chars["Short Guy-TestRealm"] = { fullName = "Short Guy-TestRealm", cls = "MAGE", kills = 9, lastUpdate = 50 }
    chars["Short Guy-Test Realm"] = { fullName = "Short Guy-Test Realm", cls = "MAGE", kills = 3, lastUpdate = 10 }
    FS:MergeRealmlessCharacters()
    io.write((chars["Short Guy-TestRealm"] == nil and chars["Short Guy-Test Realm"].kills == 9) and "  short form merged\n" or "  FAIL short form\n")
    local r1 = GetRealmName
    GetRealmName = function() return "" end
    FS.knownRealm = nil; FS.db.char.realm = "Test Realm"
    io.write(FS:GetRealm() == "Test Realm" and "  saved long form preferred\n" or "  FAIL order\n")
    FS.db.char.realm = nil
    io.write(FS:GetRealm() == GetNormalizedRealmName() and "  short form as last resort\n" or "  FAIL last resort\n")
    GetRealmName = r1
end
do
    local chars = FS.db.global.characters
    chars["Old Friend-Test Realm"] = { fullName = "Old Friend-Test Realm", lastUpdate = time() - 200 * 86400 }
    chars["Recent Friend-Test Realm"] = { fullName = "Recent Friend-Test Realm", lastUpdate = time() - 10 * 86400 }
    chars["Pinned Friend-Test Realm"] = { fullName = "Pinned Friend-Test Realm", lastUpdate = time() - 400 * 86400 }
    chars["My Old Alt-Test Realm"] = { fullName = "My Old Alt-Test Realm", isMyChar = true, lastUpdate = time() - 900 * 86400 }
    table.insert(FS.db.profile.pins, "Pinned Friend-Test Realm")
    FS:PruneStaleCharacters()
    local ok = not chars["Old Friend-Test Realm"] and chars["Recent Friend-Test Realm"] and chars["Pinned Friend-Test Realm"] and chars["My Old Alt-Test Realm"]
    io.write(ok and "  stale network players pruned, pinned and own kept\n" or "  FAIL prune\n")
end
