dofile("./load.lua")
FS:InjectMockData()
dofile("./fuzzstore.lua")
FS:ToggleUI()
local errs, seen, n = 0, {}, 0
for name, rec in pairs(FS.db.global.characters) do
    if name:find("^Junk") then
        n = n + 1
        local ok, err = pcall(function()
            FS.UI:OpenInspector(rec)
            local ins = FS.Inspector or FS.UI.inspector
            if ins and ins.tabs and ins.tabs.buttons then for _, b in ipairs(ins.tabs.buttons) do b:Click() end end
            if FS.Nav then FS.Nav:Character(name) end
            W = FS.W; W.CharTooltip(UIParent, rec)
            FS.People:Data()
        end)
        if not ok then
            errs = errs + 1
            local where = tostring(err):match("([%w_]+%.lua:%d+)") or tostring(err)
            if not seen[where] then seen[where] = true; io.write("  ERROR ", name, ": ", tostring(err):sub(1, 200), "\n") end
        end
    end
end
io.write(string.format("inspect: %d broken profiles opened, %d errors\n", n, errs))
