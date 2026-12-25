-- Forgetting characters: your own alts, other players, what others are told, and what is believed.
dofile("./load.lua")
local S = LibStub("AceSerializer-3.0")
local Comm, F, chars, g = FS.Comm, FS.Forget, FS.db.global.characters, FS.db.global
local fails, day, realm, me = 0, 86400, FS:GetRealm(), FS:GetPlayerKey()
local function check(c, m) if not c then fails = fails + 1; io.write("FAIL " .. m .. "\n") end end
IsInGuild = function() return true end
FS.db.sv = FS.db.sv or { char = {} } -- (the light mock has no saved-data file)
FS.Tracker:Snapshot()
local seq = 100
local function send(name, sender, extra)
    local p = Comm:BuildPacket(FS:GetMyRecord(), true, false)
    seq = seq + 1
    p.n, p.o, p.ts, p.sq, p.gd, p.fg = name, "Bob", time(), seq, nil, nil
    for k, v in pairs(extra or {}) do p[k] = v end
    Comm:OnCommReceived(FS.COMM_PREFIX, "S:" .. S:Serialize(p), "GUILD", sender)
end
local function K(n) return n .. "-" .. realm end

-- your own
check(not F:CanForget(FS:GetMyRecord()) and not F:Do(FS:GetMyRecord()) and chars[me], "not the character you're playing")
chars[K("Oldalt")] = { fullName = K("Oldalt"), isMyChar = true, owner = "Me", lastUpdate = time() - 5 * day, cls = "MAGE", kills = 9 }
table.insert(g.events, { kind = "level", who = K("Oldalt"), t = time() })
table.insert(FS.db.profile.pins, K("Oldalt"))
check(#Comm:AltRecords(true) == 1, "alt is sent before")
check(F:Do(chars[K("Oldalt")]), "forget an alt")
check(not chars[K("Oldalt")] and #Comm:AltRecords(true) == 0, "gone and no longer sent")
for _, e in ipairs(g.events) do check(e.who ~= K("Oldalt"), "events gone") end
for _, p in ipairs(FS.db.profile.pins) do check(p ~= K("Oldalt"), "pin gone") end
local p = Comm:BuildPacket(FS:GetMyRecord(), false, false)
check(p.fg and p.fg[1][1] == K("Oldalt"), "others are told")
check(not Comm:BuildPacket(FS:GetMyRecord(), false, true).fg, "not in alt packets")
FS.db.profile.shareAlts = false; check(not F:Payload(), "not when alts are private"); FS.db.profile.shareAlts = true
send(K("Oldalt"), "Friend", { rl = true, ts = time() - 5 * day }); check(not chars[K("Oldalt")], "an old copy doesn't come back")
g.forgotten[K("Oldalt")] = time() - 61 * day; check(not F:Payload() and not g.forgotten[K("Oldalt")], "told for 60 days")
g.forgotten[me] = time(); F:Login(); check(not g.forgotten[me], "playing it again starts over")

-- another player
send(K("Bob"), "Bob"); check(chars[K("Bob")], "Bob is there")
F:Do(chars[K("Bob")]); send(K("Bob"), "Bob"); check(not chars[K("Bob")], "stays hidden")
check(F:HiddenList()[1] == K("Bob"), "listed"); F:Unhide(K("Bob")); send(K("Bob"), "Bob"); check(chars[K("Bob")], "back after showing again")

-- a guildmate deleted an alt
local function alt(name, owner, last, isAlt) chars[K(name)] = { fullName = K(name), owner = owner, isAlt = isAlt, isMyChar = false, lastUpdate = last } end
alt("Bobalt", "Bob", time() - day, true); alt("Carol", "Carol", time() - day, true); alt("Bobnew", "Bob", time() - 5, nil)
alt("Mine", "Bob", time() - day, true); chars[K("Mine")].isMyChar = true
local list = { { K("Bobalt"), time() }, { K("Carol"), time() }, { K("Bobnew"), time() }, { K("Mine"), time() }, { me, time() }, "x", { 5 }, { K("Bob"), time() } }
send(K("Zed"), "Bob", { fg = list }); check(chars[K("Bobalt")], "someone else's name on the packet")
send(K("Bob"), "Friend", { fg = list, rl = true }); check(chars[K("Bobalt")], "not when passed on")
send(K("Bob"), "Bob", { fg = list })
check(not chars[K("Bobalt")], "Bob's alt is removed")
check(chars[K("Carol")] and chars[K("Bobnew")] and chars[K("Mine")] and chars[me] and chars[K("Bob")], "nobody else is")
alt("Bobalt", "Bob", time() - day, true)
send(K("Bob"), "Bob", { fg = { { K("Bobalt"), time() - 2 * day } } }); check(chars[K("Bobalt")], "played again since: stays")

-- backup reminder
local said = {}
local old = FS.Print; FS.Print = function(_, t) said[#said + 1] = t end
g.backupSince, g.lastBackup, g.backupAsked = nil, nil, nil
check(not FS.Backup:Remind() and g.backupSince, "counting starts now")
g.backupSince = time() - 31 * day; check(FS.Backup:Remind() and said[1]:find("yet"), "never made one")
check(not FS.Backup:Remind(), "once a week")
g.backupAsked, g.lastBackup = nil, time() - 40 * day; check(FS.Backup:Remind() and said[2]:find("40"), "40 days old")
g.backupAsked = nil; FS.db.profile.backupReminder = false; check(not FS.Backup:Remind(), "can be turned off")
FS.Print = old
io.write("forget: failed=" .. fails .. " errors=0\n")
