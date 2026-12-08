local OUT = "C:/Users/gleve/source/repos/DragRacingNES/build/shots/"
local A = { gs=0x%game_state%, rp=0x%race_phase%, temp=0x%car_temp%, flags=0x%car_flags%, phase=0x%car_phase%, lath=0x%car_lath%, dq=0x%car_dq% }
local function rd(a) return emu.read(a, emu.memType.nesMemory, false) end
-- staging after the rolling burnout: back up behind the line (-2 ft), then creep in
local bk = {}
local function dist(c) return rd(0x%car_d0% + c) + 256 * rd(0x%car_d1% + c) + 65536 * rd(0x%car_d2% + c) end
local function staged_now(c, m) if bk[c] and (rd(0x%car_flags% + c) & (m or 2)) ~= 0 then bk[c] = nil; return true end return false end
local function stage_step(i, c) if not bk[c] then if dist(c) >= 0x00F800 then i.down = true else bk[c] = true end else i.up = true end end
local log = io.open(OUT .. "race_log.txt", "w")
local function shot(name) local g = io.open(OUT .. name .. ".png", "wb"); g:write(emu.takeScreenshot()); g:close(); log:write("shot " .. name .. "\n") end
local f, t0, amb = 0, 0, -1
local inp = { {}, {} }
local st = { 0, 0 }
emu.addEventCallback(function() emu.setInput(inp[1], 0, 0); emu.setInput(inp[2], 0, 1) end, emu.eventType.inputPolled)
emu.addEventCallback(function()
  f = f + 1
  inp = { {}, {} }
  local gs, rp = rd(A.gs), rd(A.rp)
  if gs == 0 then
    if f == 30 or f == 40 then inp[1].down = true end      -- to PLAYERS
    if f == 50 then inp[1].a = true end                    -- 2 players
    if f == 60 then shot("menu2p") end
    if f == 70 then inp[1].start = true end
    return
  end
  if gs == 2 then
    if f % 60 == 0 then log:write(string.format('f%d st=%d,%d temp=%d,%d fl=%02X,%02X rp=%d\n', f, st[1], st[2], rd(A.temp), rd(A.temp+1), rd(A.flags), rd(A.flags+1), rp)) end
    if rp >= 2 and amb < 0 then amb = f end
    for c = 1, 2 do
      local i = inp[c]; local o = c - 1
      if st[c] == 0 then i.a = true; i.b = true; if rd(A.temp + o) >= 170 then st[c] = 1 end
      elseif st[c] == 1 then if not staged_now(o) then stage_step(i, o) else st[c] = 2 end
      elseif st[c] == 2 then
        if amb >= 0 and f - amb >= (c == 1 and 6 or 18) then i.a = true end
        if rd(A.phase + o) >= 1 then st[c] = 3 end
      elseif st[c] == 3 then
        if rd(A.phase + o) == 1 then i.a = true; local lat = rd(A.lath + o); if lat >= 128 then lat = lat - 256 end
          if lat > 1 then i.left = true elseif lat < -1 then i.right = true end
        else i.select = true; i.b = true end
      end
    end
    if amb >= 0 and f - amb == 30 then shot("redlight") end
    if amb >= 0 and f - amb == 100 then shot("run2p") end
  end
  if gs == 3 then if t0 == 0 then t0 = f end; if f - t0 == 20 then shot("timeslip2p"); log:write("dq=" .. rd(A.dq) .. "," .. rd(A.dq+1) .. "\n"); log:close(); emu.stop(0) end end
  if f > 6000 then shot("timeout"); log:close(); emu.stop(1) end
end, emu.eventType.endFrame)


