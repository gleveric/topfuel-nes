-- deep staging: MODE "normal" stages and stops, "deep" creeps on until the pre-stage bulb
-- goes out, "thru" keeps creeping through the stage beam before the tree (a red light)
local MODE = "__MODE__"
-- automated race: burnout, stage, launch, run, chute; screenshots along the way
local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local A = { gs=0x%game_state%, rp=0x%race_phase%, temp=0x%car_temp%, flags=0x%car_flags%,
            phase=0x%car_phase%, lath=0x%car_lath%, dq=0x%car_dq% }
local function rd(a) return emu.read(a, emu.memType.nesMemory, false) end
-- staging after the rolling burnout: back up behind the line (-2 ft), then creep in
local bk = {}
local function dist(c) return rd(0x%car_d0% + c) + 256 * rd(0x%car_d1% + c) + 65536 * rd(0x%car_d2% + c) end
local function staged_now(c, m) if bk[c] and (rd(0x%car_flags% + c) & (m or 2)) ~= 0 then bk[c] = nil; return true end return false end
local function stage_step(i, c) if not bk[c] then if dist(c) >= 0x00F800 then i.down = true else bk[c] = true end else i.up = true end end
local log = io.open(OUT .. "race_log.txt", "w")
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close(); log:write("shot " .. name .. "\n") end
local f, step, t0, input = 0, 0, 0, {}
local shots = {}
local function once(name) if not shots[name] then shots[name] = true; shot(name) end end
emu.addEventCallback(function() emu.setInput(input, 0, 0) end, emu.eventType.inputPolled)
local loops, lagged, frames = 0, 0, 0
emu.addMemoryCallback(function() loops = loops + 1 end, emu.callbackType.exec, 0x%main_loop%, 0x%main_loop%)
emu.addEventCallback(function() if rd(A.gs) == 2 then frames = frames + 1; if loops == 0 then lagged = lagged + 1 end end; loops = 0 end, emu.eventType.endFrame)
emu.addMemoryCallback(function(addr, val)
  if val == 3 then local st = emu.getState(); local sp = st["cpu.sp"]; local lo = rd(0x100 + ((sp+1) & 255)); local hi = rd(0x100 + ((sp+2) & 255)); log:write(string.format("dq write %X=%d pc=%X ret=%02X%02X\n", addr, val, st["cpu.pc"], hi, lo)) end
end, emu.callbackType.write, A.dq, A.dq + 1)
emu.addEventCallback(function()
  f = f + 1
  input = {}
  local gs, rp = rd(A.gs), rd(A.rp)
  if step == 0 then
    if f == 40 then input.start = true end
    if gs == 2 then step = 1; t0 = f end
  elseif step == 1 then -- burnout
    if f - t0 > 20 then input.a = true; input.b = true end
    if f - t0 == 80 then shot("burnout") end
    if rd(A.temp) >= %burn% then step = 2; t0 = f; log:write("burnout done f=" .. f .. "\n") end
  elseif step == 2 then -- stage
    if not staged_now(0) then stage_step(input, 0) else step = 25; t0 = f; log:write("staged f=" .. f .. " temp=" .. rd(A.temp) .. "\n") end
    if f - t0 == 200 then shot("creeping") end
  elseif step == 25 then
    if MODE == "normal" or (MODE == "deep" and rd(0x%car_deep%) ~= 0) then step = 3; t0 = f; shot("staged_" .. MODE)
      log:write(string.format("staged %s d=%d deep=%d flags=%02X\n", MODE, dist(0) - 0x10000, rd(0x%car_deep%), rd(A.flags)))
    else input.up = true end
    if rd(A.dq) ~= 0 then log:write("red light while creeping, d=" .. (dist(0) - 0x10000) .. "\n"); shot("thru"); step = 3 end
  elseif step == 3 then
    if MODE == "thru" and gs == 3 then step = 7; t0 = f end
    if rp >= 2 and MODE ~= "thru" then step = 4; t0 = f; shot("ambers") end
  elseif step == 4 then
    if f - t0 == 4 then shot("ambers_lit") end
    if f - t0 >= %launch% then input.a = true end
    if rp >= 3 then once("green") end
    if rd(A.phase) >= 1 then step = 5; t0 = f end
  elseif step == 5 then -- run
    input.a = true
    local lat = rd(A.lath); if lat >= 128 then lat = lat - 256 end
    if lat > 1 then input.left = true elseif lat < -1 then input.right = true end
    if (f-t0) % 10 == 0 then log:write(string.format("f%d lat=%d grip=%d tgrip=%d spin=%d sh=%d cpu_lat=%d cpu_grip=%d\n", f-t0, lat, rd(0x%car_grip%), rd(0x%car_tgrip%), rd(0x%car_spin%), rd(0x%car_sh%), rd(0x%car_lath%+1), rd(0x%car_grip%+1))) end
    if f - t0 == 40 then shot("run_early") end
    if f - t0 == 120 then shot("run_mid") end
    if rd(A.phase) >= 2 then step = 6; t0 = f; shot("finish") end
  elseif step == 6 then
    input.select = true
    local lat = rd(A.lath); if lat >= 128 then lat = lat - 256 end
    if lat > 1 then input.left = true elseif lat < -1 then input.right = true end
    if f - t0 > 20 then input.b = true end
    if f - t0 == 30 then shot("chute") end
    if gs == 3 then step = 7; t0 = f end
  elseif step == 7 then
    if f - t0 == 20 then local function rt(c) local v = rd(0x%car_rtl%+c) + 256*rd(0x%car_rtm%+c) + 65536*rd(0x%car_rth%+c); if v >= 0x800000 then v = v - 0x1000000 end return v end
      log:write(string.format("RESULT %s rt=%d et_ticks=%d dq=%d,%d winner=%d\n", MODE, rt(0), rd(0x%car_tl%+3) + 256*rd(0x%car_tm%+3) + 65536*rd(0x%car_th%+3), rd(A.dq), rd(A.dq+1), rd(0x%winner%))) end
    if f - t0 == 20 then log:write("race frames=" .. frames .. " lagged=" .. lagged .. "\n"); shot("timeslip"); log:write("dq=" .. rd(A.dq) .. "," .. rd(A.dq+1) .. "\n") end
    if f - t0 == 40 then input.start = true end
    if f - t0 == 70 then shot("nameentry") end
    if f - t0 == 80 or f - t0 == 84 then input.up = true end
    if f - t0 == 90 then input.right = true end
    if f - t0 == 94 then input.down = true end
    if f - t0 == 100 then shot("nameentry2") end
    if f - t0 == 110 then input.start = true end
    if f - t0 == 150 then shot("title_after"); log:close(); emu.stop(0) end
  end
  if f > 6000 then shot("timeout"); log:write("timeout step " .. step .. " gs=" .. gs .. " rp=" .. rp .. "\n"); log:close(); emu.stop(1) end
end, emu.eventType.endFrame)






