# Nova Dock Kit installer (runs inside Magisk/KernelSU/APatch during flashing)

SETTINGS="/data/adb/padkeys"

ui_print "- Nova Dock Kit"
ui_print "  Docked display switching + controller combos"

mkdir -p "$SETTINGS"

# Keep existing settings across updates
if [ ! -f "$SETTINGS/padkeys.conf" ]; then
  cp "$MODPATH/padkeys.conf.default" "$SETTINGS/padkeys.conf"
  ui_print "- Created default combo settings"
else
  ui_print "- Kept your existing combo settings"
  if ! grep -q "aspect-toggle" "$SETTINGS/padkeys.conf"; then
    if grep -q "^BTN_TL=" "$SETTINGS/padkeys.conf"; then
      ui_print "- LB is already used, so the 16:9/4:3 toggle wasn't mapped."
      ui_print "  Map it in the setup menu (Controller combos)."
    else
      printf '\n# Toggle 16:9 / 4:3 (docked)\nBTN_TL=sh /data/adb/modules/nova_dock_kit/aspect-toggle.sh\n' >> "$SETTINGS/padkeys.conf"
      ui_print "- Added the 16:9/4:3 toggle: hold your modifier + LB"
    fi
  fi
fi

if [ ! -f "$SETTINGS/dock.conf" ]; then
  cat > "$SETTINGS/dock.conf" <<'EOF'
# Nova Dock Kit display settings. Changes apply on the next dock.
# Size is width x height in the Nova's portrait order (smaller number first).
#   1080x1920 = 1080p   1440x2560 = 1440p   2160x3840 = 4K
DOCKED_SIZE=1080x1920
EOF
  ui_print "- Created default display settings (1080p docked)"
else
  ui_print "- Kept your existing display settings"
fi

# Setup menu lives in the settings folder so Termux shortcuts keep working
cp "$MODPATH/padkeys-setup.sh" "$SETTINGS/padkeys-setup.sh"

# Remove the older hand-installed versions so nothing runs twice
for f in /data/adb/service.d/dock-aspect.sh /data/adb/service.d/padkeys.sh; do
  if [ -f "$f" ]; then
    rm -f "$f"
    ui_print "- Removed old $(basename "$f") (the module replaces it)"
  fi
done
rm -f "$SETTINGS/padkeys"

# Termux shortcut: open Termux, press Enter for the setup menu
TH="/data/data/com.termux/files/home"
if [ -d "$TH" ] && ! grep -q "# padkeys shortcut" "$TH/.bashrc" 2>/dev/null; then
  OWN=$(stat -c %u:%g "$TH")
  cat >> "$TH/.bashrc" <<'EOF'

# padkeys shortcut
alias pk='su -c sh /data/adb/padkeys/padkeys-setup.sh'
if [ -z "$PADKEYS_ASKED" ]; then
  export PADKEYS_ASKED=1
  printf "Press Enter for padkeys setup, or type anything for a normal shell: "
  read -r pk_ans
  [ -z "$pk_ans" ] && su -c sh /data/adb/padkeys/padkeys-setup.sh
fi
EOF
  [ -f "$TH/.bash_profile" ] || echo '[ -f ~/.bashrc ] && . ~/.bashrc' > "$TH/.bash_profile"
  chown "$OWN" "$TH/.bashrc" "$TH/.bash_profile"
  chmod 600 "$TH/.bashrc" "$TH/.bash_profile"
  restorecon "$TH/.bashrc" "$TH/.bash_profile" 2>/dev/null
  ui_print "- Added the Termux shortcut (open Termux, press Enter)"
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/padkeys" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/aspect-toggle.sh" 0 0 0755
set_perm "$MODPATH/padkeys-setup.sh" 0 0 0755
set_perm "$SETTINGS/padkeys-setup.sh" 0 0 0755

ui_print "- Done. Reboot to start."
ui_print "  Change combos: open Termux and press Enter,"
ui_print "  or run: su -c sh /data/adb/padkeys/padkeys-setup.sh"
