#!/system/bin/sh
# Shown when you tap "Action" on the module in Magisk: a quick status report.

MODDIR=${0%/*}

echo "===== Nova Dock Kit status ====="
echo ""
if dumpsys display | grep -q "type EXTERNAL"; then
  if [ -f /data/local/tmp/novadock.43 ]; then
    echo "Dock: TV/monitor connected (switched to 4:3 by the toggle)"
  else
    echo "Dock: TV/monitor connected (16:9)"
  fi
else
  echo "Dock: handheld (no TV/monitor)"
fi
wm size
echo "TV output mode: $(getprop persist.vendor.dp.hdisplay)x$(getprop persist.vendor.dp.vdisplay) @ $(getprop persist.vendor.dp.fps)Hz"
echo ""
echo "Controllers padkeys can see:"
"$MODDIR/padkeys" --list | while IFS='|' read n path name; do
  echo "  $name"
done
echo ""
echo "Combo settings:"
grep -v '^#' /data/adb/padkeys/padkeys.conf | grep -v '^$' | sed 's/^/  /'
echo ""
echo "Recent display log:"
tail -3 /data/local/tmp/dock-aspect.log 2>/dev/null | sed 's/^/  /'
echo ""
echo "Recent padkeys log:"
tail -4 /data/local/tmp/padkeys.log 2>/dev/null | sed 's/^/  /'
echo ""
echo "Change combos: open Termux and press Enter."
