dofile("./load.lua")
local fails = 0
local function check(c, m) if not c then fails = fails + 1; io.write("FAIL " .. m .. "\n") end end
if not FS.IS_FOREVER then print("legacy skipped (not forever)") return end
-- cat 1: 3 challenges (2 done), cat 2: one of them again + a done statistic + a done guild entry
local cats = { [1] = { "Leveling", {
    { 101, "Reach 10", 0, true, 0 }, { 102, "Reach 20", 0, true, 0 }, { 103, "Reach 30", 0, false, 0 } } },
  [2] = { "Exploration", {
    { 101, "Reach 10", 0, true, 0 }, { 201, "Deaths", 0, true, 1 }, { 202, "Guild thing", 0, true, 0, true },
    { 203, "Explore Durotar", 0, true, 0 } } } }
GetCategoryList = function() return { 1, 2 } end
GetCategoryInfo = function(c) return cats[c][1] end
GetCategoryNumAchievements = function(c) return #cats[c][2] end
GetAchievementInfo = function(c, i)
    local a = cats[c][2][i]
    return a[1], a[2], a[3], a[4], 1, 1, 26, "", a[5], 0, "", a[6] or false, a[4], "", false
end
local printed = {}
local oldPrint = FS.Print
FS.Print = function(_, m) table.insert(printed, m) end
FS.Tracker:PrintLegacyCheck()
FS.Print = oldPrint
check(FS.Tracker.legacyTotal == 3, "total should be 3, got " .. tostring(FS.Tracker.legacyTotal))
check(FS.Tracker.legacyMax == 4, "max should be 4, got " .. tostring(FS.Tracker.legacyMax))
local all = table.concat(printed, "\n")
check(all:find("1 listed twice, 2 statistics"), "diag line")
check(all:find("%[Exploration%] Explore Durotar"), "lists completed")
io.write("\n", all)
io.write("\n", "legacy " .. (fails == 0 and "OK" or ("failed=" .. fails)))
