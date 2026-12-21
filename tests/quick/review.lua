-- 3.13.10 review fixes: each check failed before the fix.
dofile("./load.lua")
local S = LibStub("AceSerializer-3.0")
local Comm, T = FS.Comm, FS.Tracker
local fails = 0
local function check(c, m) if not c then fails = fails + 1; io.write("FAIL " .. m .. "\n") end end
local realm, chars, day = FS:GetRealm(), FS.db.global.characters, 86400
IsInGuild = function() return true end
GetGuildInfo = function(u) return "MyGuild", "Officer", 1 end
local seq = 100
local function pkt(name, extra)
    local p = Comm:BuildPacket(FS:GetMyRecord(), true, false)
    seq = seq + 1
    p.n, p.o, p.ts, p.sq, p.gd = name, "Someone", time(), seq, nil
    for k, v in pairs(extra or {}) do p[k] = v end
    return "S:" .. S:Serialize(p)
end
local function send(name, dist, sender, extra) Comm:OnCommReceived(FS.COMM_PREFIX, pkt(name, extra), dist, sender) end

-- first /played on an old character is history, not this week
local function milestones() local n = 0; for _, e in ipairs(FS.db.global.events) do if e.a == "playtime" then n = n + 1 end end return n end
T:TIME_PLAYED_MSG(nil, 40 * day, 3600); T:Snapshot()
check(FS:GetMyRecord().wk.playtime < 60, "first week playtime " .. tostring(FS:GetMyRecord().wk.playtime))
check(milestones() == 0, "no playtime milestone from history")
-- ... and time spent online counts, in total and this week
local ot, og = time, GetTime
time = function(t) if t then return ot(t) end return ot() + 7200 end
GetTime = function() return og() + 7200 end
T:Snapshot()
check(math.abs(FS:GetMyRecord().playtime - 40 * day - 7200) < 60, "session counted in playtime")
check(math.abs(FS:GetMyRecord().wk.playtime - 7200) < 60, "session counted this week")
time, GetTime = ot, og
-- late statistics on a new character; a character from an older version keeps counting as before
local c = FS.db.char
c.statSeen, c.stats.kills = {}, 3
local base = c.week.base.kills or 0
T:FirstReading("kills", 50000); check(c.week.base.kills == base + 49997, "late statistic moves the week's start")
T:FirstReading("kills", 60000); check(c.week.base.kills == base + 49997, "only the first reading")
c.statSeen = nil; c.milestonesInit = true
T:FirstReading("quests", 9000); check((c.week.base.quests or 0) < 9000, "known character unchanged")

-- who may send what
send("Stranger-" .. realm, "WHISPER", "Stranger-" .. realm); check(not chars["Stranger-" .. realm], "whispered data refused")
send("Bob-" .. realm, "GUILD", "Mallory-" .. realm); check(not chars["Bob-" .. realm], "stats under someone else's name refused")
send("Bob-" .. realm, "GUILD", "Bob-" .. realm); check(chars["Bob-" .. realm], "own stats accepted")
send("BobAlt-" .. realm, "GUILD", "Bob-" .. realm, { alt = true }); check(chars["BobAlt-" .. realm], "alts accepted")
send("Friend-" .. realm, "GUILD", "Bob-" .. realm, { rl = true, h = 1 }); check(chars["Friend-" .. realm], "bridged friends accepted")
if FS.IS_FOREVER then send("Ann Stormborn-" .. realm, "GUILD", "Ann"); check(chars["Ann Stormborn-" .. realm], "surname left out by the game") end

-- guild view
local function inView(key) for _, r in ipairs(FS:GetFilteredCharacters("guild")) do if r.fullName == key then return true end end return false end
chars["Bob-" .. realm].guildName = "MyGuild"; check(inView("Bob-" .. realm), "guildmate shown")
chars["Bob-" .. realm].guildName = "Other"; check(not inView("Bob-" .. realm), "member of another guild hidden")
IsInGuild = function() return false end
chars["Bob-" .. realm].guildName = "MyGuild"; check(not inView("Bob-" .. realm), "nobody when you have no guild")
check(inView(FS:GetPlayerKey()), "you still show")
IsInGuild = function() return true end

-- guild tools stay in the guild
FS.Officer.AmIOfficer = function() return true end
FS.Officer:Create("notice", { text = "secret" })
local texts = Comm:BuildRound(true, false)
local function decode(t)
    if t:sub(1, 2) == "D:" then local LD = LibStub("LibDeflate"); t = "S:" .. LD:DecompressDeflate(LD:DecodeForWoWAddonChannel(t:sub(3))) end
    local ok, p = S:Deserialize(t:sub(3)); return ok and p
