#!/bin/bash
# saby-switch uninstaller. Run as your normal user:
#   /usr/local/libexec/saby-switch/uninstall.sh     (or ./uninstall.sh from the repo)
# Restores everything saby-switch parked (browser bridges, Saby Center daemons, CA trust),
# then removes the scripts, the sudoers rule and the app. Saby itself is not touched.
set -uo pipefail

SS_DIR="/usr/local/libexec/saby-switch"
SS_STATE_DIR="/Library/Application Support/saby-switch"
SUDOERS="/etc/sudoers.d/saby-switch"
APPS=("$HOME/Applications/Saby Switch.app" "/Applications/Saby Switch.app")

if [[ "$(/usr/bin/id -u)" -eq 0 ]]; then
  echo "Run as your normal user, not with sudo"; exit 1
fi

echo "Admin password may be asked once."
/usr/bin/sudo /bin/bash -c '
  SS_DIR="$1"; SS_STATE_DIR="$2"; SUDOERS="$3"
  if [[ -x "$SS_DIR/saby-on-root.sh" ]]; then
    echo "Restoring parked components..."
    "$SS_DIR/saby-on-root.sh" || echo "WARNING: restore step failed"
  fi
  left="$(/bin/ls -A "$SS_STATE_DIR/nmh-parked" 2>/dev/null)"
  if [[ -n "$left" ]]; then
    echo "WARNING: some parked files were not restored, kept in $SS_STATE_DIR/nmh-parked:"
    echo "$left"
  else
    /bin/rm -rf "$SS_STATE_DIR"
  fi
  /bin/rm -rf "$SS_DIR" "$SUDOERS"
' _ "$SS_DIR" "$SS_STATE_DIR" "$SUDOERS"

for app in "${APPS[@]}"; do
  [[ -d "$app" ]] && /bin/rm -rf "$app" && echo "removed $app"
done

echo "saby-switch removed. Saby autorun at login stays disabled; enable it in Saby settings if needed."
