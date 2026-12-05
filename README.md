# TOP FUEL 1000

An original NES drag racing game: Top Fuel dragsters over 1000 feet, 1 or 2 players,
split screen, third-person camera, pro tree, burnouts, time slips and a battery-backed
record book.

**ROM:** `topfuel.nes` (mapper 4 / MMC3, 32 KB PRG, 32 KB CHR, battery save).
Runs in Mesen, FCEUX, Nestopia, or anything else that supports MMC3.

## Controls

| Button | Before the run | During the run |
|---|---|---|
| **A + B** (held) | Burnout: heats the tires, makes smoke | |
| **Up** / **Down** | Creep forward into the beams / back up | |
| **A** | Launch (once staged and the tree is active) | Throttle |
| **B** | | Brake |
| **Select** | | Deploy parachute |
| **Left / Right** | Line up in the lane | Steer |
| **Start** | Pause (Select while paused quits to the menu) | |

## How a run works

1. **Burnout**: hold A+B. The TIRES gauge changes colour as the tires heat:
   blue (cold), cyan, **green (optimal)**, yellow, red (too hot). Tires cool slowly
   while you creep up to the beams, so finish the burnout a little hot. Once your
   pre-stage bulb is lit the temperature is locked in: waiting does not cool it any
   further. Cold or hot tires give less grip.
   You get more wheelspin, smoke, twitchier steering, and a slower ET and MPH.
2. **Stage**: hold Up to roll forward. The pre-stage bulbs light first, then the stage
   bulbs. Let go when the HUD says STAGED. If you roll too deep, back up with Down.
   The white **starting line** is painted across the track at the beams.
   **Auto-start rule**: once both cars are pre-staged and one is fully staged, the
   other driver has **7 seconds** to stage. The HUD flashes STAGE NOW!; after that
   the car is disqualified (TIMED OUT, red bulb) and the other car runs alone.
3. **Pro tree**: once both cars are staged, all three ambers light together. The green
   comes on .400 s later. Leaving before the green is a **red light** (disqualified).
   Reaction time is shown on the HUD and the time slip.
4. **The run**: hold A and keep the car in the dark rubber **groove** of your lane.
   The further you drift from the groove, the less grip you have. Crossing the center
   line before the finish is a DQ. Touching the wall (or the other car) is a crash.
   The **checkered finish line** comes into view at 1000 ft.
5. **Shutdown**: pull the chute (Select) and brake (B). If you skip the chute, you hit
   the **gravel sand trap** at 2400 ft. You can see it coming at the end of the track.
6. **Time slip**: R/T, 60', 330', 1/8 mile ET and MPH, and 1000' ET and MPH for both
   lanes, plus the win or the reason for a DQ. Beat the ET or MPH record and you
   sign the record book. It is saved to battery RAM.

Default records: 3.623 s (B. Force) and 346.96 mph (S. Langdon), NHRA Top Fuel national
records. Clear them from the title menu.

In 1-player mode the bottom half of the screen shows the computer's view. Difficulty
(Easy / Medium / Hard) sets the computer's reaction time, burnout accuracy and
steering, and how much the track bumps your car around.

## Building

```powershell
.\build.ps1
```

This needs the .NET SDK (to run the graphics generator in `tools/gfxgen`) and cc65
(not included: download a Windows snapshot from https://cc65.github.io and unzip it
so that `tools/cc65/bin/ca65.exe` exists). A ready-built `topfuel.nes` is included
if you only want to play. It regenerates `build/chr.bin`, `src/gen/*` and
`build/preview.bmp`, then assembles `topfuel.nes`.

`tools/test/run.ps1 [-Script race.lua]` plays the game headless in Mesen 2 using
Lua scripts and saves screenshots to `build/shots/`.

## Source layout

- `src/main.s`: header, RAM map, reset, NMI, scanline IRQ (split screen + perspective)
- `src/race.s`: physics, staging, tree, timing, AI, HUD, sprites
- `src/screens.s`: title menu, name entry, time slip, save file
- `src/math.s`, `src/ppu.s`, `src/sound.s`, `src/data.s`
- `tools/gfxgen`: C# generator that ray-traces the perspective track into tiles,
  draws the cars, flames, smoke and font, and tunes the physics tables
