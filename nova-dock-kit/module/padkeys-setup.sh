#!/system/bin/sh
# Nova Dock Kit setup: controller combos, docked resolution and TV output mode.
# Run as root:  su -c sh /data/adb/padkeys/padkeys-setup.sh
# Changes take effect a few seconds after saving. No reboot needed.

DIR="/data/adb/padkeys"
BIN="/data/adb/modules/nova_dock_kit/padkeys"
[ -x "$BIN" ] || BIN="$DIR/padkeys"
CONF="$DIR/padkeys.conf"
DOCKCONF="$DIR/dock.conf"

if [ "$(id -u)" != "0" ]; then
  echo "Run this as root:  su -c sh $DIR/padkeys-setup.sh"
  exit 1
fi
if [ ! -x "$BIN" ]; then
  echo "padkeys isn't installed. Flash the Nova Dock Kit module in Magisk."
  exit 1
fi

# Action list: label|command
ACTIONS="Back|input keyevent 4
Home|input keyevent 3
Recent apps|input keyevent 187
Notifications|cmd statusbar expand-notifications
Quick settings|cmd statusbar expand-settings
Close notification shade|cmd statusbar collapse
Volume up|input keyevent 24
Volume down|input keyevent 25
Mute|input keyevent 164
Play/Pause media|input keyevent 85
Screenshot|input keyevent 120
Toggle 16:9 / 4:3 (docked)|sh /data/adb/modules/nova_dock_kit/aspect-toggle.sh"

pause() {
  printf "\nPress Enter to continue..."
  read dummy
}

show_settings() {
  echo ""
  echo "=== Current settings ==="
  if [ -f "$CONF" ]; then
    grep -v '^#' "$CONF" | grep -v '^$'
  else
    echo "(no settings file yet)"
  fi
  echo "Output mode: $(getprop persist.vendor.dp.hdisplay)x$(getprop persist.vendor.dp.vdisplay) @ $(getprop persist.vendor.dp.fps)Hz"
  if [ -f "$DOCKCONF" ]; then
    sz=$(grep '^DOCKED_SIZE=' "$DOCKCONF" | cut -d= -f2)
    echo "Docked drawing size: ${sz#*x}x${sz%x*}"
  fi
}

test_buttons() {
  echo ""
  echo "Press buttons to see their names. Waits 15 seconds after your last press."
  while true; do
    b=$("$BIN" --learn-one 15)
    [ "$b" = "none" ] && break
    echo "  $b"
  done
  echo "Done."
}

full_setup() {
  echo ""
  echo "=== Step 1: Controller ==="
  "$BIN" --list > /data/local/tmp/padkeys.list
  echo "  0) Any controller (recommended, works for friends' pads too)"
  while IFS='|' read n path name; do
    echo "  $n) $name"
  done < /data/local/tmp/padkeys.list
  printf "Choose a number: "
  read choice
  device="any"
  if [ -n "$choice" ] && [ "$choice" != "0" ]; then
    picked=$(sed -n "${choice}p" /data/local/tmp/padkeys.list | cut -d'|' -f3)
    [ -n "$picked" ] && device="$picked"
  fi
  echo "Controller: $device"

  echo ""
  echo "=== Step 2: Modifier ==="
  echo "Press the button you'll HOLD for every combo (your L5 paddle)."
  echo "You have 10 seconds..."
  mod=$("$BIN" --learn-one 10)
  if [ "$mod" = "none" ]; then
    echo "Nothing pressed. Setup cancelled, settings unchanged."
    return
  fi
  echo "Modifier: $mod"

  echo ""
  echo "=== Step 3: Combos ==="
  echo "For each action, press the button to combine with the modifier."
  echo "Just press the button itself; you don't need to hold the modifier."
  echo "To skip an action, wait 8 seconds or press the modifier."
  echo ""

  tmp="$CONF.new"
  {
    echo "# padkeys settings, written by padkeys-setup.sh on $(date)"
    echo "device=$device"
    echo "modifier=$mod"
    echo ""
  } > "$tmp"

  used=""
  echo "$ACTIONS" > /data/local/tmp/padkeys.actions
  while IFS='|' read label cmd; do
    printf "  %-26s " "$label:"
    b=$("$BIN" --learn-one 8 < /dev/null)
    if [ "$b" = "none" ] || [ "$b" = "$mod" ]; then
      echo "skipped"
      continue
    fi
    case " $used " in
      *" $b "*)
        echo "$b is already used, skipped"
        continue
        ;;
    esac
    used="$used $b"
    echo "$b"
    echo "# $label" >> "$tmp"
    echo "$b=$cmd" >> "$tmp"
  done < /data/local/tmp/padkeys.actions

  mv "$tmp" "$CONF"
  chmod 644 "$CONF"
  echo ""
  echo "Saved. padkeys will pick up the new settings within a few seconds."
}

