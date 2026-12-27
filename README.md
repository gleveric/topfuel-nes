# TOP FUEL 1000

An original NES drag racing game: Top Fuel dragsters over 1000 feet, 1 or 2 players,
split screen, third-person camera, pro tree, burnouts, time slips, a battery-backed
record book, a full National Event with qualifying and eliminations, and a 5-event
Season with NHRA points and car upgrades.

**ROM:** `topfuel.nes` (mapper 4 / MMC3, 32 KB PRG, 256 KB CHR, battery save).
Runs in Mesen, FCEUX, Nestopia, or anything else that supports MMC3.

**Android:** `android/` packs the ROM into an APK with touch controls. See `android/README.md`.

## Controls

| Button | Before the run | During the run |
|---|---|---|
| **A + B** (held) | Burnout: heats the tires, makes smoke | |
| **Up** / **Down** | Creep forward into the beams / back up | |
| **A** | Rev the engine; launch (once staged and the tree is active) | Throttle |
| **B** | | Brake |
| **Select** | | Deploy parachute |
| **Left / Right** | Line up in the lane | Steer |
| **Start** | Pause (Select while paused quits to the menu) | |

## Game modes

Pick **MODE** on the title screen.

- **Single race**: one race, 1 player against the computer or 2 players.
- **National event** (1 player): you drive K. Satenstein or S. Smith (see Drivers below)
  against a 21-car field: the top 19 drivers in the 2026 NHRA Top Fuel points standings
  and whichever of the two you did not pick.
  - **Qualifying**: 4 sessions. Each one is a real run against one of the field; the
    other 19 drivers' runs are simulated. Your quickest ET counts. After every run
    you see the time slip, then the qualifying order for all 21 drivers.
    On the qualifying order screen, START runs the next session and **SELECT skips**
    it: you get no time for that session while the rest of the field makes its runs.
  - Only the **top 16** make the field. Miss the cut and it is game over. The bump
    spot (16th place) usually ends up around 3.80 s.
  - Qualify and the flag waves for the pre-race ceremony while a short version of
    the national anthem plays.
  - **Eliminations**: 4 rounds on an NHRA ladder (1 vs 16, 2 vs 15, 3 vs 14 ...;
    the 1-16 winner meets the 8-9 winner, and so on). Lose once and it is game over;
    win all 4 rounds to be **Event Champion**.
  - Records set during the event are signed with your driver's name automatically.

- **Season** (1 player): you drive K. Satenstein or S. Smith through five national events:
  1. NHRA Gatornationals, Gainesville, FL
  2. NHRA New England Nationals, Epping, NH
  3. NHRA Brainerd Nationals, Brainerd, MN
  4. NHRA U.S. Nationals, Indianapolis, IN
  5. NHRA Finals, Pomona, CA

  Each event runs like a National Event, except that missing the field or losing a
  round is not game over: the rest of the event is simulated and the points are
  handed out. Points follow the NHRA professional points structure:

  | | Regular events | U.S. Nationals and Finals |
  |---|---|---|
  | One valid qualifying attempt | 10 | 15 |
  | Quickest in each qualifying session | 3 / 2 / 1 | 4 / 3 / 2 / 1 |
  | Qualifying position 1 / 2 / 3 / 4 / 5-6 / 7-8 / 9-12 / 13-16 | 8 / 7 / 6 / 5 / 4 / 3 / 2 / 1 | 10 / 9 / 8 / 7 / 6 / 5 / 4 / 3 |
  | Eliminations: first-round loser ... winner | 20 / 40 / 60 / 80 / 100 | 30 / 60 / 90 / 120 / 150 |

  The points standings appear after every event. Whoever leads after the Finals is
  **Season Champion**: win it yourself for the big trophy and the champion's theme.
  - **Car upgrades**: tires (launch and 60 ft), engine (top-end speed) and chassis
    (quicker everywhere), 3 levels each. Fit 3 parts before the first event, in any
    order you like. After each event your sponsor gives you 1 more part plus 1 per round
    win. With all 9 parts the car runs as it does in the other modes, fast enough for
    world records. In a season the computer drivers' cars match their ranking too.
  - **Crash damage**: crash on a run and one of your fitted parts is wrecked, picked at
    random. The time slip shows CRASH DAMAGE and the part, and it is gone for good
    (it is saved at once, so resetting the console does not bring it back). Your sponsor
    can replace it after the event.
  - The season is saved to battery RAM after every event and every part you fit.
    Choose SEASON again to continue it, or press B there to start a new one.

