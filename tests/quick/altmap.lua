-- Alt Map: recording, icons, sharing (opt-in), realm filter, never the current position.
dofile("./load.lua")
local M, T, A = MOCK, FS.Tracker, FS.AltMap
local fails = 0
local function check(cond, label) if not cond then fails = fails + 1; io.write("  FAIL ", label, "\n") end end
local ser = LibStub("AceSerializer-3.0")
-- A map position, like the game gives outdoors
local here = { map = 1429, x = 0.4213, y = 0.6187 }
C_Map = { GetBestMapForUnit = function() return here.map end,
          GetPlayerMapPosition = function() if not here.map then return nil end
              return { GetXY = function() return here.x, here.y end } end }
GetAutoCompleteRealms = function() return { "TestRealm", "ConnectedRealm" } end

-- 1. Recording: outdoors yes, inside an instance the last spot is kept
local rec = T:Snapshot()
local lp = FS.db.char.lastPos
check(lp and lp.map == 1429 and lp.x == 0.421 and lp.y == 0.619 and rec.pos == lp, "position recorded on the record")
here.map = nil
T:Snapshot()
check(FS.db.char.lastPos.map == 1429, "inside an instance: last outdoor spot kept")
here.map = 1429

-- 2. Own alts on the map; the character you're playing is never shown
local chars = FS.db.global.characters
chars["Parked-Test Realm"] = { fullName = "Parked-Test Realm", isMyChar = true, cls = "MAGE", level = 30, game = FS.GAME, lastUpdate = time(),
                               pos = { map = 1429, x = 0.5, y = 0.5, t = time() - 3600, zone = "Elwynn Forest" } }
