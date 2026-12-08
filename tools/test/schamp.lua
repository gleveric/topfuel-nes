-- season champion path: skip all 5 events, give the player the points lead, check the trophy screen + theme
-- (pokes the player's points before the final standings are left)
local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local A = { gs=0x%game_state%, rp=0x%race_phase%, temp=0x%car_temp%, flags=0x%car_flags%,
            phase=0x%car_phase%, lath=0x%car_lath%, dq=0x%car_dq%, win=0x%winner%,
            over=0x%ne_over%, sess=0x%ne_sess%, cnt=0x%ne_cnt%, ev=0x%sea_ev%,
            plo=0x%pts_lo%, phi=0x%pts_hi%, up=0x%up_lvl%, av=0x%up_avail%, pen=0x%car_pen_lo%,
            mus=0x%mus_on% }
local function rd(a) return emu.read(a, emu.memType.nesMemory, false) end
-- staging after the rolling burnout: back up behind the line (-2 ft), then creep in
local bk = {}
local function dist(c) return rd(0x%car_d0% + c) + 256 * rd(0x%car_d1% + c) + 65536 * rd(0x%car_d2% + c) end
local function staged_now(c, m) if bk[c] and (rd(0x%car_flags% + c) & (m or 2)) ~= 0 then bk[c] = nil; return true end return false end
local function stage_step(i, c) if not bk[c] then if dist(c) >= 0x00F800 then i.down = true else bk[c] = true end else i.up = true end end
local log = io.open(OUT .. "race_log.txt", "w")
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close(); log:write("shot " .. name .. "\n") end
local function pts(i) return rd(A.plo + i) + 256 * rd(A.phi + i) end
local f, input, last_gs, t0, step, n = 0, {}, -1, 0, 0, {}
local function cnt(k) n[k] = (n[k] or 0) + 1; return n[k] end
emu.addEventCallback(function() emu.setInput(input, 0, 0) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  input = {}
  local gs = rd(A.gs)
  if gs ~= last_gs then
    last_gs = gs; t0 = f; step = 0
    log:write(string.format("f%d gs=%d ev=%d sess=%d cnt=%d over=%d\n", f, gs, rd(A.ev), rd(A.sess), rd(A.cnt), rd(A.over)))
  end
  local t = f - t0
  if gs == 0 then
    if t == 40 then input.down = true end
    if t == 50 then input.a = true end
    if t == 60 then input.a = true end
    if t == 70 then shot("title_season") end
    if t == 80 then input.up = true end
    if t == 90 then input.a = true end
  elseif gs == 7 then
    if t == 20 then shot("shop" .. cnt("shop")) end
    if t == 30 or t == 50 or t == 70 then input.a = true end
    if t == 40 or t == 60 then input.down = true end
    if t == 80 then shot("shop_done" .. n.shop); log:write(string.format("  parts %d %d %d avail %d\n", rd(A.up), rd(A.up+1), rd(A.up+2), rd(A.av))) end
    if t == 90 then input.start = true end
  elseif gs == 8 then
    if t == 20 then shot("event" .. cnt("event")) end
    if t == 40 then input.start = true end
  elseif gs == 4 then
    if t == 20 then shot(string.format("stand_e%d_%d", rd(A.ev), rd(A.sess))) end
    if t == 40 then
      if rd(A.sess) < 4 then input.select = true; t0 = f + 1 else input.start = true end
    end
  elseif gs == 9 then
    if t == 20 then
      shot("points" .. cnt("points"))
      local s = {}
      for i = 0, 19 do s[#s+1] = tostring(pts(i)) end
      log:write("  points: " .. table.concat(s, " ") .. "\n")
    end
    if t == 30 and rd(A.ev) == 5 then emu.write(A.phi + 19, 10, emu.memType.nesMemory) end
    if t == 40 then input.start = true end
  elseif gs == 2 then
    local rp = rd(A.rp)
    if step == 0 then
      if t == 5 then log:write(string.format("  race pen=%d,%d hi=%d,%d\n", rd(A.pen), rd(A.pen+1), rd(A.pen+2), rd(A.pen+3))) end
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
    if t == 20 then local k = cnt("slip"); shot("slip" .. k); log:write("  dq=" .. rd(A.dq) .. "," .. rd(A.dq+1) .. " winner=" .. rd(A.win) .. "\n") end
    if t == 40 then input.start = true end
  elseif gs == 5 then
    if t == 200 then input.start = true end
  elseif gs == 6 then
    if t == 20 then shot("ladder" .. cnt("ladder")) end
    if t == 40 then input.start = true end
  elseif gs == 10 then
    if t == 30 then shot("final"); log:write("final screen, music on=" .. rd(A.mus) .. "\n"); log:close(); emu.stop(0) end
  end
  if f > 60000 then shot("timeout"); log:write("timeout gs=" .. gs .. "\n"); log:close(); emu.stop(1) end
end, emu.eventType.endFrame)
