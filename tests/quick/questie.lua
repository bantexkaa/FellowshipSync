-- Questie integration: with, without, and with a Questie that breaks.
local M
local names = { [100] = "Hogger", [101] = "Kobold Miner", [102] = "Kobold Miner" }
local reads = { asked = 0 }
local npc = {
    name = function(id) return names[id] end,
    minLevel = function(id) return id == 100 and 11 or (id == 101 and 5 or 7) end,
    maxLevel = function(id) return id == 100 and 9999 or (id == 101 and 6 or 9) end,
    rank = function(id) return id == 100 and 1 or 0 end,
    zoneID = function(id) return id == 100 and 12 or 40 end,
    spawns = function(id) return id == 101 and { [40] = { { 1, 1 }, { 2, 2 } }, [12] = { { 1, 1 } } } or { [40] = { { 1, 1 } } } end,
    IdsByName = function(n) local o = {} for id = 100, 102 do if names[id] == n then o[#o + 1] = id end end return o[1] and o or nil end,
    BuildNameIndexAsync = function() for _ = 1, 3 do coroutine.yield() end end,
}
GetLibQuestieDB = function(c, who) reads.asked = reads.asked + 1; assert(c == 6 and type(who) == "string"); return { Npc = npc, Item = { name = function(id) return "Item " .. id end } } end
local drops = { tableWowhead = { [1] = { [101] = 40.4 }, [2] = { [102] = 0.55, [100] = 80 }, [3] = { [101] = 0.01 } }, tableCorrections = { [-1] = 5 } }
function drops.GetItemDroprate(item, id) local r = drops.tableWowhead[item] and drops.tableWowhead[item][id]; return r and { r, "wowhead" } or nil end
QuestieLoader = { ImportModule = function(_, n) return n == "DropDB" and drops or {} end }
dofile("./load.lua")
M = MOCK
local fails = 0
local function check(c, m) if not c then fails = fails + 1; io.write("FAIL " .. m .. "\n") end end
C_Map = C_Map or {}
C_Map.GetAreaInfo = function(id) return ({ [12] = "Elwynn Forest", [40] = "Westfall" })[id] end
local Q = FS.Questie
check(Q:Available(), "found")
check(Q:Enemy("Hogger") == nil, "not ready on the first ask")
for _ = 1, 5 do Q:Step() end
check(Q.ready, "ready after a few steps")
local h, k = Q:Enemy("Hogger"), Q:Enemy("Kobold Miner")
check(h and Q:LevelText(h) == "11" and Q:RankText(h) == "Elite" and h.zone == "Elwynn Forest", "Hogger")
check(k and Q:LevelText(k) == "5-9" and Q:RankText(k) == "" and k.zone == "Westfall", "two creatures with one name")
local z = Q:Zones(k); check(z[1] == "Westfall" and z[2] == "Elwynn Forest", "zones, busiest first")
local d = Q:Drops(k)
check(#d == 3 and d[1].name == "Item 1" and Q.RateText(d[1].rate) == "40%" and Q.RateText(d[2].rate) == "0.6%" and Q.RateText(d[3].rate) == "<0.1%", "drops")
check(Q:Enemy("Nobody") == nil and Q:Enemy(nil) == nil, "unknown enemy")
check(reads.asked == 1, "asks Questie once")

-- the Bestiary shows it
FS.db.char.mobs = { Hogger = 3, ["Kobold Miner"] = 9 }
FS.Tracker:Snapshot()
FS:ToggleUI()
FS.UI:SelectTab(FS.UI.modIndex.Combat)
FS.Combat.current = "mobs"; FS.Combat:Refresh()
local row = FS.Combat.mobList.lastRows[1]
check(row and #row.cells == 7 and row.cells[3] == "5-9" and row.cells[4] == "Westfall", "Bestiary cells")
check(FS.Combat.mobList.opts.onTip(CreateFrame("Frame"), row) == true, "Bestiary tooltip")
FS.Combat.query = "westfall"; FS.Combat:Refresh()
check(#FS.Combat.mobList.lastRows == 1, "search by zone")
FS.Combat.query = nil

-- Questie changes and starts failing: no errors, just no data
Q.lib, Q.ready, Q.enemies = nil, nil, nil
npc.BuildNameIndexAsync = function() error("changed") end
check(Q:Enemy("Hogger") == nil and Q.lib == false and Q:Enemy("Hogger") == nil, "a broken Questie is ignored")
Q.lib, Q.ready = nil, nil
GetLibQuestieDB = function() error("no") end
check(not Q:Available(), "refused")
io.write("questie: failed=" .. fails .. " errors=0\n")
