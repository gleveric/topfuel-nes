-- S. SMITH: pick him for a national event, race K. SATENSTEIN with a red light, then the
-- 21-car screens; then a season saved by the 20-driver version is converted
local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local M = emu.memType.nesMemory
local function rd(a) return emu.read(a, M, false) end
local function wr(a, v) emu.write(a, v, M) end
local log = io.open(OUT .. "race_log.txt", "w")
local bad = 0
local function check(ok, what) log:write((ok and "PASS " or "FAIL ") .. what .. "\n"); if not ok then bad = bad + 1 end end
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close() end
local function text(a, n) local s = ""; for i = 0, n - 1 do s = s .. string.char((rd(a + i) + 32) & 255) end return s end
local function dist() return rd(0x%car_d0%) + 256 * rd(0x%car_d1%) + 65536 * rd(0x%car_d2%) end
local PAL = 0x%pal_buf%
local f, input, last, t0, step, part, stands = 0, {}, -1, 0, 0, 0, 0
local stats
-- the opponent is always number 19, the driver not picked
emu.addMemoryCallback(function() if part < 3 then wr(0x%ne_opp%, 19) end end, emu.callbackType.exec, 0x%race_init%)
emu.addEventCallback(function() emu.setInput(input, 0, 0) end, emu.eventType.inputPolled)

