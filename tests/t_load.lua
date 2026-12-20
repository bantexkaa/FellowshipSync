package.path = "./?.lua;" .. package.path
local WOW = dofile("wowfake.lua")
local dir = arg[1] or ".."
local ok, e = pcall(WOW.load, dir)
if not ok then WOW.realPrint("LOAD FAILED: " .. tostring(e)) os.exit(1) end
WOW.login()
WOW.realPrint("files loaded: " .. #WOW.loadedFiles)
for _, e in ipairs(WOW.takeErrors()) do WOW.realPrint("ERR " .. e:sub(1, 600)) end
for _, m in ipairs(WOW.missingReport()) do WOW.realPrint("missing " .. m) end
