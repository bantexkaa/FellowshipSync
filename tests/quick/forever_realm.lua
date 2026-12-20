-- WoW: Forever with no realm name from the game
dofile("./load.lua")
local fails = 0
local function check(c, l) if not c then fails = fails + 1; io.write("  FAIL ", l, "\n") end end
if not FS.IS_FOREVER then io.write("forever_realm skipped (not Forever)\n") return end
local chars = FS.db.global.characters
local me = FS:GetPlayerName()
local first, surname = me:match("^(%S+) (%S+)$")
local _, cls = UnitClass("player")
GetRealmName = function() return "" end
GetNormalizedRealmName = function() return nil end
FS.knownRealm = nil; FS.db.char.realm = nil
check(FS:GetRealm() == "PvE", "no realm from the game: the realm type, not the surname (" .. tostring(FS:GetRealm()) .. ")")
-- the mess from the bug report
chars[me .. "-CAMWOW EU4 Realm 5 PvE"] = { fullName = me .. "-CAMWOW EU4 Realm 5 PvE", cls = cls, isMyChar = true, kills = 500, lastUpdate = 10,
    pos = { map = 1441, x = 0.4, y = 0.4, t = time() - 14 * 86400 } }
chars[me .. "-" .. surname] = { fullName = me .. "-" .. surname, cls = cls, isMyChar = true, kills = 20, quests = 9, lastUpdate = time(),
    pos = { map = 1411, x = 0.5, y = 0.5, t = time() } }
chars["Dått Enno-Enno"] = { fullName = "Dått Enno-Enno", cls = "WARLOCK", isMyChar = true, kills = 5, lastUpdate = 100 }
chars["Dått Enno-CAMWOW EU4 Realm 5 PvE"] = { fullName = "Dått Enno-CAMWOW EU4 Realm 5 PvE", cls = "WARLOCK", isMyChar = true, kills = 50, lastUpdate = 50 }
chars["Same Name-CAMWOW EU4 Realm 5 PvE"] = { fullName = "Same Name-CAMWOW EU4 Realm 5 PvE", cls = "MAGE", lastUpdate = 50 }
chars["Same Name-PvE"] = { fullName = "Same Name-PvE", cls = "ROGUE", lastUpdate = 60 }
chars["Pvp Friend-PvP"] = { fullName = "Pvp Friend-PvP", cls = "PRIEST", lastUpdate = 60 }
FS.db.global.people["Thrall Orc-" .. surname] = { k = "Thrall Orc-" .. surname, met = 3, last = time(), ink = true, note = "friend" }
FS.db.char.bonds["Jaina Mage-" .. surname] = { time = 100, last = 5 }
FS.db.char.bonds["Jaina Mage-PvE"] = { time = 50, last = 9 }
table.insert(FS.db.profile.pins, "Dått Enno-Enno")
table.insert(FS.db.global.events, { kind = "level", who = "Dått Enno-Enno", t = time() })
FS:UnifyForeverNames()
local mine = chars[me .. "-PvE"]
check(mine and mine.kills == 500 and mine.quests == 9 and mine.pos.map == 1411, "own character merged: highest stats, newest position")
check(not chars[me .. "-" .. surname] and not chars[me .. "-CAMWOW EU4 Realm 5 PvE"], "old copies gone")
check(chars["Dått Enno-PvE"] and chars["Dått Enno-PvE"].kills == 50 and not chars["Dått Enno-Enno"], "alt merged")
check(chars["Same Name-CAMWOW EU4 Realm 5 PvE"] and chars["Same Name-PvE"].cls == "ROGUE", "different class = different character, kept apart")
check(chars["Pvp Friend-PvP"] ~= nil, "a friend on a PvP realm stays on PvP")
local p = FS.db.global.people["Thrall Orc-PvE"]
check(p and p.ink and p.note == "friend" and p.k == "Thrall Orc-PvE", "People entry moved")
check(FS.db.char.bonds["Jaina Mage-PvE"].time == 150 and not FS.db.char.bonds["Jaina Mage-" .. surname], "bond time added up")
check(FS.db.profile.pins[#FS.db.profile.pins] == "Dått Enno-PvE", "pin moved")
check(FS.db.global.events[#FS.db.global.events].who == "Dått Enno-PvE", "news history follows")
-- saving now uses the same name
FS.Tracker.realmlessChecked = nil
FS.Tracker:Snapshot()
check(chars[me .. "-PvE"] and FS:GetPlayerKey() == me .. "-PvE", "saved as " .. FS:GetPlayerKey())
-- the Alt Map: no parked icon for yourself
for _, m in ipairs(FS.AltMap:Markers()) do check(not m.rec.fullName:find("^" .. first), "no parked icon for the character you play") end
-- switching the realm type in Options moves the character you play
FS.db.profile.ruleset = "PvP"
FS:UnifyForeverNames()
check(chars[me .. "-PvP"] and not chars[me .. "-PvE"], "realm type changed: your character follows")
check(FS:GetRealm() == "PvP", "realm is now PvP")
FS.db.profile.ruleset = "HC"
check(FS:GetRealm() == "Hardcore PvE", "Hardcore PvE")
FS.db.profile.ruleset = "auto"
io.write(fails == 0 and "forever_realm OK\n" or ("forever_realm FAILS " .. fails .. "\n"))
