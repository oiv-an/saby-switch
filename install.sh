#!/bin/bash
# saby-switch installer from source (developers). Regular users just open Saby Switch.app
# from the GitHub release: it installs itself on first run.
# Run as your normal user from the repo folder:  ./install.sh   (admin password once)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="Saby Switch.app"
APP_DIR="$HOME/Applications"

if [[ "$(/usr/bin/uname -s)" != "Darwin" ]]; then
  echo "saby-switch works only on macOS"; exit 1
fi
if [[ "$(/usr/bin/id -u)" -eq 0 ]]; then
  echo "Run as your normal user, not with sudo: ./install.sh"; exit 1
fi
[[ -d /Applications/Saby.app ]] || echo "WARNING: /Applications/Saby.app not found — installing anyway."

"$REPO/scripts/build.sh"
BUILT="$REPO/build.noindex/$APP_NAME"

echo "Admin password is needed once to install root-owned scripts and the sudoers rule."
/usr/bin/sudo /bin/bash "$BUILT/Contents/Resources/payload/install-root.sh" "$(/usr/bin/id -un)"

/bin/mkdir -p "$APP_DIR"
/bin/rm -rf "$APP_DIR/$APP_NAME"
/usr/bin/ditto "$BUILT" "$APP_DIR/$APP_NAME"

echo
echo "Installed: $APP_DIR/$APP_NAME"
echo "CLI: /usr/local/libexec/saby-switch/saby-switch on | off | state"
echo
/usr/local/libexec/saby-switch/saby-switch state
