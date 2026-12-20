local ok, err = pcall(dofile, "./load.lua")
if ok then io.write("loaded ", FS.GAME, " ", FS.VERSION, "\n") else io.write("FAIL ", tostring(err), "\n") end