end
local g, f = decode(texts[1]), decode(texts.friends[1])
check(g and g.gd, "guild gets the notices"); check(f and not f.gd and f.n == g.n and f.sq == g.sq, "friends don't")
check(#texts == #texts.friends, "same number of characters for friends")
-- a guildmate whose packet came over Battle.net first: the notices still arrive
FS.Officer.IsOfficerName = function() return true end
FS.Officer.IsLeaderName = function() return false end
local gd = { g = "MyGuild", o = { { id = "n1", type = "notice", t = time(), u = time(), text = "hi" } } }
local raw = pkt("Cat-" .. realm, { gd = gd })
Comm:HandleMessage(raw, "BNET", nil, 77); check(not FS.Officer:Store().objects.n1, "never over Battle.net")
Comm:OnCommReceived(FS.COMM_PREFIX, raw, "GUILD", "Cat-" .. realm); check(FS.Officer:Store().objects.n1, "notice read from the second copy")
check(chars["Cat-" .. realm].inGuild, "and marked as guildmate")
-- officer ranks: leader only, no disguises, no future dates
local function ingest(o) FS.Officer:Ingest({ g = "MyGuild", o = { o } }, "Cat-" .. realm) end
ingest({ id = "ranks", type = "notice", t = time(), u = time(), ranks = { 1, 5 } }); check(not FS.Officer:OfficerRanks()[5], "ranks in disguise refused")
ingest({ id = "ranks", type = "ranks", t = time(), u = time(), ranks = { 1, 5 } }); check(not FS.Officer:OfficerRanks()[5], "ranks from an officer refused")
ingest({ id = "n2", type = "notice", t = time(), u = time() + 9e7, text = "x" }); check(not FS.Officer:Store().objects.n2, "future-dated item refused")
ingest({ id = "n1", type = "poll", t = time(), u = time() + 60, q = "x" }); check(FS.Officer:Store().objects.n1.type == "notice", "an item keeps its kind")
FS.Officer.IsLeaderName = function() return true end
ingest({ id = "ranks", type = "ranks", t = time(), u = time(), ranks = { 1, 5 } }); check(FS.Officer:OfficerRanks()[5], "the leader can")

-- events from a fast clock
local ev = { kind = "boss", who = "Bob-" .. realm, t = time() + 365 * day, a = "X" }
local n = #FS.db.global.events
FS:AddEvent({ kind = ev.kind, who = ev.who, t = ev.t, a = ev.a }, true)
FS:AddEvent({ kind = ev.kind, who = ev.who, t = ev.t, a = ev.a }, true)
check(#FS.db.global.events == n + 1, "counted once"); check(FS.db.global.events[1].t <= time() + 300, "not in the future")

-- deathroll with and without the surname
RANDOM_ROLL_RESULT = "%s rolls %d (%d-%d)"
FS.Games:StartDeathroll("Zed Stormborn", 100, ""); FS.Games:CHAT_MSG_SYSTEM(nil, "Zed rolls 55 (1-100)"); check(#FS.Games.dr.rolls == 1, "chat without surname")
FS.Games:StartDeathroll("Zed", 100, ""); FS.Games:CHAT_MSG_SYSTEM(nil, "Zed Stormborn rolls 55 (1-100)"); check(#FS.Games.dr.rolls == 1, "typed without surname")
FS.Games:StartDeathroll("Zed", 100, ""); FS.Games:CHAT_MSG_SYSTEM(nil, "Zedd rolls 55 (1-100)"); check(#FS.Games.dr.rolls == 0, "someone else ignored")

-- values the game hides: using one as a yes/no raises an error in the game, so they must be filtered first.
-- (Plain Lua can't forbid the test itself; a hidden value must at least never count as "yes".)
local SECRET = {}
issecretvalue = function(v) return v == SECRET end
FS.db.profile.tooltip.enabled = true
UnitIsPlayer, UnitIsUnit = function() return true end, function() return SECRET end
FS.Fellowship.MemberKey = function() return "Bob-" .. realm end
local added = 0
local tt = { GetUnit = function() return "Bob", "mouseover" end, AddLine = function() added = added + 1 end, AddDoubleLine = function() added = added + 1 end, Show = function() end }
check(pcall(FS.Tooltip.AddUnit, FS.Tooltip, tt) and added > 0, "hidden 'is it you' in the tooltip")
FS.db.profile.tooltip.who = "guild"; added = 0
FS.Tooltip:AddUnit(tt); check(added > 0, "guildmates only: guildmate")
GetGuildInfo = function(u) return u == "player" and "MyGuild" or "Other" end
added = 0; FS.Tooltip:AddUnit(tt); check(added == 0, "guildmates only: others get nothing, not even the met line")
io.write("review " .. (fails == 0 and "OK" or ("failed=" .. fails)) .. "\n")
