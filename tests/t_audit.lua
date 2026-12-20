-- Click-everything audit: hover, left-click and right-click every button in every view of the
-- main window (in the Network scope, with test data), then the minimap button. Lists any Lua error.
package.path = "./?.lua;" .. package.path
local L = dofile("lib.lua")
local WOW, FS = L.start()
L.out("FellowshipSync " .. tostring(FS.VERSION) .. ": click-everything audit")
L.seed(WOW, FS)
WOW.takeErrors()
local UI = FS.UI
FS:ToggleUI()
WOW.run(1)

-- never press buttons that wipe data or reload the game
local DANGER = { "Reload", "Reset", "Delete", "Wipe", "Clear", "Remove Test", "Forget everyone", "Purge" }
local function skip(b)
    local l = WOW.labelOf(b) or ""
    for _, d in ipairs(DANGER) do if l:find(d, 1, true) then return true end end
    return false
end

local report, total = {}, 0
for i, v in ipairs(UI.VIEWS) do
    local function restore()
        if InCombatLockdown() then WOW.combat = false end
        if not UI.MainFrame:IsShown() then FS:ToggleUI() end
        UI:SelectTab(i)
    end
    UI:SetScope("network")
    UI:SelectTab(i)
    WOW.run(0.5)
    local n = L.auditScreen(WOW, UI.MainFrame, v.label, report, { restore = restore, skip = skip, max = 300 })
    total = total + n
    L.out(string.format("  %-14s %3d buttons", v.label, n))
end
UI.MainFrame:Hide()

-- minimap button
local DBI = LibStub("LibDBIcon-1.0", true)
local mm = DBI and DBI:GetMinimapButton("FellowshipSync")
if mm then
    L.clickDeep(WOW, mm, "minimap button", report)
    total = total + 1
end

-- the same problem in several places counts once
local distinct, seen = {}, {}
for _, r in ipairs(report) do
    local key = r:match(": ([^\n]-:%d+:[^\n]*)") or r
    key = key:gsub("^.-/", "")
    if not seen[key] then seen[key] = true; distinct[#distinct + 1] = r end
end
L.out(string.format("AUDIT: %d clicks, %d errors, %d distinct problems", total, #report, #distinct))
for i, r in ipairs(distinct) do
    if i > 25 then break end
    L.out("  - " .. r:gsub("\n.*", ""):sub(1, 400))
    local where = r:match("\n%s*(%.%./[^\n]+)") or r:match("\n%s*(%./%.%./[^\n]+)")
    if where then L.out("      at " .. where:sub(1, 200)) end
end
os.exit(#distinct == 0 and 0 or 1)