Win a race and a trophy appears next to your column on the time slip while a short
victory fanfare plays. Win the event and it plays again on the champion screen.

### Drivers

K. Satenstein has a red and white car, S. Smith a black, orange and gold one.

- **National event and season**: LEFT, RIGHT or A on **DRIVER 1** picks one of them. The
  other is in the field, driven by the computer, and qualifies around the middle of it.
  The pick is remembered; a season keeps the driver it was started with.
- **Single race**: LEFT or RIGHT on **DRIVER 1** or **DRIVER 2** puts one of them in that
  lane, and A enters any name you like. Other names get the red car on the left and the
  blue one on the right.

### Trophy Case

Pick **TROPHY CASE** on the title screen. LEFT, RIGHT or A turns the page; B, SELECT or
START goes back. Everything is kept in battery RAM. CLEAR RECORDS resets only the world
records, not the trophy case.

- **Trophies**: one for each Season event, showing how many times you have won it, one
  for National Event wins and the big Season Champion trophy. A trophy is grey until you
  win it the first time.
- **Career stats** for Driver 1, the left lane, in every mode: runs, wins, losses, win
  percentage, current and best win streak, average ET, MPH and reaction time, best ET, top
  speed, best reaction time, holeshot wins (won with the slower ET, thanks to a better
  light), lights under .010, red lights, centerline fouls and crashes. Qualifying runs
  count as runs but not as wins or losses. A red-light run that was otherwise clean
  still counts toward the ET and MPH averages, as it does for qualifying.

## How a run works

1. **Burnout**: hold A+B. The car starts in the burnout box 10 ft behind the line and
   pulls forward through the burnout, with the throttle barely open: tire smoke, no
   header flames. The TIRES gauge changes colour as the tires heat:
   blue (cold), cyan, **green (optimal)**, yellow, red (too hot). A good burnout turns
   green about 20 ft past the starting line. Tires cool slowly while you back up and
   stage, so finish the burnout a little hot. Once your pre-stage bulb is lit the
   temperature is locked in: waiting does not cool it any further. Cold or hot tires
   give less grip.
   You get more wheelspin, smoke, twitchier steering, and a slower ET and MPH.
2. **Stage**: hold Down to back up behind the line (the HUD says DOWN=BACK while you
   are past the beams), then hold Up to roll forward. The pre-stage bulbs light first,
   then the stage bulbs. Let go when the HUD says STAGED. If you roll too deep, back
   up with Down.
   **Deep staging**: keep creeping after STAGED and the pre-stage bulb goes out (the
   HUD says DEEP STAGE). The car starts closer to the beam, so it leaves it sooner:
   a quicker reaction time, but it is going slower when the clock starts, so the ET
   is slower. Creep on through the stage beam and it is a red light.
   The white **starting line** is painted across the track at the beams. Small orange
   **timing blocks** sit between the lanes at the start, 60, 330, 660 and 1000 ft, and
   grandstands full of fans line both sides, 20 ft back, from the start to the finish.
   **Courtesy staging**: the computer driver waits at pre-stage until you have
   pre-staged, then stages, so it never "double bulbs" you.
   **Auto-start rule**: once both cars are pre-staged and one is fully staged, the
   other driver has **7 seconds** to stage. The HUD flashes STAGE NOW!; after that
   the car is disqualified (TIMED OUT, red bulb) and the other car runs alone.
   A win with the slower ET (the better light won it) is a **holeshot**: the time
   slip says so beside the trophy.
   The first foul stands: a car that red-lights and then hits the wall is still
   shown as a red light.
