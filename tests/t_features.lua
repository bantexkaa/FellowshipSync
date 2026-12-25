-- Backup and restore (real AceDB, AceSerializer and LibDeflate), character card, wide pages.
package.path = "./?.lua;" .. package.path
local L = dofile("lib.lua")
local WOW, FS = L.start()
local UI = FS.UI
L.out("features")
L.seed(WOW, FS)
local function copy(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = copy(v) end return o end
local mine = FS.db.keys.char
local text

L.test("make a backup", function()
    local c = FS.db.char
    c.stats.kills, c.stats.deaths, c.stats.jumps = 1204, 17, 5000
    c.mobs = { Hogger = 12, ["Kobold Miner"] = 400 }
    c.killers = { Hogger = 5 }
    FS.db.sv.char["Alt - PvE"] = { stats = { kills = 55 }, mobs = {} }
    FS.db.global.people["Bob-PvE"] = { k = "Bob-PvE", note = "good healer", g = 3, first = time(), last = time(), met = 1 }
    FS.db.profile.bnetPassword = "hunter2secret"
    FS.db.profile.textSize = 14
    text = FS.Backup:Export()
    L.yes(text and text:match("^FSB1:%d+:%S+$"), "text")
    L.out("       size: " .. #text .. " characters")
    local d = assert(FS.Backup:Read(text))
    L.yes(d.chars[mine].stats.kills == 1204 and d.chars["Alt - PvE"].stats.kills == 55, "characters")
    for _, p in pairs(d.profiles) do L.yes(p.bnetPassword == nil, "no password") end
    L.yes(not LibStub("AceSerializer-3.0"):Serialize(FS.Backup:Collect()):find("hunter2secret", 1, true), "password nowhere")
    L.yes(not LibStub("AceSerializer-3.0"):Serialize(FS.Backup:Collect()):find("FellowshipForever", 1, true), "network key nowhere")
    for _, r in pairs(d.own) do L.yes(r.isMyChar, "only my characters") end
end)

L.test("bad text is refused", function()
    local B = FS.Backup
    for _, bad in ipairs({ "hello", "", "FSB1:12:abc", text:sub(1, -20), text:sub(1, 200) .. text:sub(210), (text:gsub("^FSB1", "FSB2")) }) do
        local d, why = B:Read(bad)
        L.yes(d == nil and type(why) == "string", "refused")
    end
    L.yes(B:Read("  " .. text:sub(1, 300) .. "\n" .. text:sub(301) .. " \n"), "line breaks are fine")
    local d = B:Collect(); d.game = "somethingelse"
    L.yes(select(2, B:Read(B:Encode(d))):find("another version"), "other game")
    d = B:Collect(); d.chars[mine].stats.kills = "x"; d.chars[mine].deathLog = 5
    local r = B:Read(B:Encode(d))
    L.yes(r.chars[mine].stats.kills == nil and r.chars[mine].deathLog == nil, "wrong kinds of values are dropped")
end)

L.test("restore window after a wipe", function()
    for k in pairs(FS.db.char.stats) do FS.db.char.stats[k] = 0 end
    FS.db.char.stats.kills = 3
    FS.db.sv.char["Alt - PvE"] = nil
    FS.db.global.people["Bob-PvE"] = nil
    FS.db.profile.textSize = 12
    local w = FS.Backup:ShowRestore()
    L.yes(not w.go:IsShown(), "no button before pasting")
    w.box:SetText("nonsense"); FS.Backup:Check()
    L.yes(not w.go:IsShown() and w.info:GetText() ~= "", "says what is wrong")
    w.box:SetText(text); FS.Backup:Check()
    L.yes(w.go:IsShown() and not w.all:IsShown(), "ready")
    WOW.reloaded = nil
    w.go:Click()
    L.yes(WOW.reloaded, "reloads")
    L.yes(FS.db.sv.char[mine].stats.kills == 1204 and FS.db.sv.char["Alt - PvE"].stats.kills == 55, "characters back")
    L.yes(FS.db.global.people["Bob-PvE"].note == "good healer", "notes back")
    L.yes(FS.db.sv.profiles.Default.textSize == 14, "settings back")
    L.yes(FS.db.sv.profiles.Default.bnetPassword == "hunter2secret", "current password kept")
    L.yes(FS.Backup:CanUndo(), "undo offered")
end)

L.test("survives logout and the next login", function()
    WOW.fire("PLAYER_LOGOUT")
    local saved = copy(FellowshipSyncDB)
    L.yes(saved.char[mine].stats.kills == 1204, "saved")
    LibStub = nil -- a fresh game: libraries and the addon load again
    WOW, FS = L.start({ before = function() FellowshipSyncDB = saved end })
    L.yes(FS.db.char.stats.kills == 1204 and FS.db.char.mobs.Hogger == 12, "loaded")
    L.yes(FS.db.profile.textSize == 14 and FS.db.global.people["Bob-PvE"], "settings and notes loaded")
    FS:ToggleUI(); WOW.run(1)
end)

L.test("newer data is kept unless you ask", function()
    FS.db.char.stats.kills = 2000
    local d = assert(FS.Backup:Read(text))
    local state; for _, r in ipairs(FS.Backup:Plan(d)) do if r.target == mine then state = r.state end end
    L.yes(state == "now", "seen as newer: " .. tostring(state))
    FS.Backup:Apply(d, {})
    L.yes(FS.db.sv.char[mine].stats.kills == 2000, "kept")
    FS.Backup:Apply(d, { all = true })
    L.yes(FS.db.sv.char[mine].stats.kills == 1204, "replaced when asked")
    FS.Backup:Undo()
    L.yes(FS.db.sv.char[mine].stats.kills == 2000 and not FS.Backup:CanUndo(), "undone")
end)

L.test("a renamed realm", function()
    local name = mine:match("^(.-) %- ")
    local d = assert(FS.Backup:Read(text))
    d.chars[name .. " - Oldrealm"], d.chars[mine] = d.chars[mine], nil
    L.yes(FS.Backup:TargetKey(d, name .. " - Oldrealm") == mine, "same name, new realm: this character")
    d.chars[name .. " - Another"] = { stats = {} }
    L.yes(FS.Backup:TargetKey(d, name .. " - Oldrealm") ~= mine, "two candidates: don't guess")
end)

L.seed(WOW, FS)
L.test("character card", function()
    local n = 0
    for _, rec in pairs(FS.db.global.characters) do
        FS.Card:Show(rec); n = n + 1
        L.yes(#FS.Card.data.tiles <= 6 and #FS.Card.data.lines <= 6 and #FS.Card:Text(rec) > 20, "data")
        if n > 25 then break end
    end
    FS.Card:Show({ fullName = "Empty-PvE" })
    L.yes(FS.Card.frame:IsShown() and #FS.Card.data.tiles == 0, "a character with nothing yet")
    FS.Card:Show(FS:GetMyRecord())
    L.yes(not FS.Card:Text(FS:GetMyRecord()):find("|c", 1, true), "plain text")
    FS.Card:Shoot(); WOW.run(0.1)
    L.yes(not FS.Card.frame.bar:IsShown() and FS.Card.sheet:IsShown(), "only the card in the picture")
    WOW.run(2)
    L.yes(FS.Card.frame.bar:IsShown() and not FS.Card.sheet:IsShown(), "everything back")
    FS.Card.frame:Hide()
    for _, cmd in ipairs({ "card", "backup", "restore" }) do FS:HandleSlash(cmd) end
    FS.Card.frame:Hide(); FS.Backup.window:Hide(); FS.W.copyFrame:Hide()
end)

L.test("forgetting an alt clears its saved data, not yours", function()
    local realm = FS:GetRealm()
    local sv, key = FS.db.sv.char, "Oldalt Smith-" .. realm
    sv["Oldalt Smith - PvE"], sv["Oldalt Jones - PvE"] = { stats = { kills = 5 } }, { stats = { kills = 6 } }
    FS.db.global.characters[key] = { fullName = key, isMyChar = true, cls = "MAGE", lastUpdate = time() }
    FS:ToggleUI(); FS.UI:OpenInspector(FS.db.global.characters[key]); WOW.run(0.2)
    L.yes(FS.Inspector.forgetBtn:IsShown(), "button")
    FS.Inspector.forgetBtn:Click()
    L.yes(FS.db.global.characters[key], "asks first")
    FS.Forget.frame.yes:Click(); WOW.run(0.2)
    L.yes(not FS.db.global.characters[key] and sv["Oldalt Smith - PvE"] == nil, "gone")
    L.yes(sv["Oldalt Jones - PvE"] and sv[FS.db.keys.char], "others kept")
    FS.UI:OpenInspector(FS:GetMyRecord()); WOW.run(0.2)
    L.yes(not FS.Inspector.forgetBtn:IsShown(), "not for the character you're playing")
    FS.UI:CloseInspector()
end)

L.test("My Records and the chooser fill a wide window", function()
    local R, D = FS.Records, FS.Dashboard
    FS.UI.MainFrame:SetSize(1600, 1000); FS.UI:SelectTab(FS.UI.modIndex.Dashboard); WOW.run(0.5)
    FS.UI:SelectTab(FS.UI.modIndex.Records); WOW.run(0.5)
    L.yes(R.clockBox:GetWidth() == 1510 and R.streakBox:GetWidth() == 1510, "clock and streak")
    L.yes(select(4, R.cards[3]:GetPoint(1)) + R.cards[3]:GetWidth() > 1508, "cards")
    L.yes(select(4, R.bars[24]:GetPoint(1)) > 1400, "hours")
    L.yes(D.settings:GetWidth() == 1540, "chooser")
    FS.UI.MainFrame:SetSize(1040, 820); WOW.run(0.5); FS.UI:Relayout()
    L.yes(R.clockBox:GetWidth() == 950 and D.settings:GetWidth() == 980, "back to the original size")
end)
L.done("features")
