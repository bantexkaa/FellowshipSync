-- Static checks: addon code must not use test-only helpers.
local dir = os.getenv("ADDON") or "../.."
local bad = 0
local p = io.popen('ls "' .. dir .. '"/*.lua')
for f in p:lines() do
    local n = 0
    for line in io.lines(f) do
        n = n + 1
        if line:find(":Fire%(") and not line:match("^%s*%-%-") then
            bad = bad + 1; io.write("  ", f:match("[^/]+$"), ":", n, " calls :Fire() (test-only)\n")
        end
    end
end
p:close()
io.write(bad == 0 and "lint OK\n" or ("lint FAILS " .. bad .. "\n"))