3. **Pro tree**: the tree stands in the middle of the track: a black box with the
   pre-stage and stage bulbs on top, then three ambers, a green and a red per lane on
   a white-outlined pole. Once both cars are staged, all three ambers light together. The green
   comes on .400 s later. Leaving before the green is a **red light** (disqualified).
   **Rollout**: the car takes about .20 s from hitting the throttle to clearing the
   start beam (the clutch and tires need a moment to get it rolling), so you can
   anticipate the green a little. A .000 is a perfect light; -.001 or earlier is red. The reaction time and ET start when the car leaves
   the beam. Reaction time is shown on the HUD and the time slip.
4. **The run**: hold A and keep the car in the dark rubber **groove** of your lane.
   The further you drift from the groove, the less grip you have. Crossing the center
   line before the finish is a DQ. Touching the wall (or the other car) is a crash and a
   DQ, unless you are already past the finish line: then the run stands and keeps the win.
   The **checkered finish line** comes into view at 1000 ft.
5. **Shutdown**: pull the chute (Select), which opens behind the car, and brake (B). If you skip the chute, you hit
   the **gravel sand trap** at 2400 ft. You can see it coming at the end of the track.
6. **Time slip**: R/T, 60', 330', 1/8 mile ET and MPH, and 1000' ET and MPH for both
   lanes, plus the win or the reason for a DQ. Beat the ET or MPH record and you
   sign the record book. It is saved to battery RAM.

Default records: 3.623 s (B. Force) and 346.96 mph (S. Langdon), NHRA Top Fuel national
records. Clear them from the title menu.

The acceleration curve follows a real Top Fuel run: a hard hit off the line, then the
clutch locks up and the car pulls hardest around 200 mph before tapering off. A near-
perfect run goes about .80 to 60 ft, 2.03 to 330 ft, 2.89 @ 301 mph at 660 ft and
3.60 @ 351 mph at 1000 ft, so a clean run can take the MPH record; the ET record needs
a very good one.

In 1-player mode the bottom half of the screen shows the computer's view. Difficulty
(Easy / Medium / Hard) sets the computer's reaction time (about .087-.136, .053-.103 and
.004-.070 s; the real Top Fuel average is about .064), burnout accuracy and
steering, and how much the track bumps your car around.

## Sound

The engine follows each car's rpm with three layers: crackling noise with misfire
bangs (a lumpy brap-brap at idle that blurs into a roar at full revs), a low buzzy
exhaust note, and a sub-bass rumble. Tap A before staging to blip the throttle.
Drivers shut the engine off at the finish line.

## Building

```powershell
.\build.ps1
```

This needs the .NET SDK (to run the graphics generator in `tools/gfxgen`) and cc65
(not included: download a Windows snapshot from https://cc65.github.io and unzip it
so that `tools/cc65/bin/ca65.exe` exists). A ready-built `topfuel.nes` is included
if you only want to play. It regenerates `build/chr.bin`, `src/gen/*` and
`build/preview.bmp`, then assembles `topfuel.nes`.

`tools/test/run.ps1 [-Script race.lua]` (also `ne.lua`, `skip.lua`, `champ.lua` and
`dnq.lua` for the National Event, `season.lua`, `schamp.lua` and `scont.lua` for the
Season, `smith.lua` for S. Smith, `snd.lua` for the engine sound, `crashfin.lua` for a crash after the finish) plays the game headless in Mesen 2 using
Lua scripts and saves screenshots to `build/shots/`.

## Source layout

- `src/main.s`: header, RAM map, reset, NMI, scanline IRQ (split screen + perspective)
- `src/race.s`: physics, staging, tree, timing, AI, HUD, sprites
- `src/screens.s`: title menu, name entry, time slip, save file
- `src/natl.s`: National Event (qualifying, standings, flag screen, ladder)
- `src/season.s`: Season (events, NHRA points, sponsor upgrades, standings, save)
- `src/case.s`: Trophy Case and career stats (recording, battery save, the screen)
- `src/sound.s`: engine noise, tree beeps, music engine; `src/music.s`: the original
  title theme, the national anthem, the victory fanfare and the champion's theme
- `src/math.s`, `src/ppu.s`, `src/data.s`
- `tools/gfxgen`: C# generator that ray-traces the perspective track into tiles,
  draws the cars, flames, smoke, trophy, waving flag and font, and builds the physics
  and music note tables
