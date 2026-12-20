-- Click through everything; time each page with a large network; report errors.
local ok, err = pcall(dofile, "./load.lua")
if not ok then io.write("LOAD FAIL ", tostring(err), "\n") os.exit(1) end
local M, UI = MOCK, FS.UI
local errors, timings = {}, {}
local function try(label, fn)
    local t0 = os.clock()
    local ok2, e = xpcall(fn, debug.traceback)
    local ms = (os.clock() - t0) * 1000
    if not ok2 then table.insert(errors, label .. ": " .. tostring(e):gsub("\n.*", "")) end
    return ms
end
local SIZE = tonumber(os.getenv("SIZE") or "1000")
try("mock data", function() FS:InjectMockData() end)
if os.getenv("FUZZ") then try("fuzz records", function() dofile("./fuzzstore.lua") end) end
-- grow to a large network by cloning the sample players
local chars = FS.db.global.characters
local base = {}
for name, r in pairs(chars) do if r.isMock then table.insert(base, r) end end
local n = 0
local function copy(v) if type(v) ~= "table" then return v end local t = {} for k, x in pairs(v) do t[k] = copy(x) end return t end
while n < SIZE - #base and #base > 0 do
    for _, r in ipairs(base) do
        n = n + 1
        local c = copy(r)
        c.fullName = r.fullName:gsub("%-", "X" .. n .. "-")
        c.owner = (r.owner or "x") .. (n % 37)
        chars[c.fullName] = c
        if n >= SIZE - #base then break end
    end
end
local total = 0 for _ in pairs(chars) do total = total + 1 end
try("open window", function() FS:ToggleUI() end)
for _, scope in ipairs({ "solo", "guild", "network", "netaccs" }) do
    try("scope " .. scope, function() UI:SetScope(scope) end)
    for i, v in ipairs(UI.VIEWS) do
        local mod = FS[v.mod]
        local ms = try(v.mod .. " (" .. scope .. ")", function() UI:SelectTab(i) end)
        timings[v.mod .. " [" .. scope .. "]"] = ms
        local tabs = mod and mod.tabs and mod.tabs.buttons
        for _, b in ipairs(tabs or {}) do
            local ms2 = try(v.mod .. "." .. tostring(b.id) .. " (" .. scope .. ")", function() b:Click() end)
            timings[v.mod .. "." .. tostring(b.id) .. " [" .. scope .. "]"] = ms2
        end
    end
end
try("help button on every page", function()
    for i in ipairs(UI.VIEWS) do UI:SelectTab(i); UI.helpButton:Fire("OnEnter") end
end)
try("options mode bar", function()
    UI:SelectTab(UI.modIndex.Options)
    FS.Options.modeButton:Click(); assert(FS.db.profile.optionsMode == "advanced", "advanced")
    FS.Options.modeButton:Click(); assert(FS.db.profile.optionsMode == "simple", "simple")
end)
try("scrolling draws the right rows", function()
    UI:SetScope("network"); FS.Combat.current = "kills"; UI:SelectTab(UI.modIndex.Combat)
    local list = FS.Combat.charList
    local scroll = list.scroll
    local drawnAtTop = #list.pool
    scroll.GetVerticalScroll = function() return 24 * 100 end
    list:RenderWindow()
    assert(list.pool[1].index == 101, "first visible row after scrolling: " .. tostring(list.pool[1].index))
    assert(#list.pool <= 45 and drawnAtTop <= 45, "only visible rows drawn: " .. #list.pool)
    scroll.GetVerticalScroll = nil
    list:RenderWindow()
    assert(list.pool[1].index == 1, "back to the top")
end)
try("week mode", function() UI:SetTimeMode("week"); UI:SelectTab(1); UI:SetTimeMode("all") end)
try("inspector", function() for _, r in pairs(chars) do UI:OpenInspector(r) break end; UI:CloseInspector() end)
try("options", function()
    UI:SelectTab(UI.modIndex.Options)
    FS.db.profile.optionsMode = "advanced"; FS.Options:ApplyMode()
    for _, t in ipairs(FS.Options.fullTabs or {}) do FS.Options.tabGroup:SelectTab(t.value) end
    FS.db.profile.optionsMode = "simple"; FS.Options:ApplyMode()
end)
timings["global search 'a'"] = try("search", function() UI.globalSearch:SetText("ka") end)
try("share/export", function() UI:SelectTab(UI.modIndex.Combat); FS.Share:ShareCurrent(); FS.Share:ExportCurrent() end)
try("debug report", function() FS.Diag:Report() end)
try("setup guide", function() FS.Setup:Show(); for i = 2, 5 do FS.Setup:Go(i) end; FS.Setup:Finish(true) end)
try("snapshot", function() FS.Tracker:Snapshot() end)
timings["snapshot (milestones etc.)"] = try("snapshot2", function() FS.Tracker:Snapshot() end)
timings["sync packet build"] = try("packet", function() FS.Comm:BuildPacket(FS:GetMyRecord()) end)
io.write(string.format("game=%s characters=%d errors=%d\n", FS.GAME, total, #errors))
for _, e in ipairs(errors) do io.write("  ERROR ", e, "\n") end
if os.getenv("TIMES") then
    local list = {}
    for k, v in pairs(timings) do list[#list + 1] = { k, v } end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    for i = 1, math.min(tonumber(os.getenv("TIMES")) or 20, #list) do io.write(string.format("  %7.1f ms  %s\n", list[i][2], list[i][1])) end
end
