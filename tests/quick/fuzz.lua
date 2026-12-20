-- Malformed packets from other players must never raise an error.
dofile("./load.lua")
local S = LibStub("AceSerializer-3.0")
local Comm = FS.Comm
local SEQ = 0
local function Send(p)
    SEQ = SEQ + 1
    if p.sq == nil or type(p.sq) == "number" then p.sq = SEQ end
    if p.ts == nil or type(p.ts) == "number" then p.ts = 1000 end
    Comm.seen = {}
    return Comm:HandleMessage("S:" .. S:Serialize(p), "GUILD", "Fuzzy-TestRealm")
end
local base = Comm:BuildPacket(FS:GetMyRecord(), true, false)
base.n = "Fuzzy-" .. GetRealmName()
local junk = { 1, -1, 0/0 ~= 0/0 and 1e308 or 1, "x", string.rep("A", 5000), true, false, {}, { 1, 2, 3 }, { a = { b = {} } },
               { "x", "y" }, { [1] = {}, [2] = "z" }, -1e12 }
local errors, runs, seen = 0, 0, {}
local function Try(p, label)
    runs = runs + 1
    local ok, err = pcall(Send, p)
    if not ok then
        errors = errors + 1
        local where = tostring(err):match("([%w_]+%.lua:%d+)") or tostring(err)
        if not seen[where] then seen[where] = true; io.write("  ERROR ", label, ": ", tostring(err):sub(1, 160), "\n") end
    end
end
local function Copy(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
-- every top-level field replaced by every kind of junk
for field in pairs(base) do
    for i, j in ipairs(junk) do
        local p = Copy(base); p[field] = j
        Try(p, field .. "=" .. type(j) .. i)
    end
end
-- nested fields of table-valued entries
for field, v in pairs(base) do
    if type(v) == "table" then
        for k in pairs(v) do
            for i, j in ipairs(junk) do
                local p = Copy(base); p[field] = Copy(v); p[field][k] = j
                Try(p, field .. "." .. tostring(k) .. "=" .. type(j) .. i)
            end
        end
    end
end
-- other packet kinds
for _, extra in ipairs({ { lv = { 1, 2, 3 } }, { lv = "x" }, { lv = { 1411, 0.5, 0.5, {}, {}, {} } }, { ap = "x" }, { ap = { {}, {}, {} } },
                         { fs = "x" }, { fs = { a = "b" } }, { sn = { x = "y" } }, { sn = "z" }, { ev = { {}, "x" } }, { alt = true, ap = { 1, 2 } } }) do
    local p = Copy(base)
    for k, v in pairs(extra) do p[k] = v end
    Try(p, "extra")
end
-- raw garbage
for _, raw in ipairs({ "", "S:", "D:", "D:@@@@", "S:^1^T^N1^", "hello", string.rep("S:^", 300) }) do
    runs = runs + 1
    local ok, err = pcall(Comm.HandleMessage, Comm, raw, "GUILD", "Fuzzy-TestRealm")
    if not ok then errors = errors + 1; io.write("  ERROR raw ", raw:sub(1, 20), ": ", tostring(err):sub(1, 160), "\n") end
end
io.write(string.format("fuzz: %d packets, %d errors\n", runs, errors))
FS.db.global.characters["Fuzzy-" .. GetRealmName()] = nil
local p = Copy(base); Send(p)
io.write(FS.db.global.characters["Fuzzy-" .. GetRealmName()] and "  valid packet accepted (fuzz reached the real code)\n" or "  NOTE: valid packet rejected - fuzz only tested the gate\n")