# ---------------- Display settings ----------------

SCREENS="$DIR/screens"
MODES="/data/local/tmp/padkeys.modes"

write_docked_size() {
  # $1 = width, $2 = height (landscape). Saved in the Nova's portrait order.
  {
    echo "# Nova Dock Kit display settings. Changes apply on the next dock."
    echo "# Size is width x height in the Nova's portrait order (smaller number first)."
    echo "DOCKED_SIZE=${2}x${1}"
  } > "$DOCKCONF"
  chmod 644 "$DOCKCONF"
}

current_output() {
  echo "$(getprop persist.vendor.dp.hdisplay)x$(getprop persist.vendor.dp.vdisplay) @ $(getprop persist.vendor.dp.fps)Hz"
}

current_docked() {
  if [ -f "$DOCKCONF" ]; then
    sz=$(grep '^DOCKED_SIZE=' "$DOCKCONF" | cut -d= -f2)
    echo "${sz#*x}x${sz%x*}"
  else
    echo "1920x1080"
  fi
}

# Turn a saved DisplayDeviceInfo line into "width height fps" lines,
# rounded and without duplicates.
parse_modes() {
  grep -o 'width=[0-9]*, height=[0-9]*, fps=[0-9.]*' "$1" \
    | sed 's/width=//; s/, height=/ /; s/, fps=/ /' > "$MODES.raw"
  : > "$MODES"
  while read w h f; do
    i=${f%%.*}
    d=${f#*.}
    [ "$d" != "$f" ] && [ "${d%"${d#?}"}" -ge 5 ] 2>/dev/null && i=$((i + 1))
    line="$w $h $i"
    grep -qx "$line" "$MODES" || echo "$line" >> "$MODES"
  done < "$MODES.raw"
}

# Pick which screen's modes to use. Prints the .info path, or nothing.
choose_screen() {
  # If something is connected right now, refresh what we know about it
  info=$(dumpsys display | grep 'DisplayDeviceInfo{' | grep 'type EXTERNAL' | head -1)
  if [ -n "$info" ]; then
    name=$(echo "$info" | grep -o 'DeviceProductInfo{name=[^,]*' | head -1 | sed 's/.*name=//')
    [ -z "$name" ] && name="Unknown screen"
    safe=$(printf '%s' "$name" | tr -c 'A-Za-z0-9._-' '_')
    mkdir -p "$SCREENS"
    echo "$info" > "$SCREENS/$safe.info"
    echo "$name" > "$SCREENS/$safe.name"
  fi

  ls "$SCREENS"/*.info > /data/local/tmp/padkeys.screens 2>/dev/null
  count=$(grep -c . /data/local/tmp/padkeys.screens 2>/dev/null)
  [ -z "$count" ] && count=0
  if [ "$count" -eq 0 ]; then
    echo "" >&2
    echo "No screens known yet. Dock the Nova to a TV or monitor once" >&2
    echo "(it remembers the screen automatically), then come back here." >&2
    return
  fi
  if [ "$count" -eq 1 ]; then
    cat /data/local/tmp/padkeys.screens
    return
  fi
  echo "" >&2
  echo "Screens the Nova has been docked to:" >&2
  n=0
  while read f; do
    n=$((n + 1))
    echo "  $n) $(cat "${f%.info}.name")" >&2
  done < /data/local/tmp/padkeys.screens
  printf "Choose a screen: " >&2
  read c
  sed -n "${c}p" /data/local/tmp/padkeys.screens
}

save_original_once() {
  BK="$DIR/dp-original.conf"
  [ -f "$BK" ] && return
  {
    echo "H=$(getprop persist.vendor.dp.hdisplay)"
    echo "V=$(getprop persist.vendor.dp.vdisplay)"
    echo "F=$(getprop persist.vendor.dp.fps)"
  } > "$BK"
}

output_mode() {
  echo ""
  echo "=== Output mode (what the Nova sends to the TV/monitor) ==="
  echo "Current: $(current_output)"
  file=$(choose_screen)
  [ -z "$file" ] && return
  parse_modes "$file"
  echo ""
  echo "Modes supported by $(cat "${file%.info}.name"):"
  n=0
  while read w h f; do
    n=$((n + 1))
    echo "  $n) ${w}x${h} @ ${f}Hz"
  done < "$MODES"
  printf "Choose a number (Enter to cancel): "
  read c
  [ -z "$c" ] && { echo "Unchanged."; return; }
  pick=$(sed -n "${c}p" "$MODES")
  [ -z "$pick" ] && { echo "Not a valid choice. Unchanged."; return; }
  set -- $pick
  save_original_once
  setprop persist.vendor.dp.hdisplay "$1"
  setprop persist.vendor.dp.vdisplay "$2"
  setprop persist.vendor.dp.fps "$3"
  echo "Output set to ${1}x${2} @ ${3}Hz."
  printf "Also draw the docked screen at ${1}x${2}? Recommended. (Y/n): "
  read m
  if [ "$m" != "n" ] && [ "$m" != "N" ]; then
    write_docked_size "$1" "$2"
    echo "Docked drawing size set to ${1}x${2}."
  fi
  echo ""
  echo "Takes effect after a reboot. Don't pick an option in Retroid's"
  echo "Connect TV menu afterwards, or it will overwrite this."
  ask_reboot
}

drawing_size() {
  echo ""
  echo "=== Docked drawing size (how sharp the Nova draws when docked) ==="
  echo "Current: $(current_docked)"
  echo "Usually this should match the output mode. Lower is faster."
  echo "  1) 1280x720"
  echo "  2) 1920x1080"
  echo "  3) 2560x1440"
  echo "  4) 3840x2160 (heavy on games)"
  printf "Choose (Enter to cancel): "
  read r
  case "$r" in
    1) write_docked_size 1280 720 ;;
    2) write_docked_size 1920 1080 ;;
    3) write_docked_size 2560 1440 ;;
    4) write_docked_size 3840 2160 ;;
    *) echo "Unchanged."; return ;;
  esac
  echo "Saved. Applies the next time you dock."
}

restore_output() {
  BK="$DIR/dp-original.conf"
  if [ ! -f "$BK" ]; then
    echo "Nothing to restore. The output mode hasn't been changed from this menu."
    return
  fi
  . "$BK"
  setprop persist.vendor.dp.hdisplay "$H"
  setprop persist.vendor.dp.vdisplay "$V"
  setprop persist.vendor.dp.fps "$F"
  echo "Restored ${H}x${V} @ ${F}Hz (the setting from before your first change here)."
  ask_reboot
}

screen_aspect() {
  echo ""
  echo "=== Per-screen aspect ratio ==="
  echo "Choose whether connecting a screen switches the Nova to 16:9 or keeps 4:3."
  echo "Keep 4:3 for screens like Retroid's dual screen add-on, so the Nova's"
  echo "own screen stays full."
  file=$(choose_screen)
  [ -z "$file" ] && return
  base="${file%.info}"
  sname=$(cat "$base.name")
  if grep -q "43" "$base.aspect" 2>/dev/null; then cur="keep 4:3"; else cur="16:9"; fi
  echo ""
  echo "$sname is currently set to: $cur"
  echo "  1) Switch to 16:9 when connected (TVs and monitors)"
  echo "  2) Keep 4:3 when connected (dual screen add-on)"
  printf "Choose (Enter to cancel): "
  read a
  case "$a" in
    1) echo "169" > "$base.aspect"; echo "$sname: switch to 16:9." ;;
    2) echo "43" > "$base.aspect"; echo "$sname: keep 4:3." ;;
    *) echo "Unchanged."; return ;;
  esac
  echo "Applies the next time you connect it."
}

forget_screens() {
  printf "This also clears per-screen aspect settings. Continue? (y/N): "
  read y
  if [ "$y" != "y" ] && [ "$y" != "Y" ]; then echo "Unchanged."; return; fi
  rm -rf "$SCREENS"
  echo "Forgot all remembered screens. Dock again to relearn them."
}

ask_reboot() {
  printf "Reboot now? (y/N): "
  read r
  if [ "$r" = "y" ] || [ "$r" = "Y" ]; then
    svc power reboot || reboot
  else
    echo "OK. It will apply the next time you reboot."
  fi
}

display_menu() {
  while true; do
    echo ""
    echo "======== Display settings ========"
    echo "Output: $(current_output)   Docked drawing: $(current_docked)"
    echo "  1) Output mode (resolution + refresh rate)"
    echo "  2) Docked drawing size"
    echo "  3) Per-screen aspect (16:9 or keep 4:3)"
    echo "  4) Restore the earlier output mode"
    echo "  5) Forget remembered screens"
    echo "  6) Back"
    printf "Choose: "
    read d
    case "$d" in
      1) output_mode; pause ;;
      2) drawing_size; pause ;;
      3) screen_aspect; pause ;;
      4) restore_output; pause ;;
      5) forget_screens; pause ;;
      6|b|B|"") return ;;
    esac
  done
}

# ---------------- Main menu ----------------

while true; do
  echo ""
  echo "======== Nova Dock Kit setup ========"
  echo "  1) Controller combos (controller, modifier, combos)"
  echo "  2) Show current settings"
  echo "  3) Test buttons (show their names)"
  echo "  4) Display settings"
  echo "  5) Quit"
  printf "Choose: "
  read opt
  case "$opt" in
    1) full_setup; pause ;;
    2) show_settings; pause ;;
    3) test_buttons; pause ;;
    4) display_menu ;;
    5|q|Q) exit 0 ;;
  esac
done
