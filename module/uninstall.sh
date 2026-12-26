#!/system/bin/sh
# Runs when the module is removed: put the screen back to normal.
(
  until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
  wm size reset
) &
