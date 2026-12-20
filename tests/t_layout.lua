-- Layout: at the smallest and a large window size, every visible button and text in each view
-- sits inside the window, and buttons with the same parent don't overlap.
-- Rows inside a scrolling list are clipped by the game, so only their list's own box is checked.
package.path = "./?.lua;" .. package.path
local L = dofile("lib.lua")
local WOW, FS = L.start()
L.out("FellowshipSync " .. tostring(FS.VERSION) .. ": layout")
L.seed(WOW, FS)
WOW.takeErrors()
local UI = FS.UI
FS:ToggleUI()
WOW.run(1)

local function inScroll(f, root)
    local p = rawget(f, "_parent")
    while p and p ~= root do
        if p._kind == "ScrollFrame" or rawget(p, "_props").ClipsChildren then return true end
        p = rawget(p, "_parent")
    end
    return false
end
local function inside(f, root)
    local l, b, w, h = WOW.rect(f)
    local rl, rb, rw, rh = WOW.rect(root)
    if not l or not rl or w <= 0 or h <= 0 then return true end
    local tol = 2
    return l >= rl - tol and b >= rb - tol and l + w <= rl + rw + tol and b + h <= rb + rh + tol, l, b, w, h
end
local function overlap(a, b)
    local al, ab, aw, ah = WOW.rect(a)
    local bl, bb, bw, bh = WOW.rect(b)
    if not al or not bl or aw <= 0 or bw <= 0 then return false end
    return al < bl + bw - 2 and bl < al + aw - 2 and ab < bb + bh - 2 and bb < ab + ah - 2
end
local function name(f) return (WOW.labelOf(f) or f._name or f._kind):sub(1, 30) end

local function check(root, what)
    local problems, buttons = {}, {}
    for _, x in ipairs(WOW.frames) do
        if x ~= root and x:IsVisible() and L.isInside(x, root) and not inScroll(x, root)
            and (x._kind == "Button" or x._kind == "CheckButton" or (x._kind == "FontString" and x._text and x._text ~= "")) then
            local ok, l, _, w = inside(x, root)
            if not ok then problems[#problems + 1] = string.format("%s '%s' outside %s (x %d, w %d)", x._kind, name(x), what, l, w) end
            if x._kind ~= "FontString" and rawget(x, "_scripts").OnClick and WOW.labelOf(x) then buttons[#buttons + 1] = x end
        end
    end
    for i = 1, #buttons do for j = i + 1, #buttons do
        local a, b = buttons[i], buttons[j]
        if a._parent == b._parent and overlap(a, b) then
            problems[#problems + 1] = string.format("buttons '%s' and '%s' overlap", name(a), name(b))
        end
    end end
    if #problems > 0 then error(#problems .. " problem(s):\n" .. table.concat(problems, "\n", 1, math.min(#problems, 12)), 0) end
end

for _, size in ipairs({ { 1040, 820 }, { 1600, 1000 } }) do
    for i, v in ipairs(UI.VIEWS) do
        L.test(string.format("%s at %dx%d", v.label, size[1], size[2]), function()
            UI.MainFrame:SetSize(size[1], size[2])
            UI:SetScope("network")
            UI:SelectTab(i)
            WOW.run(1)
            check(UI.MainFrame, "the window")
        end)
    end
end
L.done("layout")
