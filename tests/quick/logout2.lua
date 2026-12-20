-- Harsher logout: AceDB strips empty default tables from char, global AND profile, then we save.
dofile("./load.lua")
local db = FS.db
-- play a little first so things are populated
FS.Tracker:Snapshot()
local function Strip(section, defaults)
    local n = 0
    for k, v in pairs(defaults) do
        if type(v) == "table" and type(section[k]) == "table" and next(section[k]) == nil then section[k] = nil; n = n + 1
        elseif type(v) ~= "table" and section[k] == v then section[k] = nil end
    end
    return n
end
local d = db.defaults
local n = Strip(db.char, d.char) + Strip(db.global, d.global) + Strip(db.profile, d.profile)
db.defaults = nil
FS.Tracker.loggedOut = nil
local ok, err = pcall(function() FS.Tracker:PLAYER_LOGOUT() end)
io.write(ok and ("logout2 ok (" .. n .. " stripped)\n") or ("logout2 FAIL " .. tostring(err) .. "\n"))
