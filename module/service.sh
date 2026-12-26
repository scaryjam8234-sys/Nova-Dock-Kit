#!/system/bin/sh
# Nova Dock Kit: starts the dock watcher and padkeys after boot.

MODDIR=${0%/*}
SETTINGS="/data/adb/padkeys"
DOCKLOG="/data/local/tmp/dock-aspect.log"
PADLOG="/data/local/tmp/padkeys.log"

until [ "$(getprop sys.boot_completed)" = "1" ]; do
  sleep 2
done
sleep 5

# ---------- Docked display switching ----------

# Save the connected screen's supported modes so the setup menu can offer
# them later, even when the Nova is in handheld mode.
remember_screen() {
  info=$(dumpsys display | grep 'DisplayDeviceInfo{' | grep 'type EXTERNAL' | head -1)
  [ -z "$info" ] && return
  name=$(echo "$info" | grep -o 'DeviceProductInfo{name=[^,]*' | head -1 | sed 's/.*name=//')
  [ -z "$name" ] && name="Unknown screen"
  safe=$(printf '%s' "$name" | tr -c 'A-Za-z0-9._-' '_')
  mkdir -p "$SETTINGS/screens"
  echo "$info" > "$SETTINGS/screens/$safe.info"
  echo "$name" > "$SETTINGS/screens/$safe.name"
}

dock_loop() {
  wm size reset
  rm -f /data/local/tmp/novadock.43
  last="undocked"
  echo "$(date) started, undocked" > "$DOCKLOG"
  while true; do
    if dumpsys display | grep -q "type EXTERNAL"; then
      now="docked"
    else
      now="undocked"
    fi
    if [ "$now" != "$last" ]; then
      if [ "$now" = "docked" ]; then
        rm -f /data/local/tmp/novadock.43
        remember_screen
        DOCKED_SIZE="1080x1920"
        [ -f "$SETTINGS/dock.conf" ] && . "$SETTINGS/dock.conf"
        wm size "$DOCKED_SIZE"
        echo "$(date) docked ($DOCKED_SIZE)" >> "$DOCKLOG"
      else
        rm -f /data/local/tmp/novadock.43
        wm size reset
        echo "$(date) undocked" >> "$DOCKLOG"
      fi
      last="$now"
    fi
    sleep 3
  done
}

# ---------- Controller combos ----------
pad_loop() {
  echo "$(date) boot" > "$PADLOG"
  while true; do
    "$MODDIR/padkeys" >> "$PADLOG" 2>&1
    echo "$(date) padkeys exited, restarting" >> "$PADLOG"
    sleep 3
  done
}

dock_loop &
pad_loop &
