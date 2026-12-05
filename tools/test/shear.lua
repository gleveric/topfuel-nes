local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local f = 0
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close() end
emu.addEventCallback(function() if f >= 40 and f < 45 then emu.setInput({start=true}, 0) end end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  if f == 100 then
    for i = 0, 34 do emu.write(0x%ev_scroll% + i, 128, emu.memType.nesMemory) end
  end
  if f == 103 then shot("noshear"); emu.stop(0) end
end, emu.eventType.endFrame)
