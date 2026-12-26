# Nova Dock Kit: Complete Guide

This guide covers everything about the Nova Dock Kit: what it does, how to install and set it up from scratch, how to change settings, the ADB commands, and fixes for problems that came up while it was being built.

---

## 1. What it is

The Nova Dock Kit is a Magisk module for the **Retroid Pocket Nova** (root required). It makes the Nova usable from the couch when docked to a TV or monitor.

It does five things:

**1. Automatic aspect ratio**
- The Nova's screen is 4:3. On a 16:9 TV, a plain mirror has black bars on both sides.
- When a TV or monitor is connected, the kit switches Android to 16:9. When you undock, it switches back to the Nova's native 4:3.
- It detects the *display*, not USB, so charging or plugging into a PC doesn't trigger it.

**2. 16:9 / 4:3 toggle**
- While docked, **hold Select and press LB** to switch to 4:3 (the Nova's own shape, with bars on the sides). Press it again to go back to 16:9.
- Use it for Android apps that stretch to fill the screen and have no aspect ratio setting.
- Every new dock starts in 16:9 again. In handheld mode, the toggle does nothing.
- You **don't** need it for emulators. Set the emulator's aspect ratio to **4:3** or **core provided**, and 4:3 games show at the correct shape in 16:9 mode, just like on a real console.

**3. Per-screen aspect (16:9 or keep 4:3)**
- Every screen you connect is remembered by name. Each one can be set to **switch to 16:9** (the default, for TVs and monitors) or **keep 4:3**.
- Use **keep 4:3** for Retroid's **dual screen add-on**. Without it, the add-on counts as a TV, so the Nova switches to 16:9 and its own screen gets bars at the top and bottom.
- Set it in **Display settings > Per-screen aspect**. It applies the next time you connect that screen.
- With the add-on **mirroring** the Nova, both screens show the same picture, so one of them always has bars. With 4:3, the Nova's screen is full and the add-on shows bars on the sides. In **dual screen mode**, where the add-on shows its own content (as in DS or 3DS emulators), the add-on keeps its own shape and the Nova stays full.

**4. TV/monitor output mode**
- Retroid's own menu (Handheld Settings > Connect TV) only offers 4K, 2K (which is 2560x1440), 2.5K and 960p. If your screen doesn't support the one you pick, the Nova falls back to **4K**, even on a 1080p monitor.
- The kit remembers every screen you dock to and lets you choose any mode that screen supports (for example, 1080p at 120Hz). You can do this in handheld mode.

**5. Controller combos for Android functions** (the "padkeys" program)
- Hold the **modifier** button (default **Select**, also called View or Back) and press a second button:

| Hold Select + | Action |
|---|---|
| B | Back |
| Y | Recent apps |
| X | Close notification shade |
| RB | Screenshot |
| LB | Toggle 16:9 / 4:3 (docked) |
| D-pad Up / Down | Volume up / down |
| D-pad Left | Notifications |
| D-pad Right | Quick settings |

- It works with any controller: the Nova's built-in controls, Bluetooth pads, and friends' controllers, including ones that connect later.
- It only reads buttons. Games still see every press, so Select and the second button also reach the game.
- **Start is left out on purpose.** Select + Start is a common emulator hotkey (for example, to close a game), so the screenshot uses RB instead.
- You can choose any modifier in the setup menu. A good alternative is **R3** with a back paddle mapped to it in your controller's app, so the paddle becomes a dedicated Android button.

---

## 2. Where everything lives

| What | Where on the Nova |
|---|---|
| Module files | `/data/adb/modules/nova_dock_kit/` |
| Your settings (kept when you update) | `/data/adb/padkeys/` |
| Combo settings | `/data/adb/padkeys/padkeys.conf` |
| Docked drawing size | `/data/adb/padkeys/dock.conf` |
| Remembered screens | `/data/adb/padkeys/screens/` (`.info` = modes, `.name` = name, `.aspect` = 169 or 43) |
| Setup menu | `/data/adb/padkeys/padkeys-setup.sh` |
| 16:9 / 4:3 toggle script | `/data/adb/modules/nova_dock_kit/aspect-toggle.sh` |
| Display log | `/data/local/tmp/dock-aspect.log` |
| Combo log | `/data/local/tmp/padkeys.log` |

The TV output mode itself is stored by Retroid's system as three settings: `persist.vendor.dp.hdisplay`, `persist.vendor.dp.vdisplay` and `persist.vendor.dp.fps`.

---

## 3. Setting up from scratch

Use this after a factory reset, a reflash, or on a new Nova.

### 3a. On the PC: get ADB
1. Download **SDK Platform-Tools for Windows** from Google: https://developer.android.com/tools/releases/platform-tools
2. Extract it so you have `C:\platform-tools`.
3. Put the module zip (and any APKs you want to install) in `C:\platform-tools`.
4. To open a command window there: open the folder in File Explorer, click the address bar, type `cmd` and press Enter.

### 3b. On the Nova: turn on developer options
1. **Settings > About**, then tap **Build number** 7 times.
2. **Settings > System > Developer options**, then turn on **USB debugging**.

### 3c. Connect over USB (first time)
1. Plug the Nova into the PC with a USB-C data cable (not the dock).
2. Run `adb devices`. On the Nova, tick **Always allow** and tap **Allow**.
3. Run `adb devices` again. It should show your Nova followed by `device`.

### 3d. Let ADB use root (Magisk)
- Open **Magisk > Superuser**. Make sure **Shell** is listed and switched on.
- If it's not listed, run `adb shell` then `su`, and watch the Nova for the root prompt (you have about 10 seconds to tap Grant). Or add Shell manually.
- Test it: `adb shell su -c "id"` should print `uid=0(root)`.

### 3e. Wireless ADB (no cable needed)

**Quick way:** while connected by USB, run
```
adb tcpip 5555
```
Unplug the cable, then run
```
adb connect 192.168.1.10:5555
```
(Use your Nova's IP address.) This lasts until the Nova reboots.

**Wireless debugging way:**
1. **Developer options > Wireless debugging**, and turn it on.
2. Tap the **words** "Wireless debugging" (not the switch) to open its screen.
3. It shows **IP address & port**. Run `adb connect IP:PORT`.
4. The first time, you may need **Pair device with pairing code** and `adb pair IP:PAIRPORT`, then the code.

**After every reboot:** turn Wireless debugging back on, check the **new port**, and run `adb connect` again.

### 3f. Install the module

**With ADB** (run one line at a time):
```
adb push Nova-Dock-Kit-v1.5.zip /sdcard/Download/
```
```
adb shell su -c "magisk --install-module /sdcard/Download/Nova-Dock-Kit-v1.5.zip"
```
```
adb reboot
```

**Or on the Nova:** **Magisk > Modules > Install from storage**, pick the zip, then reboot.

The installer:
- keeps your existing settings if you're updating,
- removes older hand-installed versions so nothing runs twice,
- adds the 16:9/4:3 toggle to your combos (modifier + LB) when updating from an older version, unless LB is already in use,
- adds the Termux shortcut if Termux is installed.

### 3g. Install Termux (for changing settings on the Nova)
1. On the PC, download the Termux APK from **f-droid.org/packages/com.termux**. Use F-Droid, not the Play Store, whose version is outdated.
2. Run `adb install com.termux_XXXX.apk`, using the real file name. Typing `com.termux` and pressing Tab fills it in.
3. Open Termux once.
4. **Reflash the module** (step 3f) so it adds the Termux shortcut.
5. In **Magisk > Superuser**, allow **Termux**.

From then on: **open Termux and press Enter** to open the setup menu. You can also type `pk` in any Termux session.

### 3h. Learn your screen
Dock the Nova to your TV or monitor once (or reboot while docked). The kit saves that screen's supported modes automatically.

---

## 4. The setup menu

Open Termux and press Enter. Or, from the PC:
```
adb shell -t su -c "sh /data/adb/padkeys/padkeys-setup.sh"
```

```
======== Nova Dock Kit setup ========
  1) Controller combos
  2) Show current settings
  3) Test buttons
  4) Display settings
  5) Quit
```

### 1) Controller combos
1. **Controller:** choose **0 (Any controller)**, which is recommended, or one specific controller.
2. **Modifier:** press the button you'll hold. Select shows up as `BTN_SELECT`; a paddle mapped to R3 shows up as `BTN_THUMBR`.
3. **Combos:** for each action, press the button to pair with the modifier. You don't need to hold the modifier during setup. Wait 8 seconds to skip an action. The last action is the **16:9 / 4:3 toggle** (default LB).

Changes apply within a few seconds. No reboot needed.

### 2) Show current settings
Shows your combos, the output mode and the docked drawing size.

### 3) Test buttons
Shows the name of each button you press. Use it to check a new controller.

### 4) Display settings
```
  1) Output mode (resolution + refresh rate)
  2) Docked drawing size
  3) Per-screen aspect (16:9 or keep 4:3)
  4) Restore the earlier output mode
  5) Forget remembered screens
  6) Back
```
- **Output mode:** pick from the modes of any screen the Nova has been docked to. Say **Y** when it offers to match the drawing size. **Takes effect after a reboot.**
- **Docked drawing size:** how sharp the Nova draws when docked. Normally the same as the output mode. Lower means faster games.
- **Per-screen aspect:** pick a remembered screen, then choose **16:9** or **keep 4:3**. Use keep 4:3 for the dual screen add-on.
- **Restore:** puts the output mode back to what it was before you first changed it here.
- **Forget remembered screens:** clears the list, including per-screen aspect settings. Dock again to relearn.

**Important:** after setting the output mode here, **don't pick anything in Retroid's Connect TV menu.** It overwrites your choice.

**Tips for picking a mode:**
- Choose your screen's **native** resolution (a 1080p monitor gets 1920x1080).
- **120Hz** is a good choice. 30, 40, 60 and 120fps games all divide into it evenly, so they all look smooth.
- 1080p instead of 4K or 1440p gives Android games noticeably better performance.

---

## 5. Handy ADB commands

Paste **one line at a time**. If you paste two lines together, the first `adb shell` swallows the second one.

**Windows quoting rule:** if a command has `;` or `>` in it and needs root, wrap it like this, so the whole thing runs as root:
```
adb shell "su -c 'command one; command two'"
```

### Status and logs
```
adb shell su -c "cat /data/local/tmp/dock-aspect.log"
```
```
adb shell su -c "tail -20 /data/local/tmp/padkeys.log"
```
```
adb shell wm size
```
In handheld mode, `wm size` should show only Physical size 960x1280. Docked at 1080p, it should also show `Override size: 1080x1920`.

Or tap **Action** on the module in **Magisk > Modules** for a status screen.

### Output mode by hand
```
adb shell getprop persist.vendor.dp.hdisplay
```
```
adb shell getprop persist.vendor.dp.vdisplay
```
```
adb shell getprop persist.vendor.dp.fps
```
To set 1080p at 120Hz by hand (then reboot):
```
adb shell su -c "setprop persist.vendor.dp.hdisplay 1920"
```
```
adb shell su -c "setprop persist.vendor.dp.vdisplay 1080"
```
```
adb shell su -c "setprop persist.vendor.dp.fps 120"
```

### See which modes a screen supports (while docked)
```
adb shell dumpsys display > display.txt
```
Open `display.txt` and look for `"DP Screen"` and its `supportedModes`.

### Docked drawing size by hand
Sizes go in the Nova's **portrait order**, with the smaller number first. 1080x1920 means 1920x1080 landscape.
```
adb shell "su -c 'echo DOCKED_SIZE=1080x1920 > /data/adb/padkeys/dock.conf'"
```
Then undock and redock.

### Edit the combo file directly
Pull it, edit it in Notepad, and push it back:
```
adb shell su -c "cp /data/adb/padkeys/padkeys.conf /sdcard/Download/"
```
```
adb pull /sdcard/Download/padkeys.conf
```
After editing:
```
adb push padkeys.conf /sdcard/Download/
```
```
adb shell su -c "cp /sdcard/Download/padkeys.conf /data/adb/padkeys/padkeys.conf"
```
It reloads automatically within a few seconds.

### Switch 16:9 / 4:3 by hand (while docked)
```
adb shell su -c "sh /data/adb/modules/nova_dock_kit/aspect-toggle.sh"
```

### Restart the combo program
```
adb shell su -c "pkill -x padkeys"
```
It restarts by itself within a few seconds.

### Stop the 180-degree flip (auto-rotate off but games still flip)
```
adb shell su -c "wm fixed-to-user-rotation enabled"
```
To undo it:
```
adb shell su -c "wm fixed-to-user-rotation default"
```

### Screenshot to the PC
```
adb exec-out screencap -p > shot.png
```

### Debugging a game (logs plus video)
```
adb logcat -v time > game-log.txt
```
In a second window (needs scrcpy from github.com/Genymobile/scrcpy):
```
scrcpy --no-playback --record=game-test.mp4
```
Press Ctrl+C in both windows when done.

### Uninstall
Remove the module in **Magisk > Modules** and reboot. The screen returns to normal. To also delete your settings:
```
adb shell su -c "rm -rf /data/adb/padkeys"
```

---

## 6. Troubleshooting

**TV shows 4K even though I want 1080p**
- Retroid's Connect TV menu was probably used again and overwrote your choice. Set it again in **Display settings > Output mode**, or with the setprop commands, then reboot.

**Picture is 4:3 with bars on the TV**
- You may have pressed the toggle (modifier + LB). Press it again, or undock and redock.
- Check the display log. It should say "docked".
- Make sure the emulator isn't using its own **TV mode**. Some emulators send the game to the TV as a separate screen instead of mirroring. In **ARMSX2**: **Settings > App > TV mode**, turn it off. ARMSX3 has the same switch.

**The Nova's own screen gets bars when the dual screen add-on is attached**
- Set the add-on to **keep 4:3**: **Display settings > Per-screen aspect**, pick the add-on, then choose 2. Reattach it.
- If it shows as "Unknown screen", it shares that setting with any other unnamed screen.

**A 4:3 game looks stretched on the TV**
- Set that emulator's aspect ratio to **4:3** or **core provided** (not "stretch" or "16:9").
- For an Android app with no aspect ratio setting, use the toggle (modifier + LB).

**Picture is rotated 90 degrees**
- The drawing size was entered in the wrong order. The Nova's panel is portrait, so the smaller number goes first: `1080x1920`, not `1920x1080`.

**Combos do nothing**
- Check that `padkeys.log` shows `added ... (your controller name)`.
- The modifier must be pressed **first** and held. The default is Select. Check `padkeys.conf` if you changed it.
- The controller must be in a normal gamepad mode (see below).
- Emulator TV mode can also cause this. Back and notifications act on the Nova's screen, not the TV.

**GameSir G7 Pro 8K pairing**
- The mode switch on the controller must be on **Bluetooth**, not USB or 2.4G.
- **Home + A** flashes **yellow**: standard Android mode, "Gamesir-G7 Pro 8K".
- **Home + B** flashes **blue**: "Wireless Controller" (DualShock-style) mode. This works too and gives vibration in some emulators.
- **Home + RB** flashes **cyan**: G-Touch, which turns buttons into screen taps. **Avoid it.**
- Forget the old pairing in Bluetooth settings before switching modes.

**On-screen keyboard won't appear (Termux, F-Droid search)**
- The controller shows up as a keyboard too, so Android hides the on-screen one.
- **Settings > System > Keyboard > Physical keyboard**, then turn on **Use on-screen keyboard**.
- In Termux, swipe in from the left edge and tap **Keyboard**.

**`su` says "Permission denied" from ADB**
- In **Magisk > Superuser**, allow **Shell** (and **Termux** for Termux).

**ADB says "more than one device"**
- Both USB and Wi-Fi are connected. Unplug the cable.

**"adb: inaccessible or not found"**
- You typed an `adb` command while already inside the Nova's shell (the prompt shows `kalama:/`). Type `exit` until you're back at `C:\platform-tools>`.

**Display number keeps changing**
- That's normal. Android gives the TV a new display number every time you dock. The kit looks it up each time, so you don't need to.

---

## 7. How it works (for the curious)

- **Aspect ratio:** every 3 seconds, a background script asks Android whether an external display is connected (`dumpsys display`, `type EXTERNAL`). When one connects, it saves that screen's name and modes, then checks the screen's `.aspect` file. With 16:9 (the default), it runs `wm size` with the docked size. With keep 4:3, it leaves the size alone. When undocked, it runs `wm size reset`.
- **Toggle:** the toggle combo runs `aspect-toggle.sh`, which switches between the docked size and `wm size reset`. It leaves a marker file (`/data/local/tmp/novadock.43`) while in 4:3, which the background script clears on every dock and undock.
- **Output mode:** Retroid's display service reads `persist.vendor.dp.hdisplay/vdisplay/fps` at boot. The menu writes those values. Android's own `cmd display set-user-preferred-display-mode` does **not** work for the mirrored TV on this firmware.
- **Combos:** `padkeys` is a small program that reads controllers directly from `/dev/input` (Linux input events) and runs Android commands such as `input keyevent 4` for Back. It ignores Android's accessibility system, which is why it's more reliable than remapping apps.
- **Start-up:** Magisk runs the module's `service.sh` after boot, which starts both background loops and restarts padkeys if it ever stops.
