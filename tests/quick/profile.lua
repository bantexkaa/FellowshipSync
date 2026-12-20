dofile("./load.lua")
local UI = FS.UI
FS:InjectMockData()
local chars = FS.db.global.characters
local base = {}
for _, r in pairs(chars) do if r.isMock then base[#base + 1] = r end end
local function copy(v) if type(v) ~= "table" then return v end local t = {} for k, x in pairs(v) do t[k] = copy(x) end return t end
local n = 0
while n < 1000 do for _, r in ipairs(base) do n = n + 1; local c = copy(r); c.fullName = r.fullName:gsub("%-", "X" .. n .. "-"); c.owner = (r.owner or "x") .. (n % 37); chars[c.fullName] = c end end
FS:ToggleUI()
local samples = {}
local function hook()
    local info = debug.getinfo(2, "Sl")
    if info then
        local key = (info.short_src:match("[^/]+$") or "?") .. ":" .. (info.currentline or 0)
        samples[key] = (samples[key] or 0) + 1
    end
end
local pages = { { "Chronicle", "weekly", "netaccs" }, { "Chronicle", "weekly", "network" } }
debug.sethook(hook, "", 1000)
for _, p in ipairs(pages) do
    UI:SetScope(p[3])
    if p[2] then FS[p[1]].current = p[2] end
    for _ = 1, 3 do UI:SelectTab(UI.modIndex[p[1]]) end
end
debug.sethook()
local list = {}
for k, v in pairs(samples) do list[#list + 1] = { k, v } end
table.sort(list, function(a, b) return a[2] > b[2] end)
local total = 0 for _, x in ipairs(list) do total = total + x[2] end
for i = 1, 22 do local x = list[i]; if not x then break end io.write(string.format("%5.1f%%  %s\n", x[2] / total * 100, x[1])) end
