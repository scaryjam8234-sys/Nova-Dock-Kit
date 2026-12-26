# Nova Dock Kit

A Magisk module for the **Retroid Pocket Nova** (root required) that makes docking to a TV or monitor work properly.

**[Download the latest release](../../releases/latest)**: get the `Nova-Dock-Kit-vX.X.zip` file and flash it in Magisk.

For step-by-step setup, the ADB commands and troubleshooting, see **[GUIDE.md](GUIDE.md)**.

## What it does

**Automatic aspect ratio.** The Nova's screen is 4:3, so a docked TV normally shows it with black bars on the sides. This module switches Android to 16:9 when a TV or monitor is connected and back to 4:3 when you undock. It detects the display itself, so charging or plugging into a PC won't trigger it.

**Per-screen aspect.** Each screen you connect can be set to switch to 16:9 (TVs and monitors, the default) or to keep 4:3. Use "keep 4:3" for Retroid's dual screen add-on, so the Nova's own screen stays full.

**16:9 / 4:3 toggle.** While docked, hold Select and press LB to switch to 4:3. This is for apps that stretch to fill the screen. Press it again to go back to 16:9. Every new dock starts in 16:9.

**TV/monitor output mode.** Retroid's Connect TV menu only offers a few fixed resolutions (4K, 2560x1440, 960p). If your screen doesn't support the one you pick, the Nova falls back to 4K, even on a 1080p monitor. The Nova Dock Kit remembers the modes of every screen you dock to and lets you pick any of them, such as 1080p at 120Hz. You can even do this in handheld mode.

**Controller combos.** Hold Select (also called View or Back on some controllers) and press:

| Button | Action |
|---|---|
| B | Back |
| Y | Recent apps |
| X | Close notification shade |
| RB | Screenshot |
| LB | Toggle 16:9 / 4:3 (docked) |
| D-pad Up / Down | Volume up / down |
| D-pad Left | Notifications |
| D-pad Right | Quick settings |

The combos work with any controller, including the Nova's built-in controls and controllers that connect later. Games still see every button press. Start is left out on purpose, because Select + Start is a common emulator hotkey. You can pick a different modifier in the setup menu, for example R3 with a back paddle mapped to it.

## Install

1. Download the zip from [Releases](../../releases/latest).
2. Open Magisk, go to Modules, tap Install from storage and pick the zip.
3. Reboot.
4. Dock once so the Nova learns your screen.

## Settings

Settings are kept in `/data/adb/padkeys` and survive module updates.

- **Setup menu:** install Termux (from F-Droid), then reflash the module so it adds a shortcut. After that, open Termux and press Enter. You can also run `su -c sh /data/adb/padkeys/padkeys-setup.sh` from any root shell.
  - **Controller combos:** pick the modifier button and the combos.
  - **Display settings:** pick the TV output mode, the docked drawing size, and whether each screen uses 16:9 or keeps 4:3. Reboot to apply a new output mode.
- **Status:** tap Action on the module in Magisk.

## Tips

- After setting the output mode with the Nova Dock Kit, don't pick an option in Retroid's Connect TV menu, or it will overwrite your choice.
- Dock first, then launch your game, so it starts in 16:9.
- For 4:3 retro games, set the emulator's aspect ratio to 4:3 or "core provided". The game then shows at the correct shape with side bars, and you don't need the toggle.
- Some emulators have their own TV mode, which sends the game to the TV as a separate screen. Turn it off so the game mirrors and the combos act on it. In ARMSX2, it's under Settings > App > TV mode.
- If your controller shows up as a keyboard and hides the on-screen keyboard, go to Settings > System > Keyboard > Physical keyboard and turn on "Use on-screen keyboard".

## Uninstall

Remove the module in Magisk and reboot. The screen goes back to normal.

## Repository layout

| Path | What it is |
|---|---|
| `module/` | Everything that goes into the Magisk zip |
| `src/padkeys.c` | Source code for the `padkeys` controller combo program |
| `GUIDE.md` | The full setup and troubleshooting guide |
| `build.sh` | Rebuilds `padkeys` and packages the module zip |

## Building from source

You only need this if you change the code. Releases include a ready-made zip.

Use Linux or WSL with an ARM64 cross-compiler and zip installed:
```
sudo apt install gcc-aarch64-linux-gnu zip
./build.sh
```
This compiles `src/padkeys.c` into `module/padkeys` and creates `Nova-Dock-Kit-<version>.zip`.

## License

MIT. See [LICENSE](LICENSE).

Author: scaryjam823
