dofile("./load.lua")
local N, M = FS.Notify, MOCK
local fails = 0
local function check(c, l) if not c then fails = fails + 1; io.write("  FAIL ", l, "\n") end end
local n = FS.db.profile.notify
check(n.announce == false, "off by default")
-- migration: someone who had it on gets it switched off once
n.chatReset312 = nil; n.announce = true
N:QuietChatOnce()
check(n.announce == false and n.chatReset312, "switched off once")
n.announce = true; N:QuietChatOnce()
check(n.announce == true, "only once: their new choice is kept")
-- sending
local sent = {}
C_ChatInfo = C_ChatInfo or {}; C_ChatInfo.SendChatMessage = function(t, ch) table.insert(sent, t) end
local function flush() for i = 1, 50 do local t = table.remove(M.timers, 1); if not t then break end t.fn() end end
local me = FS:GetPlayerKey()
N:OnEvent({ mine = true, kind = "level", who = me, v = FS:MaxLevel(), t = time() }); flush()
check(#sent == 1, "max level announced: " .. #sent)
N:OnEvent({ mine = true, kind = "legacy", who = me, a = "X", t = time() })
n.ann.legacy = true; N.lastAuto = time() - 10
N:OnEvent({ mine = true, kind = "legacy", who = me, a = "X", t = time() }); flush()
check(#sent == 1, "cooldown holds back the next one: " .. #sent)
-- boss dedupe
N.lastAuto = 0; n.ann.boss = "all"
N:WatchChat()
N.chatWatch:Fire("OnEvent", "CHAT_MSG_GUILD", "[FellowshipSync] Bob defeated Ragnaros for the first time!", "Bob-TestRealm")
N:OnEvent({ mine = true, kind = "boss", who = me, a = "Ragnaros", t = time() }); flush()
check(#sent == 1, "groupmate already announced it: skipped (" .. #sent .. ")")
N.lastAuto = 0
N:OnEvent({ mine = true, kind = "boss", who = me, a = "Onyxia", t = time() }); flush()
check(#sent == 2, "nobody announced Onyxia: sent (" .. #sent .. ")")
io.write(fails == 0 and "quietchat OK\n" or ("quietchat FAILS " .. fails .. "\n"))
