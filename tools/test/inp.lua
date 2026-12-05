local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local log = io.open(OUT .. "race_log.txt", "w")
local f = 0
emu.addEventCallback(function()
  if f >= 40 and f < 50 then emu.setInput({start=true}, 0) end
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  if f == 45 then
    local ok, r = pcall(function() return emu.getInput(0) end)
    log:write("getInput ok=" .. tostring(ok) .. " ")
    if ok and type(r) == "table" then for k,v in pairs(r) do log:write(k .. "=" .. tostring(v) .. " ") end end
    log:write("\npad=" .. emu.read(0x%pad%, emu.memType.nesMemory, false) .. "\n")
  end
  if f == 80 then log:write("gs=" .. emu.read(0x1A, emu.memType.nesMemory, false) .. "\n"); log:close(); emu.stop(0) end
end, emu.eventType.endFrame)