local mine = A:Markers()
local names = {}
for _, m in ipairs(mine) do names[m.rec.fullName] = m end
check(names["Parked-Test Realm"] and names["Parked-Test Realm"].mine, "own alt has an icon")
check(not names[FS:GetPlayerKey()], "current character has no icon")
FS.db.profile.altMap.mine = false
check(#A:Markers() == 0, "own alts can be switched off")
FS.db.profile.altMap.mine = true

-- 2b. Same character under different key spellings: one icon, the newest place
chars["Parked Stormborn-Test Realm"] = { fullName = "Parked Stormborn-Test Realm", isMyChar = true, cls = "MAGE", level = 30, game = FS.GAME,
    pos = { map = 1430, x = 0.2, y = 0.2, t = time() - 60, zone = "Westfall" } }
chars["Parked-TestRealm"] = { fullName = "Parked-TestRealm", isMyChar = true, cls = "MAGE", level = 30, game = FS.GAME,
    pos = { map = 1431, x = 0.3, y = 0.3, t = time() - 99999 } }
local ms = A:Markers()
check(#ms == 1 and ms[1].pos.map == 1430, "duplicates merged to newest: " .. #ms)
chars["Parked Stormborn-Test Realm"], chars["Parked-TestRealm"] = nil, nil
-- the character you're playing, stored under another spelling, has no icon either
local _, mycls = UnitClass("player")
chars["Kima Old-Test Realm"] = { fullName = "Kima Old-Test Realm", isMyChar = true, cls = mycls, game = FS.GAME,
    pos = { map = 1429, x = 0.7, y = 0.7, t = time() - 50 } }
for _, m in ipairs(A:Markers()) do check(m.rec.fullName ~= "Kima Old-Test Realm", "current character (other spelling) hidden") end
chars["Kima Old-Test Realm"] = nil
-- the character you're playing, saved under another realm (renamed / merged realm)
chars["Kima-Old Realm Name"] = { fullName = "Kima-Old Realm Name", isMyChar = true, cls = mycls, game = FS.GAME,
    pos = { map = 1429, x = 0.6, y = 0.6, t = time() - 7 * 86400 } }
for _, m in ipairs(A:Markers()) do check(m.rec.fullName ~= "Kima-Old Realm Name", "current character on old realm name hidden") end
chars["Kima-Old Realm Name"] = nil
-- and by game ID
chars["Renamed-Test Realm"] = { fullName = "Renamed-Test Realm", isMyChar = true, cls = "ROGUE", game = FS.GAME, guid = UnitGUID("player"),
    pos = { map = 1429, x = 0.6, y = 0.6, t = time() - 50 } }
for _, m in ipairs(A:Markers()) do check(m.rec.fullName ~= "Renamed-Test Realm", "current character found by game ID") end
chars["Renamed-Test Realm"] = nil
A:PrintCheck()

-- 3. Drawing: with HereBeDragons (zone + continent map) and without (exact map only)
local hbdPins = {}
A.hbd = { AddWorldMapIconMap = function(_, ref, icon, map, x, y) hbdPins[#hbdPins + 1] = { ref = ref, icon = icon, map = map, x = x } end,
          RemoveAllWorldMapIcons = function(_, ref) for i = #hbdPins, 1, -1 do if hbdPins[i].ref == ref then table.remove(hbdPins, i) end end end }
A:Refresh(); A:Refresh()
local own = {} for _, p in ipairs(hbdPins) do if p.ref == A then own[#own + 1] = p end end; hbdPins = own
check(#hbdPins == 1 and hbdPins[1].map == 1429 and hbdPins[1].x == 0.5, "HereBeDragons icon, refresh doesn't duplicate")
hbdPins[1].icon:Fire("OnEnter")
A.hbd = nil
WorldMapFrame:Show()
WorldMapFrame.__canvas.__w, WorldMapFrame.__canvas.__h = 1000, 700
A:Refresh()
local shown = 0
for _, p in pairs(A.pins) do if p:IsShown() then shown = shown + 1 end end
check(shown == 1, "canvas icon on the right map: " .. shown)

-- 4. Sending: off by default; when on, only alt packets carry a position
local altPacket = FS.Comm:BuildPacket(chars["Parked-Test Realm"], false, true)
check(altPacket.ap == nil, "nothing shared by default")
FS.db.profile.altMap.share = true
altPacket = FS.Comm:BuildPacket(chars["Parked-Test Realm"], false, true)
check(type(altPacket.ap) == "table" and altPacket.ap[1] == 1429, "alt position shared when switched on")
local livePacket = FS.Comm:BuildPacket(FS:GetMyRecord(), false, false)
check(livePacket.ap == nil, "never the character you're playing")
FS.db.profile.privacy.shareLocation = false
check(FS.Comm:BuildPacket(chars["Parked-Test Realm"], false, true).ap == nil, "location privacy also stops it")
FS.db.profile.privacy.shareLocation = true

-- 5. Receiving: checked, realm-filtered, hidden unless the player chose to see shared icons
local function receive(name, ap, seq)
    local p = FS.Comm:BuildPacket(chars["Parked-Test Realm"], false, true)
    p.n, p.o, p.sq, p.ap, p.ts = name, "Benny", seq, ap, time()
    FS:OnCommReceived(FS.COMM_PREFIX, "S:" .. ser:Serialize(p), "GUILD", name:match("^[^%-]+"))
end
receive("Sameold-TestRealm", { 1429, 0.3, 0.3, time() - 100, "Durotar" }, 7001)
receive("Linked-ConnectedRealm", { 1430, 0.6, 0.2, time() - 50, "Barrens" }, 7002)
receive("Faraway-OtherRealm", { 1429, 0.7, 0.7, time() - 50, "Durotar" }, 7003)
receive("Broken-TestRealm", { 1429, 5, -2, time(), "x" }, 7004)
check(chars["Sameold-TestRealm"] and chars["Sameold-TestRealm"].pos and chars["Sameold-TestRealm"].pos.x == 0.3, "received a shared position")
check(chars["Broken-TestRealm"] and chars["Broken-TestRealm"].pos == nil, "bad positions are rejected")
local function sharedNames()
    local s = {}
    for _, m in ipairs(A:Markers()) do if not m.mine then s[m.rec.fullName] = true end end
    return s
end
check(next(sharedNames()) == nil, "shared icons hidden by default")
FS.db.profile.altMap.showShared = true
local s = sharedNames()
check(s["Sameold-TestRealm"] and s["Linked-ConnectedRealm"] and not s["Faraway-OtherRealm"], "same or connected realm only")
-- a later update without a position removes the old one
receive("Sameold-TestRealm", nil, 7005)
check(chars["Sameold-TestRealm"].pos == nil, "position gone when they stop sharing")
-- 6. Options page and sample data
FS:ToggleUI()
FS.UI:SelectTab(FS.UI.modIndex.Options)
FS.db.profile.optionsMode = "advanced"; FS.Options:ApplyMode()
local start = #M.widgets
FS.Options.tabGroup:SelectTab("fellowship")
local labels = {}
for i = start + 1, #M.widgets do local w = M.widgets[i]; if w.kind == "CheckBox" and w.label then labels[#labels + 1] = w.label end end
local found = 0
for _, l in ipairs(labels) do if l:find("other characters") or l:find("share") or l:find("Share") then found = found + 1 end end
check(found >= 3, "three Alt Map options on the Fellowship tab: " .. found)
FS:InjectMockData()
check(#A:Markers() > 3, "sample characters have parked positions")
io.write(string.format("game=%s altmap checks failed=%d\n", FS.GAME, fails))
