#!/system/bin/sh
# Nova Dock Kit: switch between 16:9 and 4:3 while docked.
# Mapped to a controller combo (default: hold R3 + LB).
# The next dock always starts in 16:9 again.

SETTINGS="/data/adb/padkeys"
FLAG="/data/local/tmp/novadock.43"
LOG="/data/local/tmp/dock-aspect.log"

# Only does anything while docked
dumpsys display | grep -q "type EXTERNAL" || exit 0

if [ -f "$FLAG" ]; then
  DOCKED_SIZE="1080x1920"
  [ -f "$SETTINGS/dock.conf" ] && . "$SETTINGS/dock.conf"
  wm size "$DOCKED_SIZE"
  rm -f "$FLAG"
  echo "$(date) toggle: 16:9 ($DOCKED_SIZE)" >> "$LOG"
else
  wm size reset
  touch "$FLAG"
  echo "$(date) toggle: 4:3" >> "$LOG"
fi
