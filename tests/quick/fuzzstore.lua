-- Store many records built from broken packets (each under its own name), for the UI to render.
local S = LibStub("AceSerializer-3.0")
local Comm = FS.Comm
local base = Comm:BuildPacket(FS:GetMyRecord(), true, false)
local junk = { -1, 1e12, "x", string.rep("W", 300), true, {}, { 1, 2 }, { a = {} }, { "q" } }
local function Copy(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
local n = 0
for field in pairs(base) do
    if field ~= "n" and field ~= "v" and field ~= "k" and field ~= "gm" then
        for _, j in ipairs(junk) do
            n = n + 1
            local p = Copy(base); p[field] = j; p.n = "Junk" .. n .. "-" .. GetRealmName(); p.sq = n; p.ts = 1000
            pcall(Comm.HandleMessage, Comm, "S:" .. S:Serialize(p), "GUILD", "Junk" .. n .. "-TestRealm")
        end
    end
end
for field, v in pairs(base) do
    if type(v) == "table" then
        for k in pairs(v) do
            for _, j in ipairs(junk) do
                n = n + 1
                local p = Copy(base); p[field] = Copy(v); p[field][k] = j; p.n = "Junk" .. n .. "-" .. GetRealmName(); p.sq = n; p.ts = 1000
                pcall(Comm.HandleMessage, Comm, "S:" .. S:Serialize(p), "GUILD", "Junk" .. n .. "-TestRealm")
            end
        end
    end
end
local stored = 0
for name in pairs(FS.db.global.characters) do if name:find("^Junk") then stored = stored + 1 end end
io.write("fuzzstore: ", stored, " broken records stored\n")
