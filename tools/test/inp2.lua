local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local log = io.open(OUT .. "race_log.txt", "w")
local f = 0
local mode = 0
emu.addEventCallback(function()
  if mode == 1 then emu.setInput({a=true}, 1) end
  if mode == 2 then emu.setInput({a=true}, 1, 0) end
  if mode == 3 then emu.setInput({a=true}, 0, 1) end
  if mode == 4 then emu.setInput({a=true}, 2) end
end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  if f % 10 == 5 then
    log:write(string.format("mode %d pad0=%d pad1=%d\n", mode, emu.read(0x%pad%, emu.memType.nesMemory, false), emu.read(0x%pad%+1, emu.memType.nesMemory, false)))
    mode = mode + 1
    if mode > 4 then log:close(); emu.stop(0) end
  end
end, emu.eventType.endFrame)
