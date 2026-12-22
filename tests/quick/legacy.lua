dofile("./load.lua")
local fails = 0
local function check(c, m) if not c then fails = fails + 1; io.write("FAIL " .. m .. "\n") end end
if not FS.IS_FOREVER then print("legacy skipped (not forever)") return end
-- Like a real report: 3 Legacy Points, while the game's list also has two finished zone steps.
local cats = {
  { "Blacksmithing", { { 101, "Journeyman Blacksmith", true, 1 }, { 102, "Expert Blacksmith", false, 1 } } },
  { "Kalimdor", { { 301, "Explore Durotar", true, 0 }, { 302, "Explore Thousand Needles", true, 0 }, { 303, "Explore Ashenvale", false, 0 } } },
  { "Enchanting", { { 111, "Journeyman Enchanter", true, 1 }, { 101, "Journeyman Blacksmith", true, 1 } } }, -- one listed twice
  { "Warrior", { { 121, "Novice Warrior", true, 1 }, { 900, "Deaths", true, 0, 1 }, { 901, "Guild thing", true, 0, 0, true } } } }
local byId = {}
for _, c in ipairs(cats) do for _, a in ipairs(c[2]) do byId[a[1]] = a end end
local reward = true
GetCategoryList = function() return { 1, 2, 3, 4 } end
GetCategoryInfo = function(c) return cats[c][1] end
GetCategoryNumAchievements = function(c) return #cats[c][2] end
GetAchievementInfo = function(c, i)
    local a = i and cats[c][2][i] or byId[c]
    return a[1], a[2], 0, a[3], 1, 1, 26, "", a[5] or 0, 0, (reward and a[4] > 0) and "Earn 1 Legacy Point" or "", a[6] or false, a[3], "", false
end
local T = FS.Tracker
local function scan(what, total, max, method)
    T:ScanLegacy()
    check(T.legacyTotal == total, what .. ": total should be " .. total .. ", got " .. tostring(T.legacyTotal))
    check(T.legacyMax == max, what .. ": max should be " .. max .. ", got " .. tostring(T.legacyMax))
    check(T.legacyDiag.method == method, what .. ": method " .. tostring(T.legacyDiag.method))
end
Constants = Constants or {}
local oldConst = Constants.LegacyConsts
Constants.LegacyConsts = nil
scan("reward text only", 3, 4, "reward text")
reward = false
scan("no hints", 5, 7, "all entries")
-- the way Blizzard's own window does it
Constants.LegacyConsts = { LEGACY_REWARD_TRACK_FACTION_ID = 2802, LEGACY_POINTS_TRAIT_CURRENCY_ID = 77 }
C_Traits = C_Traits or {}
C_Traits.GetTraitCurrencyForAchievement = function(cur, id) assert(cur == 77); return byId[id][4] end
C_MajorFactions = C_MajorFactions or {}
local renown = 0
C_MajorFactions.GetCurrentRenownLevel = function(f) assert(f == 2802); return renown end
scan("points per challenge, track not loaded yet", 3, 4, "points per challenge")
-- another character of yours still has the old, too high number; hardcore ones have their own
local chars = FS.db.global.characters
chars["Alt-PvE"] = { isMyChar = true, legacy = 28, game = FS.GAME, ruleset = "H-PvE" }
chars["Hc-PvE"] = { isMyChar = true, legacy = 9, game = FS.GAME, ruleset = "H-HC" }
chars["Friend-PvE"] = { legacy = 28, game = FS.GAME, ruleset = "H-PvE" }
renown = 3
scan("the game's total", 3, 4, "points per challenge")
check(chars["Alt-PvE"].legacy == 3, "alt corrected"); check(chars["Hc-PvE"].legacy == 9, "hardcore untouched"); check(chars["Friend-PvE"].legacy == 28, "others untouched")
renown = 4
scan("the game's total wins", 4, 4, "points per challenge")
renown = 3
check(#T.legacyEarned == 3, "steps not sent as completed challenges")
-- steps are no news, challenges are
local n = #FS.db.global.events
T:ACHIEVEMENT_EARNED(nil, 301); check(#FS.db.global.events == n, "no event for a step")
T:ACHIEVEMENT_EARNED(nil, 121); check(#FS.db.global.events == n + 1 and FS.db.global.events[1].lp == 1, "event for a challenge")
local printed, oldPrint = {}, FS.Print
FS.Print = function(_, m) table.insert(printed, m) end
T:PrintLegacyCheck()
FS.Print = oldPrint
local all = table.concat(printed, "\n")
check(all:find("The game says: 3") and all:find("counted: 3 of 4"), "summary line")
check(all:find("gives no point: Explore Durotar, Explore Thousand Needles"), "lists the steps")
check(all:find("1 listed twice, 2 statistics"), "duplicates and statistics")
local report = FS.Diag and FS.Diag:Report()
check(type(report) == "string" and report:find("Legacy: 3 points") and report:find("game says 3"), "debug report")
Constants.LegacyConsts = oldConst
io.write(all, "\n", "legacy " .. (fails == 0 and "OK" or ("failed=" .. fails)), "\n")
