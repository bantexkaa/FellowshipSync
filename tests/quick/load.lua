-- Loads the addon the way the game does, for the game in $GAME.
dofile("./mock.lua")
local M = MOCK
local DIR = os.getenv("ADDON") or "../.."
local TOCS = { retail = "FellowshipSync.toc", forever = "FellowshipSync_Camelot.toc", era = "FellowshipSync_Vanilla.toc",
               tbc = "FellowshipSync_TBC.toc", mists = "FellowshipSync_Mists.toc" }
local addonTable = {}
for line in io.open(DIR .. "/" .. TOCS[M.game]):read("a"):gmatch("[^\r\n]+") do
    if not line:match("^#") and line:match("%.lua$") and not line:match("^Libs") then
        local chunk = assert(loadfile(DIR .. "/" .. line:gsub("\\", "/")))
        chunk("FellowshipSync", addonTable)
    end
end
FS = addonTable.FellowshipSync
if FS.OnInitialize then FS:OnInitialize() end
if FS.OnEnable then FS:OnEnable() end
M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.RunTimers(2)
return FS
