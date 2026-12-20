-- Smoke: log in, add test data, open every page in every view at the smallest and a large window size.
package.path = "./?.lua;" .. package.path
local L = dofile("lib.lua")
local WOW, FS = L.start()
L.out("FellowshipSync " .. tostring(FS.VERSION) .. ": smoke")
L.test("test data", function() L.seed(WOW, FS) end)
local UI = FS.UI
L.test("open window", function() FS:ToggleUI(); WOW.run(1); L.yes(UI.MainFrame:IsShown(), "window shown") end)
for _, size in ipairs({ { 1040, 820 }, { 1600, 1000 } }) do
    for _, scope in ipairs(UI.SCOPES) do
        for i, v in ipairs(UI.VIEWS) do
            L.test(string.format("%s / %s at %dx%d", v.label, scope.label, size[1], size[2]), function()
                UI.MainFrame:SetSize(size[1], size[2])
                UI:SetScope(scope.id)
                UI:SelectTab(i)
                WOW.run(0.5)
            end)
        end
    end
end
L.done("smoke")
