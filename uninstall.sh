#!/bin/bash
# saby-switch uninstaller. Run as your normal user:  ./uninstall.sh
# Restores everything saby-switch parked (browser bridges, Saby Center daemons, CA trust),
# then removes the scripts, the sudoers rule and the app. Saby itself is not touched.
set -uo pipefail

SS_DIR="/usr/local/libexec/saby-switch"
SS_STATE_DIR="/Library/Application Support/saby-switch"
SUDOERS="/etc/sudoers.d/saby-switch"
APP="$HOME/Applications/Saby Switch.app"

if [[ "$(/usr/bin/id -u)" -eq 0 ]]; then
  echo "Run as your normal user, not with sudo: ./uninstall.sh"; exit 1
fi

if [[ -x "$SS_DIR/saby-on-root.sh" ]]; then
  echo "Restoring parked components..."
  /usr/bin/sudo "$SS_DIR/saby-on-root.sh" || echo "WARNING: restore step failed"
fi

/usr/bin/sudo /bin/bash -c '
  SS_STATE_DIR="$1"
  left="$(/bin/ls -A "$SS_STATE_DIR/nmh-parked" 2>/dev/null)"
  if [[ -n "$left" ]]; then
    echo "WARNING: some parked files were not restored, kept in $SS_STATE_DIR/nmh-parked:"
    echo "$left"
  else
    /bin/rm -rf "$SS_STATE_DIR"
  fi
' _ "$SS_STATE_DIR"
/usr/bin/sudo /bin/rm -rf "$SS_DIR" "$SUDOERS"
/bin/rm -rf "$APP"

echo "saby-switch removed. Saby autorun at login stays disabled; enable it in Saby settings if needed."
