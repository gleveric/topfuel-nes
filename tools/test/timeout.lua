-- staging time-out: P1 pre-stages and stalls; the CPU stages, P1 must be DQ'd after 7 s
-- and the CPU runs alone; also checks P1's tire temperature stays frozen while pre-staged
local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local A = { gs=0x%game_state%, rp=0x%race_phase%, temp=0x%car_temp%, flags=0x%car_flags%,
            phase=0x%car_phase%, dq=0x%car_dq%, st=0x%stage_timer% }
local function rd(a) return emu.read(a, emu.memType.nesMemory, false) end
-- staging after the rolling burnout: back up behind the line (-2 ft), then creep in
local bk = {}
local function dist(c) return rd(0x%car_d0% + c) + 256 * rd(0x%car_d1% + c) + 65536 * rd(0x%car_d2% + c) end
local function staged_now(c, m) if bk[c] and (rd(0x%car_flags% + c) & (m or 2)) ~= 0 then bk[c] = nil; return true end return false end
local function stage_step(i, c) if not bk[c] then if dist(c) >= 0x00F800 then i.down = true else bk[c] = true end else i.up = true end end
local log = io.open(OUT .. "race_log.txt", "w")
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close(); log:write("shot " .. name .. "\n") end
local f, step, t0, input, tstart, temp0 = 0, 0, 0, {}, nil, nil
emu.addEventCallback(function() emu.setInput(input, 0, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  input = {}
  local gs, rp = rd(A.gs), rd(A.rp)
  if step == 0 then
    if f == 40 then input.start = true end
    if gs == 2 then step = 1; t0 = f end
  elseif step == 1 then
    if f - t0 > 20 then input.a = true; input.b = true end
    if rd(A.temp) >= 200 then step = 2; t0 = f end
  elseif step == 2 then -- creep to pre-stage only
    if not staged_now(0, 1) then stage_step(input, 0) else step = 3; t0 = f; temp0 = rd(A.temp); log:write("prestaged temp=" .. temp0 .. "\n") end
  elseif step == 3 then
    local st = rd(A.st) + 256 * rd(A.st+1)
    if st > 0 and not tstart then tstart = f; log:write("clock started f=" .. f .. "\n") end
    if tstart and f - tstart == 200 then shot("stage_now") end
    if rd(A.dq) ~= 0 then log:write("P1 dq=" .. rd(A.dq) .. " after " .. (f - tstart) .. " frames, temp " .. temp0 .. "->" .. rd(A.temp) .. "\n"); step = 4; t0 = f end
    if f - t0 > 3000 then log:write("no dq\n"); step = 4 end
  elseif step == 4 then
    if f - t0 == 10 then shot("timed_out") end
    if rp >= 3 and not green then green = true; log:write("tree went green for CPU\n") end
    if gs == 3 then step = 5; t0 = f end
  elseif step == 5 then
    if f - t0 == 20 then shot("slip"); log:write("dq=" .. rd(A.dq) .. "," .. rd(A.dq+1) .. " winner=" .. rd(0x%winner%) .. "\n"); log:close(); emu.stop(0) end
  end
  if f > 8000 then shot("timeout"); log:write("test timeout step " .. step .. " gs=" .. gs .. " rp=" .. rp .. "\n"); log:close(); emu.stop(1) end
end, emu.eventType.endFrame)
