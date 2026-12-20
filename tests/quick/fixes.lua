dofile("./load.lua")
local fails = 0
local function check(c, l) if not c then fails = fails + 1; io.write("  FAIL ", l, "\n") end end
local S = LibStub("AceSerializer-3.0")
local Comm, F, O = FS.Comm, FS.Fellowship, FS.Officer
local realm = GetRealmName()
local seq = 0
local function Packet(name, extra)
    local p = Comm:BuildPacket(FS:GetMyRecord(), true, false)
    seq = seq + 1
    p.n, p.sq, p.ts = name, seq, 1000 + seq
    for k, v in pairs(extra or {}) do p[k] = v end
    return "S:" .. S:Serialize(p)
end

-- 1. Officer data: only from the real sender over the guild channel
local s = O:Store()
local before = 0 for _ in pairs(s.objects or {}) do before = before + 1 end
local gd = { g = O:GuildName(), o = { { id = "notice:fake", type = "notice", text = "Free gold!", author = "Leader-" .. realm, t = time(), u = time() } } }
O.Member = function(_, name) if FS.ShortName(name) == "Leader" then return { rankIndex = 0 } end return { rankIndex = 5 } end
Comm:HandleMessage(Packet("Leader-" .. realm, { gd = gd }), "GUILD", "Mallory-" .. realm)
check(not s.objects["notice:fake"], "spoofed officer notice (wrong sender) ignored")
Comm:HandleMessage(Packet("Leader-" .. realm, { gd = gd }), "BNET", nil, 77)
check(not s.objects["notice:fake"], "officer notice via Battle.net ignored")
Comm:HandleMessage(Packet("Leader-" .. realm, { gd = gd, rl = 1 }), "GUILD", "Leader-" .. realm)
check(not s.objects["notice:fake"], "relayed officer notice ignored")
Comm:HandleMessage(Packet("Leader-" .. realm, { gd = gd }), "GUILD", "Leader-" .. realm)
check(s.objects["notice:fake"] ~= nil or O:GuildName() == nil, "real officer notice accepted")

-- 2. Password network: unverified Battle.net friend can't inject
FS.db.profile.bnetPassword = "secret"
Comm.verified = {}
Comm:HandleMessage(Packet("Stranger-" .. realm), "BNET", nil, 4242)
check(FS.db.global.characters["Stranger-" .. realm] == nil, "unverified friend ignored with a password")
Comm.verified[4242] = true
Comm:HandleMessage(Packet("Stranger-" .. realm), "BNET", nil, 4242)
check(FS.db.global.characters["Stranger-" .. realm] ~= nil, "verified friend accepted")
FS.db.profile.bnetPassword = ""

-- 3. Long custom wager ids survive syncing
local longId = "Kima Stormborn-CAMWOW EU4 Realm 5 PvE:1795985233:3"
Comm:HandleMessage(Packet("Better-" .. realm, { bt = { { longId, "Yes", 50, time() } } }), "GUILD", "Better-" .. realm)
local r = FS.db.global.characters["Better-" .. realm]
check(r and r.bets[1] and r.bets[1].w == longId, "long wager id kept: " .. tostring(r and r.bets[1] and r.bets[1].w))

-- 4. Manual wager bettable during the cutoff; stat wager not
FS.db.char.week.resetAt = time() + 3600
table.insert(FS.db.global.customWagers, { id = "manual:1", kind = "manual", q = "Who wins?", opts = { "A", "B" }, creator = FS:GetPlayerKey() })
F.IsOfficer = function() return true end
local ok = F:PlaceBet("manual:1", "A", 10)
check(ok, "manual wager bet during the last day")
local ok2 = F:PlaceBet("stat:kills:1", FS:GetPlayerKey(), 10)
check(not ok2, "weekly wager closed during the last day")

-- 5. Marks carry: balance survives history trimming, and others see the same number
FS.db.char.week.resetAt = time() + 5 * 86400
FS.db.global.bets = {}
FS.db.global.marksCarry = 0
for i = 1, 70 do
    FS.db.global.wagerResults["w" .. i] = { winner = "nobody", at = time() }
    table.insert(FS.db.global.bets, { w = "w" .. i, pick = "x", amt = 1, t = i })
end
local full = F:Balance(FS.Tracker:AccountLabel())
F:PlaceBet("w71", "x", 1); FS.db.global.wagerResults["w71"] = { winner = "nobody", at = time() }
local after = F:Balance(FS.Tracker:AccountLabel())
check(#FS.db.global.bets <= 61 and after == full, "trimmed history keeps balance: " .. full .. " vs " .. after)
FS.Tracker:Snapshot()
local p = Comm:BuildPacket(FS:GetMyRecord(), true, false)
p.n = "Twin-" .. realm; p.o = "OtherAccount"; seq = seq + 1; p.sq = seq; p.ts = 5000
Comm:HandleMessage("S:" .. S:Serialize(p), "GUILD", "Twin-" .. realm)
check(F:Balance("OtherAccount") == after, "others see the same balance: " .. F:Balance("OtherAccount") .. " vs " .. after)

-- 6. Guild bank: reopening hours later doesn't recount
local log = { { "deposit", "Gilda", 5000, 0, 0, 0, 1 } }
GetNumGuildBankMoneyTransactions = function() return #log end
GetGuildBankMoneyTransaction = function(i) return unpack(log[i]) end
O:GUILDBANKLOG_UPDATE()
local bank = O:Store().bank
local t1 = bank.totals.Gilda
local realTime = time
for _, shift in ipairs({ 1500, 3000, 5000, 7300 }) do
    time = function() return realTime() + shift end
    log[1][7] = 1 + math.floor(shift / 3600)
    O:GUILDBANKLOG_UPDATE()
end
time = realTime
check(t1 == 5000 and bank.totals.Gilda == 5000, "deposit counted once: " .. tostring(bank.totals.Gilda))
table.insert(log, { "deposit", "Gilda", 5000, 0, 0, 0, 0 })
log[1][7] = 30
O:GUILDBANKLOG_UPDATE()
check(bank.totals.Gilda == 10000, "a second deposit of the same amount later counts: " .. tostring(bank.totals.Gilda))

-- 7. Sort and rank arrows per board
local C = FS.Combat or FS.UI.VIEWS and nil
FS:ToggleUI()
local combat = FS.Combat
if combat and combat.charList then
    combat.current = "deaths"; combat:Refresh()
    local id1 = combat.charList.id
    combat.current = "kills"; combat:Refresh()
    check(combat.charList.id ~= id1, "each combat board has its own sort / arrow memory")
end

-- 8. Guild name kept while the game hasn't loaded it
local me = FS:GetMyRecord()
me.guildName = "Fellowship"
IsInGuild = function() return true end
local realInfo = GetGuildInfo
GetGuildInfo = function() return nil end
FS.Tracker:Snapshot()
check(FS:GetMyRecord().guildName == "Fellowship", "guild name kept")
GetGuildInfo = realInfo

-- 9. Kill list trimmed at logout
local c = FS.db.char
for i = 1, 3500 do c.mobs["Mob" .. i] = i end
FS.Tracker:TrimMobs()
local n = 0 for _ in pairs(c.mobs) do n = n + 1 end
check(n == 3000 and c.mobs["Mob3500"] and not c.mobs["Mob1"], "kill list trimmed to the 3000 most killed: " .. n)

-- 10. Errors inside People are noted for /fsync debug
FS.Diag:Note("test error")
check(FS.Diag:Report():find("test error", 1, true), "caught errors in the debug report")
io.write(fails == 0 and "fixes OK\n" or ("fixes FAILS " .. fails .. "\n"))