local function old_season()
  local b = { 2 }
  for i = 0, 19 do b[#b + 1] = 10 + i end                   -- points, low bytes (the player: 29)
  for i = 0, 19 do b[#b + 1] = i == 19 and 1 or 0 end       -- high bytes (285 in all)
  for _, v in ipairs({ 1, 2, 1, 1 }) do b[#b + 1] = v end
  local a = 0x3C
  for i, v in ipairs(b) do wr(0x%sv_old% + i - 1, v); a = ((a + v) & 255) ~ 0x5A end
  wr(0x%sv_old_sum%, a)
  for i, c in ipairs({ 51, 37, 33, 51 }) do wr(0x%sv_old_magic% + i - 1, c) end
  wr(0x%sv_sea_magic%, 0)
end

emu.addEventCallback(function()
  f = f + 1; input = {}
  local gs = rd(0x%game_state%)
  if gs ~= last then last = gs; t0 = f; step = 0; log:write("f" .. f .. " gs=" .. gs .. "\n") end
  local t = f - t0
  if gs == 0 and part == 0 then                             -- single race: names
    if t == 30 or t == 36 or t == 42 or t == 48 then input.down = true end
    if t == 60 then input.right = true end
    if t == 66 then check(text(0x%name1%, 10) == "SATENSTEIN", "single race: RIGHT gives SATENSTEIN"); input.right = true end
    if t == 72 then check(text(0x%name1%, 10) == "S. SMITH  ", "again: S. SMITH"); input.down = true end
    if t == 80 then input.left = true end
    if t == 86 then check(text(0x%name2%, 10) == "SATENSTEIN" and text(0x%name1%, 10) == "S. SMITH  ", "DRIVER 2: SATENSTEIN"); shot("title_single") end
    if t == 90 or t == 96 or t == 102 or t == 108 then input.up = true end   -- to MODE
    if t == 114 then input.a = true end
    if t == 120 or t == 126 or t == 132 then input.down = true end           -- DRIVER 1
    if t == 140 then shot("title_event_sat"); check(rd(0x%ne_pick%) == 0, "event: K. SATENSTEIN first"); input.a = true end
    if t == 150 then shot("title_event_smith"); check(rd(0x%ne_pick%) == 1 and rd(0x%sv_pick%) == 1, "A picks S. SMITH, saved") end
    if t == 160 then input.start = true; part = 1 end
  elseif gs == 4 then
    if t == 20 then stands = stands + 1; shot("stand" .. stands) end
    if t == 40 then
      if rd(0x%ne_sess%) == 0 and part == 1 then input.start = true
      elseif rd(0x%ne_sess%) < 4 then input.select = true; t0 = f - 10
      else
        local seen = {}
        for i = 0, 20 do seen[rd(0x%ne_order% + i)] = true end
        local n = 0; for _ in pairs(seen) do n = n + 1 end
        check(n == 21 and seen[20] and seen[19], "21 drivers in the qualifying order")
        check(rd(0x%ne_best_hi% + 19) ~= 255, "K. SATENSTEIN made a run")
        input.start = true
      end
    end
    if part == 1 and rd(0x%ne_sess%) == 3 and t == 30 then wr(0x%ne_best_lo% + 20, 0); wr(0x%ne_best_hi% + 20, 14) end
  elseif gs == 2 and part == 1 then
    if t == 3 then
      check(text(0x%drv_name1%, 10) == "S. SMITH  " and text(0x%drv_name2%, 10) == "SATENSTEIN", "S. SMITH against SATENSTEIN")
      check(rd(PAL + 18) == 0x27 and rd(PAL + 19) == 0x28 and rd(PAL + 22) == 0x16 and rd(PAL + 23) == 0x30, "orange and gold car, red car")
    end
    if step == 0 then
      if t > 20 then input.a = true; input.b = true end
      if t == 60 then shot("race_burnout") end
      if rd(0x%car_temp%) >= %burn% then step = 1 end
    elseif step == 1 then
      if dist() >= 0x00F800 then input.down = true else step = 2 end
    elseif step == 2 then
      if rd(0x%car_flags%) & 2 == 0 then input.up = true else step = 3 end
      if rd(0x%race_phase%) >= 1 then step = 3 end
    elseif step == 3 then
      if rd(0x%race_phase%) == 1 then shot("race_staged") end
      if rd(0x%race_phase%) >= 1 then input.a = true end    -- far too soon
      if rd(0x%car_dq%) == 1 then step = 4; t0 = f end
    elseif step == 4 then
      if t == 40 then shot("race_red") end
      input.a = rd(0x%car_phase%) < 2
      local lat = rd(0x%car_lath%); if lat >= 128 then lat = lat - 256 end
      if lat > 1 then input.left = true elseif lat < -1 then input.right = true end
      if rd(0x%car_phase%) >= 2 then input.select = true; input.b = true end
    end
  elseif gs == 3 then
    if t == 20 then shot("slip") end
    if t == 40 then input.start = true end
  elseif gs == 5 then
    if t == 20 then shot("flag") end
    if t == 200 then input.start = true end
  elseif gs == 6 then
    if t == 20 then shot("ladder") end
    if t == 30 then                                         -- on to the old season
      stats = text(0x%st_magic% + 4, 40)
      check(rd(0x%st_magic% + 4) == 1, "the run is in the career stats")
      old_season(); part = 2; emu.reset()
    end
  elseif gs == 0 and part == 2 then
    if t == 20 then check(text(0x%st_magic% + 4, 40) == stats, "career stats kept"); check(text(0x%name1%, 10) == "S. SMITH  ", "names kept"); check(rd(0x%ne_pick%) == 1, "pick kept") end
    if t == 40 then input.down = true end
    if t == 50 or t == 60 then input.a = true end
    if t == 70 then input.start = true end
  elseif gs == 11 then
    if t == 20 then shot("season_prompt") end
    if t == 40 then input.a = true; part = 3 end
  elseif (gs == 7 or gs == 8) and part == 3 then
    if t == 20 and gs == 7 then
      check(rd(0x%sea_ev%) == 2 and rd(0x%ne_pick%) == 0, "old season: event 3, K. SATENSTEIN")
      check(rd(0x%pts_lo% + 20) == 29 and rd(0x%pts_hi% + 20) == 1 and rd(0x%pts_lo% + 19) == 0 and rd(0x%pts_lo% + 18) == 28 and rd(0x%pts_lo%) == 10, "old season: points")
      check(rd(0x%up_lvl%) == 1 and rd(0x%up_lvl% + 1) == 2 and rd(0x%up_lvl% + 2) == 1 and rd(0x%up_avail%) == 1, "old season: parts")
    end
    if t == 30 then input.start = true end
  end
  if part == 3 and gs == 9 and t == 20 then
    shot("points")
    check(rd(0x%sv_sea% + 47) == 0, "the driver is in the season save")
    log:write(bad .. " failed\n"); log:close(); emu.stop(bad); return
  end
  if f > 6000 then shot("timeout"); log:write("FAIL timeout gs=" .. gs .. " part=" .. part .. "\n"); log:close(); emu.stop(1) end
end, emu.eventType.endFrame)
