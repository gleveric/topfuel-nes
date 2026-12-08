-- engine sound: logs eng_rpm and APU registers through a race (also counts lag frames)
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
emu.addEventCallback(function() if rd(A.gs) == 2 then frames = frames + 1; if loops == 0 then lagged = lagged + 1; log:write("LAG frame " .. frames .. " rp=" .. rd(A.rp) .. " ph=" .. rd(A.phase) .. "\n") end end; loops = 0 end, emu.eventType.endFrame)
emu.addMemoryCallback(function(addr, val)
  if val == 3 then local st = emu.getState(); local sp = st["cpu.sp"]; local lo = rd(0x100 + ((sp+1) & 255)); local hi = rd(0x100 + ((sp+2) & 255)); log:write(string.format("dq write %X=%d pc=%X ret=%02X%02X\n", addr, val, st["cpu.pc"], hi, lo)) end
end, emu.callbackType.write, A.dq, A.dq + 1)
local apuk = nil
emu.addEventCallback(function()
  if rd(0x%game_state%) == 2 and f % 15 == 0 then
    local st = emu.getState()
    if not apuk then apuk = {}; for k, _ in pairs(st) do if k:find("^apu%.square2") or k:find("^apu%.noise") or k:find("^apu%.triangle") then apuk[#apuk+1] = k end end; table.sort(apuk); log:write(table.concat(apuk, " ") .. "\n") end
    log:write(string.format("f%d ph=%d fl=%02X rpm=%d,%d sq2=%s tri=%s nz=%s nv=%s\n", f, rd(0x%car_phase%), rd(0x%car_flags%), rd(0x%eng_rpm%), rd(0x%eng_rpm%+1), tostring(st["apu.square2.timer.period"]), tostring(st["apu.triangle.timer.period"]), tostring(st["apu.noise.timer.period"]), tostring(st["apu.noise.envelope.volume"])))
  end
end, emu.eventType.endFrame)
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
    if not staged_now(0) then stage_step(input, 0) else step = 3; t0 = f; log:write("staged f=" .. f .. " temp=" .. rd(A.temp) .. "\n") end
    if f - t0 == 200 then shot("creeping") end
  elseif step == 3 then
    if rp >= 2 then step = 4; t0 = f; shot("ambers") end
  elseif step == 4 then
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
    if f - t0 > 20 then input.b = true end
    if f - t0 == 30 then shot("chute") end
    if gs == 3 then step = 7; t0 = f end
  elseif step == 7 then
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






