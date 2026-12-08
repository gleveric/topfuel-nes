-- skip test: skip qualifying sessions 1 and 2 with SELECT, race 3 and 4
local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local A = { gs=0x%game_state%, rp=0x%race_phase%, temp=0x%car_temp%, flags=0x%car_flags%,
            phase=0x%car_phase%, lath=0x%car_lath%, dq=0x%car_dq%, win=0x%winner%,
            over=0x%ne_over%, sess=0x%ne_sess%, cnt=0x%ne_cnt%, opp=0x%ne_opp%, mus=0x%mus_on% }
local function rd(a) return emu.read(a, emu.memType.nesMemory, false) end
-- staging after the rolling burnout: back up behind the line (-2 ft), then creep in
local bk = {}
local function dist(c) return rd(0x%car_d0% + c) + 256 * rd(0x%car_d1% + c) + 65536 * rd(0x%car_d2% + c) end
local function staged_now(c, m) if bk[c] and (rd(0x%car_flags% + c) & (m or 2)) ~= 0 then bk[c] = nil; return true end return false end
local function stage_step(i, c) if not bk[c] then if dist(c) >= 0x00F800 then i.down = true else bk[c] = true end else i.up = true end end
local log = io.open(OUT .. "race_log.txt", "w")
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close(); log:write("shot " .. name .. "\n") end
local f, input, last_gs, t0, step, n = 0, {}, -1, 0, 0, {}
local function cnt(k) n[k] = (n[k] or 0) + 1; return n[k] end
emu.addEventCallback(function() emu.setInput(input, 0, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  input = {}
  local gs = rd(A.gs)
  if gs ~= last_gs then
    last_gs = gs; t0 = f; step = 0
    log:write(string.format("f%d gs=%d sess=%d cnt=%d over=%d opp=%d\n", f, gs, rd(A.sess), rd(A.cnt), rd(A.over), rd(A.opp)))
  end
  local t = f - t0
  if gs == 0 then
    if n.raced then log:write("back at title\n"); log:close(); emu.stop(0); return end
    if t == 30 then log:write("music on=" .. rd(A.mus) .. "\n") end
    if t == 40 then input.down = true end
    if t == 50 then input.a = true end
    if t == 60 then shot("title") end
    if t == 70 then input.start = true; n.title_done = true end
  elseif gs == 2 then
    n.raced = true
    local rp = rd(A.rp)
    if step == 0 then
      if t > 20 then input.a = true; input.b = true end
      if rd(A.temp) >= %burn% then step = 1 end
    elseif step == 1 then
      if not staged_now(0) then stage_step(input, 0) else step = 2 end
    elseif step == 2 then
      if rp >= 2 then step = 3; t0 = f end
    elseif step == 3 then
      if t >= %launch% then input.a = true end
      if rd(A.phase) >= 1 then step = 4 end
    elseif step == 4 then
      input.a = true
      local lat = rd(A.lath); if lat >= 128 then lat = lat - 256 end
      if lat > 1 then input.left = true elseif lat < -1 then input.right = true end
      if rd(A.phase) >= 2 then step = 5; t0 = f end
    elseif step == 5 then
      input.select = true
      local lat = rd(A.lath); if lat >= 128 then lat = lat - 256 end
      if lat > 1 then input.left = true elseif lat < -1 then input.right = true end
      if t > 20 then input.b = true end
    end
  elseif gs == 3 then
    if t == 20 then local k = cnt("slip"); shot("slip" .. k); log:write("  dq=" .. rd(A.dq) .. "," .. rd(A.dq+1) .. " winner=" .. rd(A.win) .. " music=" .. rd(A.mus) .. "\n") end
    if t == 40 then input.start = true end
  elseif gs == 4 then
    if t == 20 then local k = cnt("stand"); shot("stand" .. k); log:write("  stand" .. k .. " sess=" .. rd(A.sess) .. "\n") end
    if t == 40 then
      if n.stand <= 2 then input.select = true; t0 = f + 1 else input.start = true end
    end
  elseif gs == 5 then
    if t == 20 then shot("flag1") end
    if t == 23 then shot("flag2") end
    if t == 60 then log:write("anthem on=" .. rd(A.mus) .. "\n") end
    if t == 200 then input.start = true end
  elseif gs == 6 then
    if t == 20 then shot("ladder" .. cnt("ladder")) end
    if t == 40 then input.start = true end
  end
  if f > 40000 then shot("timeout"); log:write("timeout gs=" .. gs .. "\n"); log:close(); emu.stop(1) end
end, emu.eventType.endFrame)
