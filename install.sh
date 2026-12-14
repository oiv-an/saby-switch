#!/bin/bash
# saby-switch installer. Run as your normal user from the repo folder:  ./install.sh
# Asks for the admin password once (sudo). Re-run after updating the repo.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SS_DIR="/usr/local/libexec/saby-switch"
SUDOERS="/etc/sudoers.d/saby-switch"
APP_NAME="Saby Switch.app"
APP_DIR="$HOME/Applications"
USER_NAME="$(/usr/bin/id -un)"

if [[ "$(/usr/bin/uname -s)" != "Darwin" ]]; then
  echo "saby-switch works only on macOS"; exit 1
fi
if [[ "$(/usr/bin/id -u)" -eq 0 ]]; then
  echo "Run as your normal user, not with sudo: ./install.sh"; exit 1
fi
if [[ ! -d /Applications/Saby.app ]]; then
  echo "WARNING: /Applications/Saby.app not found — installing anyway."
fi

echo "Installing for user: $USER_NAME"
echo "Admin password is needed once to install root-owned scripts and the sudoers rule."

TMP_SUDOERS="$(/usr/bin/mktemp)"
trap 'rm -f "$TMP_SUDOERS"' EXIT
# "" after each command = no arguments allowed.
cat > "$TMP_SUDOERS" <<EOF
# saby-switch: run the two root-owned on/off scripts without a password.
$USER_NAME ALL=(root) NOPASSWD: $SS_DIR/saby-on-root.sh "", $SS_DIR/saby-off-root.sh ""
EOF
/usr/sbin/visudo -cf "$TMP_SUDOERS" >/dev/null

/usr/bin/sudo /bin/bash -euo pipefail -c '
  REPO="$1"; SS_DIR="$2"; SUDOERS="$3"; TMP_SUDOERS="$4"
  # Every parent must be root-owned and not group/other writable, otherwise a user
  # process could swap the directory and gain root through the sudoers rule.
  /bin/mkdir -p /usr/local/libexec
  for d in /usr /usr/local /usr/local/libexec; do
    owner="$(/usr/bin/stat -f "%Su" "$d")"; mode="$(/usr/bin/stat -f "%Lp" "$d")"
    if [[ "$owner" != "root" ]] || (( (8#$mode & 8#022) != 0 )); then
      echo "ERROR: $d is owned by $owner with mode $mode; it must be root-owned and not group/other writable."
      echo "Fix: sudo chown root:wheel $d && sudo chmod 755 $d"
      exit 1
    fi
  done
  /usr/bin/install -d -o root -g wheel -m 755 "$SS_DIR"
  /usr/bin/install -o root -g wheel -m 644 "$REPO/libexec/lib.sh" "$SS_DIR/lib.sh"
  for f in saby-on-root.sh saby-off-root.sh saby-switch; do
    /usr/bin/install -o root -g wheel -m 755 "$REPO/libexec/$f" "$SS_DIR/$f"
  done
  /usr/bin/install -o root -g wheel -m 440 "$TMP_SUDOERS" "$SUDOERS"
' _ "$REPO" "$SS_DIR" "$SUDOERS" "$TMP_SUDOERS"

# Build the app outside the repo index (.noindex keeps Spotlight from listing a second copy).
BUILD="$REPO/build.noindex"
/bin/mkdir -p "$BUILD" "$APP_DIR"
/bin/rm -rf "$BUILD/$APP_NAME"
/usr/bin/osacompile -o "$BUILD/$APP_NAME" "$REPO/src/saby-switch.applescript"
/bin/rm -rf "$APP_DIR/$APP_NAME"
/bin/cp -R "$BUILD/$APP_NAME" "$APP_DIR/$APP_NAME"
/usr/bin/xattr -dr com.apple.quarantine "$APP_DIR/$APP_NAME" 2>/dev/null || true

echo
echo "Installed:"
echo "  $SS_DIR/  (root-owned scripts)"
echo "  $SUDOERS  (passwordless rule for the two on/off scripts only)"
echo "  $APP_DIR/$APP_NAME"
echo
echo "CLI: $SS_DIR/saby-switch on | off | state"
echo
"$SS_DIR/saby-switch" state
