-- season save: start a season, fit 3 parts, skip event 1, reset the console,
-- pick SEASON again: the continue prompt must show and bring back event 2 + parts
local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local A = { gs=0x%game_state%, ev=0x%sea_ev%, sess=0x%ne_sess%, up=0x%up_lvl%, av=0x%up_avail% }
local function rd(a) return emu.read(a, emu.memType.nesMemory, false) end
local log = io.open(OUT .. "race_log.txt", "w")
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close(); log:write("shot " .. name .. "\n") end
local f, input, last_gs, t0, resets = 0, {}, -1, 0, 0
emu.addEventCallback(function() emu.setInput(input, 0, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  input = {}
  local gs = rd(A.gs)
  if gs ~= last_gs then
    last_gs = gs; t0 = f
    log:write(string.format("f%d gs=%d ev=%d parts %d %d %d avail %d\n", f, gs, rd(A.ev), rd(A.up), rd(A.up+1), rd(A.up+2), rd(A.av)))
  end
  local t = f - t0
  if gs == 0 then
    if t == 40 then input.down = true end
    if t == 50 then input.a = true end
    if t == 60 then input.a = true end
    if t == 80 then input.up = true end
    if t == 90 then input.a = true end
  elseif gs == 7 then
    if t == 30 or t == 50 or t == 70 then input.a = true end
    if t == 40 or t == 60 then input.down = true end
    if t == 90 then input.start = true end
  elseif gs == 8 then
    if resets == 1 then shot("continued"); log:write("continued OK\n"); log:close(); emu.stop(0); return end
    if t == 40 then input.start = true end
  elseif gs == 4 then
    if t == 40 then if rd(A.sess) < 4 then input.select = true; t0 = f + 1 else input.start = true end end
  elseif gs == 9 then
    if t == 40 then resets = 1; log:write("reset\n"); emu.reset() end
  elseif gs == 11 then
    if t == 20 then shot("continue_prompt") end
    if t == 40 then input.a = true end
  end
  if f > 8000 then log:write("timeout gs=" .. gs .. "\n"); log:close(); emu.stop(1) end
end, emu.eventType.endFrame)
