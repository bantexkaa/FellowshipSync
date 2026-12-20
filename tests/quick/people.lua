dofile("./load.lua")
local P, M = FS.People, MOCK
local fails = 0
local function check(c, l) if not c then fails = fails + 1; io.write("  FAIL ", l, "\n") end end
local realm = GetRealmName()
local units = M.units
local function Unit(id, t) units[id] = t end
UnitIsPlayer = function(u) return units[u] ~= nil and units[u].npc ~= true end
UnitIsUnit = function(a, b) return a == b or (units[a] and units[a] == units[b]) end
UnitFactionGroup = function(u) local x = units[u]; local f = x and x.fac or "Horde"; return f, f end
UnitCanAttack = function(_, u) local x = units[u]; return x and x.fac == "Alliance" or false end
GetGuildInfo = function(u) local x = units[u]; if u == "player" then return "Fellowship" end return x and x.guild end
UnitClass = function(u) local x = units[u]; local c = x and x.cls or "PALADIN"; return c, c, 1 end
local now = time()
check(next(P:Data()) == nil, "starts empty")
check(FS.db.profile.people.enabled and FS.db.profile.people.seen and FS.db.profile.people.days == 30, "defaults on, 30 days")

-- crossing paths
Unit("target", { name = "Thrall", level = 40, guild = "Orgrimmar Elite", cls = "SHAMAN" })
P:OnEvent("PLAYER_TARGET_CHANGED")
local key = "Thrall-" .. realm
if GAME == "forever" then key = "Thrall-" .. realm end
local rec = P:Data()[key]
check(rec and rec.met == 1 and rec.seen == 1 and rec.lvl == 40 and rec.guild == "Orgrimmar Elite" and rec.cls == "SHAMAN", "seen: logged with level, guild, class")
P:OnEvent("PLAYER_TARGET_CHANGED")
check(rec.met == 1 and rec.seen == 1, "seeing again right away isn't a new meeting")
-- me and NPCs are never logged
Unit("mouseover", units.player); P:OnEvent("UPDATE_MOUSEOVER_UNIT")
Unit("mouseover", { name = "Kobold", npc = true }); P:OnEvent("UPDATE_MOUSEOVER_UNIT")
local n = 0 for _ in pairs(P:Data()) do n = n + 1 end
check(n == 1, "not me, not NPCs: " .. n)
-- grouping: once per time you group
Unit("party1", { name = "Jaina", level = 38, cls = "MAGE" })
GetNumGroupMembers = function() return 1 end
P:OnEvent("GROUP_ROSTER_UPDATE"); P:OnEvent("GROUP_ROSTER_UPDATE")
local j = P:Data()["Jaina-" .. realm]
check(j and j.g == 1, "grouped counted once per group")
GetNumGroupMembers = function() return 0 end; P:OnEvent("GROUP_ROSTER_UPDATE")
GetNumGroupMembers = function() return 1 end; P:OnEvent("GROUP_ROSTER_UPDATE")
check(j.g == 2, "grouped again later: 2")
-- trade
Unit("npc", { name = "Rexxar", level = 30, cls = "HUNTER" })
P:OnEvent("TRADE_SHOW")
check(P:Data()["Rexxar-" .. realm] and P:Data()["Rexxar-" .. realm].tr == 1, "trade logged")
-- whisper, with realm suffix in the sender name
P:OnEvent("CHAT_MSG_WHISPER", "hi!", "Jaina-" .. (GetNormalizedRealmName and GetNormalizedRealmName() or realm), "", "", "", "", 0, 0, "", 0, 1, "Player-1-55")
check(j.w == 1, "whisper matched to the same person")
P:OnEvent("CHAT_MSG_WHISPER_INFORM", "yo", "Jaina", "", "", "", "", 0, 0, "", 0, 2, "Player-1-55")
check(j.w == 1, "one conversation counts once")
-- killed by an enemy player
Unit("target", { name = "Varian", level = 60, fac = "Alliance", cls = "WARRIOR" })
P:OnEvent("PLAYER_TARGET_CHANGED")
local v = P:Data()["Varian-" .. realm]
check(v and v.enemy, "enemy flagged")
P:OnEvent("PLAYER_DEAD")
check(v.kill == 1, "killed you")
-- remember
units.mouseover = nil
FS:HandleSlash("remember Sold me a Wand  ")
check(v.ink and v.note == "Sold me a Wand", "remember target with note (case kept)")
-- tooltip: removed in 3.13.8
check(P.AddTooltip == nil and P.HookTooltip == nil, "no game tooltip lines")
-- expiry
rec.last = now - 31 * 86400
j.last = now - 31 * 86400
v.last = now - 400 * 86400
local removed = P:Tidy()
check(P:Data()[key] == nil, "crossed paths only: gone after 30 days")
check(P:Data()["Jaina-" .. realm], "grouped: kept 3x longer")
check(P:Data()["Varian-" .. realm], "kept: never removed")
-- cap
for i = 1, 3100 do P:Data()["Extra" .. i .. "-" .. realm] = { k = "Extra" .. i .. "-" .. realm, last = now - i, met = 1, seen = 1 } end
P:Tidy()
local c = 0 for _, r in pairs(P:Data()) do if not r.ink then c = c + 1 end end
check(c == 3000, "pencilled capped at 3000: " .. c)
-- list filters and UI
check(#P:List("kept") == 1 and #P:List("enemies") == 1, "filters")
check(#P:List("all", "zzznobody") == 0 and #P:List("all", "wand") == 1, "search by note")
FS:ToggleUI()
local view = FS.FellowshipUI
if FS.UI.SelectTab then FS.UI:SelectTab(8) end
view.current = "people"; view:Refresh()
check(view.peopleList.lastRows and #view.peopleList.lastRows > 0, "people page lists rows")
view.peopleSel = "Varian-" .. realm; view:Refresh()
view.peopleCard.keep:Click(); check(not v.ink, "Stop keeping")
view.peopleCard.forget:Click(); check(P:Data()["Varian-" .. realm] == nil, "Forget")
for _, id in ipairs({ "kept", "grouped", "enemies", "all" }) do view.peopleTabs:Select(id) end
-- disabled: nothing logged
FS.db.profile.people.enabled = false
Unit("target", { name = "Sylvanas", level = 60 }); P:OnEvent("PLAYER_TARGET_CHANGED")
check(P:Data()["Sylvanas-" .. realm] == nil, "off: nothing logged")
io.write(fails == 0 and "people OK\n" or ("people FAILS " .. fails .. "\n"))
