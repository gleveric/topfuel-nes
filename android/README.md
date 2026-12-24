# Top Fuel 1000 for Android

The NES game as an Android app. The APK holds the unmodified `topfuel.nes` and a small NES
emulator written for it in plain Java, so one APK runs on every phone and tablet with
Android 6.0 or later. It asks for no permissions and does not use the network.

## Install

On the device, download `TopFuel1000.apk` from the
[releases page](https://github.com/gleveric/topfuel-nes/releases) and open it. Android asks once for permission to install
apps from that source.

## Controls

| NES | Touch | Controller | Keyboard |
|---|---|---|---|
| D-pad | left thumb | D-pad or left stick | arrows |
| A (gas) | A | A, R1, R2 | X |
| B (brake) | B | B, X, L1, L2 | Z |
| A + B (burnout) | A+B | Y | Space |
| Select (chute) | SELECT | Select | Shift |
| Start | START | Start | Enter |

- **MENU** or the Back button pauses and opens the settings: sound, button size, vibration,
  controller order, reset. Start on a controller resumes.
- **Two players**: the first two controllers are players 1 and 2. With one controller, set
  "First controller plays as: player 2"; player 1 uses the touch screen. The touch buttons
  hide when a controller is connected and come back when you touch the screen or it
  disconnects, which also pauses the game.
- Records, the season and the trophy case are saved like the cartridge's battery RAM. The app
  also remembers the game in progress when you leave it.

## Build

`./build.sh` on Ubuntu or WSL; the packages it needs are listed at the top of the script. It
makes `build/TopFuel1000.apk` from `../topfuel.nes`, so rebuild it after changing the game and
raise `android:versionCode` in `AndroidManifest.xml`.

The first build creates `release.keystore`, which is not in git. **Keep a copy**: Android only
installs an update signed with the same key. Without it, players must uninstall first, which
erases their saves.

## Source

- `src/.../Nes.java`: CPU, PPU, APU and MMC3. No Android code. It covers what this game uses:
  official opcodes, no DMC samples, no APU frame IRQ.
- `GameView.java` (game loop and drawing), `Sound.java`, `TouchPad.java`, `Pads.java`
  (controllers), `Saves.java`, `Prefs.java`, `MainActivity.java` (menu, lifecycle)
- `test/RaceTest.java` plays a whole race on the emulator core and saves screenshots;
  `test/CoreTest.java` runs blargg-style NES test ROMs.

```
javac -d build/test src/com/topfuel1000/nes/Nes.java test/*.java
java -cp build/test RaceTest ../topfuel.nes ../build/topfuel.dbg build/shots
```
