dofile("./load.lua")
local M = MOCK
local fails = 0
local function check(c, m) if not c then fails = fails + 1; io.write("FAIL " .. m .. "\n") end end
local T = FS.Tooltip
local set = T:Settings()
check(set.enabled == false, "off by default")

-- a synced player
local realm = FS:GetRealm()
local key = "Grimtusk-" .. realm
FS.db.global.characters[key] = { fullName = key, owner = "Grim", gs = 1284, ilvl = 62.1, kills = 2511, deaths = 14,
    killers = { Hogger = 3 }, stats = {}, lastUpdate = time(), cls = "WARRIOR", guildName = "Other Guild", legacy = 18 }
local oldIsPlayer, oldMember = UnitIsPlayer, FS.Fellowship.MemberKey
UnitIsPlayer = function(u) return u == "mouseover" or u == "player" end
FS.Fellowship.MemberKey = function(_, u) if u == "mouseover" then return key end return oldMember(FS.Fellowship, u) end
local lines, doubles = {}, {}
local tt = { GetUnit = function() return "Grimtusk", "mouseover" end,
    AddLine = function(_, l) table.insert(lines, l) end,
    AddDoubleLine = function(_, a, b) table.insert(doubles, { a, b }) end, Show = function() end }
local function hover() lines, doubles = {}, {}; T:AddUnit(tt) end

hover(); check(#doubles == 0 and #lines == 0, "nothing while off")
set.enabled = true
hover()
check(#doubles == 3 and doubles[1][1] == "GearScore" and doubles[2][1] == "Kills" and doubles[3][1] == "Deaths", "default lines: gs, kills, deaths")
check(lines[2] and lines[2]:find("Fellowship"), "heading")

-- turn on nemesis, move it to the top, add a stat
T:SetOn("nemesis", true); T:Move("nemesis", -1); T:Move("nemesis", -1); T:Move("nemesis", -1)
FS.db.global.characters[key].stats = {}
T:AddStat("jumps")
FS.db.global.characters[key].jumps = 4242
hover()
check(doubles[1][1] == "Nemesis" and doubles[1][2]:find("Hogger"), "nemesis moved to top: " .. tostring(doubles[1] and doubles[1][1]))
local last = doubles[#doubles]
check(last and last[2]:find("4,242"), "stat line added at bottom: " .. tostring(last and last[2]))
T:Remove("stat:jumps"); hover()
check(not doubles[#doubles][2]:find("4,242"), "stat line removed")

-- layout inline, no heading, no spacer
set.layout, set.header, set.spacer = "inline", false, false
hover()
check(#doubles == 0 and lines[1]:find("Nemesis:"), "inline layout")
set.layout, set.header, set.spacer = "rows", true, true

-- guild only
local oldGuild = GetGuildInfo
GetGuildInfo = function(u) if u == "mouseover" then return "Other Guild" end return oldGuild(u) end
set.who = "guild"; hover(); check(#doubles == 0, "guild only hides other guilds")
GetGuildInfo = oldGuild
set.who = "all"

-- combat
local oldC = InCombatLockdown; InCombatLockdown = function() return true end
hover(); check(#doubles == 0, "hidden in combat")
set.combat = true; hover(); check(#doubles > 0, "shown in combat when chosen")
InCombatLockdown = oldC; set.combat = false

-- titles cap
FS.Progress.TitlesFor = function() return { "the Slayer", "the Jumper", "the Explorer" } end
T:SetOn("titles", true); hover()
local found
for _, d in ipairs(doubles) do if d[1] == "Titles" then found = d[2] end end
check(found == "the Slayer, the Jumper +1", "titles capped: " .. tostring(found))

-- unknown ids in saved order are dropped
set.order[#set.order + 1] = "stat:doesNotExist"; set.order[#set.order + 1] = "bogus"
for _, id in ipairs(T:Order()) do check(id ~= "bogus" and id ~= "stat:doesNotExist", "unknown dropped") end

-- preview
check(T:PreviewText(T:SampleRecord()):find("Nemesis"), "preview")

-- options page draws and its buttons work
FS.db.profile.optionsMode = "advanced"
local UI = FS.UI
FS:ToggleUI(); UI:SelectTab(UI.modIndex.Options); FS.Options:ApplyMode()
FS.Options.tabGroup:SelectTab("tooltip")
local ups, adds = 0, nil
for _, w in ipairs(M.widgets) do
    if w.kind == "Button" and w.__text == "Up" then ups = ups + 1 end
    if w.kind == "Dropdown" and w.label == "Add a stat line" then adds = w end
end
check(ups >= 8, "up buttons drawn: " .. ups)
check(adds ~= nil, "add stat dropdown")
if adds then
    local idx; for i, l in ipairs(adds.list) do if l:find("Jump") then idx = i end end
    adds:Fire("OnValueChanged", idx)
    local has; for _, id in ipairs(T:Order()) do if id:find("^stat:") then has = true end end
    check(has, "added a stat from the dropdown")
end
UnitIsPlayer, FS.Fellowship.MemberKey = oldIsPlayer, oldMember
io.write("tooltip " .. (fails == 0 and "OK" or ("failed=" .. fails)) .. "\n")
