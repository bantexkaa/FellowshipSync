dofile("./load.lua")
local M = MOCK
local c = FS.db.char
-- What AceDB does at logout: remove per-character lists that are still empty (= their default).
local removed = {}
for k, v in pairs(FS.db.defaults.char) do
    if type(v) == "table" and type(c[k]) == "table" and next(c[k]) == nil then c[k] = nil; removed[#removed + 1] = k end
end
FS.db.defaults = nil -- AceDB's RegisterDefaults(nil) also drops the defaults table
local ok, err = pcall(function() FS.Tracker:PLAYER_LOGOUT() end)
io.write(string.format("%s (%d empty lists removed first: %s)\n", ok and "logout ok" or ("logout FAIL " .. tostring(err)),
    #removed, table.concat(removed, ", "):sub(1, 70)))
