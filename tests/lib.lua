-- Shared helpers for the FellowshipSync tests (adapted from the Steamwheedle Exchange tests):
-- start a fresh game, seed data, assertions, and the click-everything audit.
local L = {}
local function out(s) io.stdout:write(s, "\n"); io.stdout:flush() end
L.out = out
local here = debug.getinfo(1, "S").source:match("^@(.*)/") or "."
L.addonDir = os.getenv("FS_ADDON") or (here .. "/..")

-- A fresh game with the addon loaded and logged in. Returns WOW, FS.
function L.start(opts)
    opts = opts or {}
    local WOW = dofile(here .. "/wowfake.lua")
    L.WOW = WOW
    if opts.before then opts.before(WOW) end
    WOW.load(L.addonDir)
    WOW.login()
    local FS = LibStub("AceAddon-3.0"):GetAddon("FellowshipSync", true)
    assert(FS, "addon object")
    L.FS = FS
    local errs = WOW.takeErrors()
    if #errs > 0 then error("errors during login:\n" .. table.concat(errs, "\n")) end
    return WOW, FS
end

---------------------------------------------------------------------------
-- Checks
---------------------------------------------------------------------------
L.passed, L.failed, L.failures = 0, 0, {}
function L.test(name, fn)
    local WOW = L.WOW
    if WOW then WOW.takeErrors() end
    local ok, err = xpcall(fn, debug.traceback)
    local errs = WOW and WOW.takeErrors() or {}
    if ok and #errs > 0 then ok, err = false, "Lua errors inside the addon:\n  " .. table.concat(errs, "\n  ") end
    if ok then
        L.passed = L.passed + 1
        out("  ok   " .. name)
    else
        L.failed = L.failed + 1
        L.failures[#L.failures + 1] = name
        out("  FAIL " .. name .. "\n       " .. tostring(err):gsub("\n", "\n       "))
    end
end
function L.yes(v, what) if not v then error((what or "expected true"), 2) end end
function L.done(file)
    out(string.format("%s: %d passed, %d failed", file or "tests", L.passed, L.failed))
    os.exit(L.failed == 0 and 0 or 1)
end

---------------------------------------------------------------------------
-- Data: the addon's own test data (other players, guilds, deaths, events) plus a few sessions
---------------------------------------------------------------------------
function L.seed(WOW, FS)
    FS:InjectMockData()
    WOW.run(2)
end

---------------------------------------------------------------------------
-- Click-everything audit: every visible button (hover, left and right click). Buttons that
-- appear after a click (sub-tabs, cards, option pages) are picked up on the next pass.
---------------------------------------------------------------------------
local function visibleButtons(WOW, root)
    local list = {}
    for _, f in ipairs(WOW.frames) do
        if f._kind ~= "FontString" and f._kind ~= "Texture" and rawget(f, "_scripts").OnClick and f:IsVisible()
            and not rawget(f, "_disabled") then
            if not root or L.isInside(f, root) then list[#list + 1] = f end
        end
    end
    return list
end
function L.isInside(f, root)
    local p = f
    while p do if p == root then return true end p = rawget(p, "_parent") end
    return false
end

local function describe(WOW, b)
    local l = WOW.labelOf(b)
    if l and l ~= "" then return "'" .. l:sub(1, 40) .. "'" end
    return b._name or ("unnamed " .. b._kind)
end

local function collect(WOW, report, prefix)
    for _, e in ipairs(WOW.errors) do report[#report + 1] = prefix .. ": " .. e end
    WOW.errors = {}
end

function L.clickDeep(WOW, b, ctx, report)
    local label = describe(WOW, b)
    WOW.errors = {}
    WOW.runScript(b, "OnEnter")
    WOW.runScript(b, "OnLeave")
    collect(WOW, report, ctx .. " > " .. label .. " (hover)")
    for _, button in ipairs({ "LeftButton", "RightButton" }) do
        if b:IsVisible() then
            b:Click(button)
            WOW.run(0.3)
            collect(WOW, report, ctx .. " > " .. label .. " (" .. button .. ")")
        end
    end
end

function L.auditScreen(WOW, root, ctx, report, opts)
    opts = opts or {}
    local seen, clicks = {}, 0
    for _ = 1, opts.passes or 2 do
        for _, b in ipairs(visibleButtons(WOW, root)) do
            if not seen[b] and clicks < (opts.max or 400) then
                seen[b] = true
                if b:IsVisible() and (not opts.skip or not opts.skip(b)) then
                    clicks = clicks + 1
                    L.clickDeep(WOW, b, ctx, report)
                    if opts.restore then
                        WOW.call("restore after " .. ctx, opts.restore)
                        collect(WOW, report, ctx .. " (re-opening after a click)")
                    end
                end
            end
        end
    end
    return clicks
end

return L
