-- Live view: current character on the map, coordinates bar, session trail; never sent.
dofile("./load.lua")
local A = FS.AltMap
local fails = 0
local function check(cond, label) if not cond then fails = fails + 1; io.write("  FAIL ", label, "\n") end end
local here = { map = 1429, x = 0.4213, y = 0.6187 }
C_Map = { GetBestMapForUnit = function() return here.map end,
          GetPlayerMapPosition = function(m) if not here.map or m ~= here.map then return nil end
              return { GetXY = function() return here.x, here.y end } end }
local pins = {}
A.hbd = { AddWorldMapIconMap = function(_, ref, icon, map, x, y) pins[icon] = { ref = ref, map = map, x = x, y = y } end,
          RemoveWorldMapIcon = function(_, ref, icon) pins[icon] = nil end,
          RemoveAllWorldMapIcons = function(_, ref) for k, v in pairs(pins) do if v.ref == ref then pins[k] = nil end end end }
local defaults = FS.db.profile.altMap
check(defaults.live == false and defaults.coords == true and defaults.trail == true, "defaults: live off, coords on, trail on with live")
WorldMapFrame:Show(); A:Refresh()
check(not A.livePin or not pins[A.livePin], "no live icon by default")
A:RecordTrail(); check(#A.trail == 0, "no trail while live view is off")
defaults.live = true; defaults.liveIcon = true

-- 1. Live pin appears and follows you
WorldMapFrame:Show(); A:Refresh()
local lp = A.livePin
check(lp and pins[lp] and pins[lp].map == 1429 and math.abs(pins[lp].x - 0.4213) < 1e-9, "live pin placed")
check(A.liveFrame:IsShown(), "updater runs while map is open")
here.x = 0.45; A.liveFrame:Fire("OnUpdate", 1)
check(pins[lp].x == 0.45, "live pin moves with you")
lp:Fire("OnEnter"); lp:Click()
-- 2. Indoors: hidden
here.map = nil; A.liveFrame:Fire("OnUpdate", 1)
check(not pins[lp], "hidden when there's no position")
here.map = 1429; A.liveFrame:Fire("OnUpdate", 1)
check(pins[lp], "back outdoors")
-- 3. Switch off
defaults.live = false; A:UpdateLive(true)
check(not pins[lp], "live view can be switched off")
defaults.live = true; A:UpdateLive(true)
-- 4. Map closed: updater stops
WorldMapFrame:Hide(); WorldMapFrame:Fire("OnHide")
check(not A.liveFrame:IsShown(), "updater stops when map closes")
-- 5. Coordinates bar
WorldMapFrame:Show()
WorldMapFrame.GetMapID = function() return 1429 end
A:UpdateCoords()
check(A.coordsText.__text and A.coordsText.__text:find("45.0, 61.9", 1, true), "coords text: " .. tostring(A.coordsText.__text))
defaults.coords = false; A:UpdateCoords()
check(not A.coordsFrame:IsShown(), "coords can be switched off")
-- 6. Trail: a continuous line while walking, a new piece after a hearth
A:ClearTrail()
here.map, here.x, here.y = 1429, 0.40, 0.50
A:RecordTrail(); A:RecordTrail()
check(#A.trail == 1, "standing still adds no points")
for i = 1, 100 do here.x = 0.40 + i * 0.002; A:RecordTrail() end
check(#A.trail == 101, "walking: a point every few steps (" .. #A.trail .. ")")
A:DrawTrail()
check(A.trailUsed == 100, "one connected line of 100 segments: " .. tostring(A.trailUsed))
here.x, here.y = 0.9, 0.9; A:RecordTrail() -- hearth
A:DrawTrail()
check(A.trail[#A.trail].gap and A.trailUsed == 100, "a long jump starts a new piece, no line across the map")
here.map = nil; A:RecordTrail(); here.map = 1429; here.x = 0.905; A:RecordTrail()
check(not A.trail[#A.trail].gap, "a moment without a position doesn't break the line")
local realGT = GetTime
here.map = nil; A:RecordTrail(); GetTime = function() return realGT() + 30 end; A:RecordTrail()
GetTime = realGT; here.map = 1429; here.x = 0.91; A:RecordTrail()
check(A.trail[#A.trail].gap, "back from indoors after a while: new piece")
A.noPosSince = nil
for i = 1, 2100 do here.x = 0.1 + (i % 400) * 0.002; here.y = 0.2 + math.floor(i / 400) * 0.1; A:RecordTrail() end
check(#A.trail == 2000, "capped at 2000 points: " .. #A.trail)
defaults.trail = false; A:DrawTrail()
check(A.trailUsed == 0, "trail can be switched off")
defaults.trail = true
A:ClearTrail(); check(#A.trail == 0 and A.trailUsed == 0, "trail cleared")
-- 7. Without HereBeDragons: canvas pin on the viewed map
A.hbd = nil; WorldMapFrame.__canvas.__w, WorldMapFrame.__canvas.__h = 1000, 700
A:UpdateLive(true)
check(A.livePin:IsShown(), "canvas live pin")
-- 8. Never sent: packets for the current character carry no position
FS.db.profile.altMap.share = true
local pk = FS.Comm:BuildPacket(FS:GetMyRecord(), false, false)
check(pk.ap == nil and pk.lp == nil, "live position never in packets")
-- 9. Live sharing: off by default on both sides
A.hbd = { AddWorldMapIconMap = function(_, ref, icon, map, x, y) pins[icon] = { ref = ref, map = map, x = x, y = y } end,
          RemoveWorldMapIcon = function(_, ref, icon) pins[icon] = nil end,
          RemoveAllWorldMapIcons = function(_, ref) for k, v in pairs(pins) do if v.ref == ref then pins[k] = nil end end end }
check(defaults.shareLive == false and defaults.showLive == false, "live sharing defaults off")
local M = MOCK
local before = #M.outbox
A:ShareLiveTick()
check(#M.outbox == before, "nothing sent by default")
defaults.shareLive = true
A:ShareLiveTick()
check(#M.outbox == before + 1 and M.outbox[#M.outbox][3] == "GUILD", "live position sent to guild")
local sent = M.outbox[#M.outbox][2]
A:ShareLiveTick()
check(#M.outbox == before + 1, "standing still: no resend before heartbeat")
here.x = 0.6; A:ShareLiveTick()
check(#M.outbox == before + 2, "moved: sent again")
FS.db.profile.privacy.shareLocation = false; A:ShareLiveTick()
check(M.outbox[#M.outbox][2] ~= sent and #M.outbox == before + 3, "location privacy: stop packet sent")
local n = #M.outbox; A:ShareLiveTick()
check(#M.outbox == n, "stop sent only once")
FS.db.profile.privacy.shareLocation = true
-- receiving: build a packet as another player
local function Packet(name, lv)
    local real = FS.GetPlayerKey
    FS.GetPlayerKey = function() return name end
    local oldOut = #M.outbox
    if lv then here.map, here.x, here.y = lv[1], lv[2], lv[3] end
    FS.Comm:SendLive(lv and lv[1], lv and lv[2], lv and lv[3], "Durotar")
    FS.GetPlayerKey = real
    return M.outbox[#M.outbox][2]
end
local bob = Packet("Bob-Test Realm", { 1411, 0.3, 0.4 })
FS.Comm:HandleMessage(bob, "GUILD", "Bob-TestRealm")
check(not (A.peers and A.peers["Bob-Test Realm"]), "not shown unless switched on")
defaults.showLive = true
FS.Comm:HandleMessage(bob, "GUILD", "Bob-TestRealm")
check(A.peers["Bob-Test Realm"] and A.peers["Bob-Test Realm"].map == 1411, "guildmate live spot received")
local peerPins = 0 for _, v in pairs(pins) do if v.ref == A.peerRef then peerPins = peerPins + 1 end end
check(peerPins == 1, "peer icon drawn: " .. peerPins)
A.peerPins[1]:Fire("OnEnter")
FS.Comm:HandleMessage(Packet("Eve-Far Realm", { 1411, 0.3, 0.4 }), "GUILD", "Eve-FarRealm")
check(not A.peers["Eve-Far Realm"], "other realm ignored")
FS.Comm:HandleMessage(Packet("Mallory-Test Realm", { 1411, 0.3, 0.4 }), "GUILD", "Bob-TestRealm")
check(not A.peers["Mallory-Test Realm"], "name must match the guild sender")
FS.Comm:HandleMessage(Packet("Bob-Test Realm", { 1411, 1.5, 0.4 }), "GUILD", "Bob-TestRealm")
check(A.peers["Bob-Test Realm"].x == 0.3, "bad coordinates ignored")
check(FS.db.global.characters["Bob-Test Realm"] == nil, "live data never stored")
FS.Comm:HandleMessage(Packet("Bob-Test Realm", nil), "GUILD", "Bob-TestRealm")
check(not A.peers["Bob-Test Realm"], "stop packet removes icon")
FS.Comm:HandleMessage(bob, "GUILD", "Bob-TestRealm")
A.peers["Bob-Test Realm"].t = time() - 200; A:DrawPeers()
check(not A.peers["Bob-Test Realm"], "times out")
A:PrintCheck()
io.write(fails == 0 and "livemap OK\n" or ("livemap FAILS: " .. fails .. "\n"))
