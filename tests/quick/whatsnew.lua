dofile("./load.lua")
local fails = 0
local function check(c, l) if not c then fails = fails + 1; io.write("  FAIL ", l, "\n") end end
local Sh, g = FS.Share, FS.db.global
FS.WHATS_NEW["9.9.9"] = { "Test note" }
local realV = FS.VERSION
FS.VERSION = "9.9.9"; g.lastVersion = "9.9.8"; g.hideWhatsNew = nil
Sh:CheckWhatsNew()
check(Sh.whatsNew and Sh.whatsNew:IsShown(), "shown after an update")
Sh.whatsNew.never:Click()
check(g.hideWhatsNew == true and not Sh.whatsNew:IsShown(), "Don't show again")
FS.VERSION = "9.9.10"; FS.WHATS_NEW["9.9.10"] = { "Another" }
Sh:CheckWhatsNew()
check(not Sh.whatsNew:IsShown() and g.lastVersion == "9.9.10", "stays hidden, version still recorded")
FS:HandleSlash("whatsnew")
check(Sh.whatsNew:IsShown(), "/fsync whatsnew shows it anyway")
Sh.whatsNew:Hide()
g.hideWhatsNew = nil
FS.VERSION = "9.9.11"; FS.WHATS_NEW["9.9.11"] = { "Third" }
Sh:CheckWhatsNew()
check(Sh.whatsNew:IsShown(), "turned back on: shown again")
FS.VERSION = realV
io.write(fails == 0 and "whatsnew OK\n" or ("whatsnew FAILS " .. fails .. "\n"))
