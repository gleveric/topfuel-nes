-- dumps the colours of the first pixels of the lines around each view's horizon
local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local f = 0
local log = io.open(OUT .. "race_log.txt", "w")
emu.addEventCallback(function() if f >= 40 and f < 45 then emu.setInput({start=true}, 0) end end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  if f == 120 then
    local b = emu.getScreenBuffer()
    for _, y in ipairs({45, 46, 47, 48, 49, 50, 110, 111, 112, 113, 114, 115, 116, 117, 174, 175, 176, 177}) do
      local t = {}
      for x = 0, 63, 4 do t[#t+1] = string.format("%06X", b[y * 256 + x + 1] & 0xFFFFFF) end
      log:write(y .. ": " .. table.concat(t, " ") .. "\n")
    end
    log:close(); emu.stop(0)
  end
end, emu.eventType.endFrame)
