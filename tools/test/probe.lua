local f = io.open("C:/Users/gleve/source/repos/DragRacingNES/build/shots/probe.txt", "w")
f:write("io ok\n")
local n = 0
emu.addEventCallback(function()
  n = n + 1
  if n == 60 then
    local png = emu.takeScreenshot()
    local g = io.open("C:/Users/gleve/source/repos/DragRacingNES/build/shots/title.png", "wb")
    g:write(png); g:close()
    f:write("gs=" .. tostring(emu.read(0x1A, emu.memType.nesMemory, false)) .. "\n")
    f:close()
    emu.stop(0)
  end
end, emu.eventType.endFrame)
