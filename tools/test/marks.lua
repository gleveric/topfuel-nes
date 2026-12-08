-- track markings + pre-stage tire freeze: 1P run without the chute, screenshots of
-- the starting line, the finish line and the sand trap coming toward the camera
local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local A = { gs=0x%game_state%, rp=0x%race_phase%, temp=0x%car_temp%, flags=0x%car_flags%,
            phase=0x%car_phase%, lath=0x%car_lath%, dq=0x%car_dq%, d1=0x%car_d1%, d2=0x%car_d2% }
local function rd(a) return emu.read(a, emu.memType.nesMemory, false) end
-- staging after the rolling burnout: back up behind the line (-2 ft), then creep in
local bk = {}
local function dist(c) return rd(0x%car_d0% + c) + 256 * rd(0x%car_d1% + c) + 65536 * rd(0x%car_d2% + c) end
local function staged_now(c, m) if bk[c] and (rd(0x%car_flags% + c) & (m or 2)) ~= 0 then bk[c] = nil; return true end return false end
local function stage_step(i, c) if not bk[c] then if dist(c) >= 0x00F800 then i.down = true else bk[c] = true end else i.up = true end end
local log = io.open(OUT .. "race_log.txt", "w")
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close(); log:write("shot " .. name .. "\n") end
local f, step, t0, input = 0, 0, 0, {}
local cpu_ps, my_ps = nil, nil
emu.addEventCallback(function() emu.setInput(input, 0, 0) end, emu.eventType.inputPolled)
local ft
local function dump(tag)
  local a, b, c = {}, {}, {}
  for i=0,34 do b[#b+1]=rd(0x%ev_r0%+i); c[#c+1]=rd(0x%ev_r1%+i) end
  log:write(tag .. " ft=" .. ft(0) .. "\n r0=" .. table.concat(b,",") .. "\n r1=" .. table.concat(c,",") .. "\n")
end
ft = function(x) return ((rd(A.d2+x) * 65536 + rd(A.d1+x) * 256) / 1024) - 64 end
emu.addEventCallback(function()
  f = f + 1
  input = {}
  local gs, rp = rd(A.gs), rd(A.rp)
  if not cpu_ps and gs == 2 and (rd(A.flags+1) & 1) ~= 0 then cpu_ps = rd(A.temp+1); log:write("cpu prestage temp=" .. cpu_ps .. " f=" .. f .. "\n") end
  if step == 0 then
    if f == 40 then input.start = true end
    if gs == 2 then step = 1; t0 = f end
  elseif step == 1 then
    if f - t0 > 20 then input.a = true; input.b = true end
    if rd(A.temp) >= %burn% then step = 2; t0 = f end
  elseif step == 2 then
    if (rd(A.flags) & 1) ~= 0 and not my_ps then my_ps = rd(A.temp); log:write("my prestage temp=" .. my_ps .. "\n") end
    if not staged_now(0) then stage_step(input, 0) else step = 3; t0 = f; shot("staged"); dump("staged") end
  elseif step == 3 then
    if f - t0 == 300 then log:write("after wait: my temp=" .. rd(A.temp) .. " cpu temp=" .. rd(A.temp+1) .. "\n") end
    if rp >= 2 then step = 4; t0 = f end
  elseif step == 4 then
    if f - t0 >= %launch% then input.a = true end
    if rd(A.phase) >= 1 then step = 5; t0 = f end
  elseif step == 5 then
    input.a = true
    local lat = rd(A.lath); if lat >= 128 then lat = lat - 256 end
    if lat > 1 then input.left = true elseif lat < -1 then input.right = true end
    if rd(A.phase) >= 2 then input.a = false end
    local d = ft(0)
    if f - t0 == 6 then shot("leaving") end
    for _, m in ipairs({700, 850, 950, 985, 1000, 1060, 1500, 2000, 2200, 2350, 2390, 2410, 2430}) do
      if d >= m and not shotsdone then shotsdone = {} end
      if d >= m and not shotsdone[m] then shotsdone[m] = true; shot("ft" .. m); dump("ft"..m) end
    end
    if gs == 3 or f - t0 > 1500 then log:write("end ft=" .. d .. " dq=" .. rd(A.dq) .. "," .. rd(A.dq+1) .. "\n"); shot("end"); log:close(); emu.stop(0) end
  end
  if f > 6000 then shot("timeout"); log:write("timeout step " .. step .. "\n"); log:close(); emu.stop(1) end
end, emu.eventType.endFrame)
