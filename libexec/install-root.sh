#!/bin/bash
# saby-switch: privileged installer. Runs as root, called by the app (administrator prompt)
# or by install.sh. Copies the payload next to it into /usr/local/libexec/saby-switch/
# and writes the sudoers rule for the given user.
# Usage: install-root.sh <user>
set -euo pipefail

PAYLOAD="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SS_DIR="/usr/local/libexec/saby-switch"
SUDOERS="/etc/sudoers.d/saby-switch"
USER_NAME="${1:?usage: install-root.sh <user>}"

if [[ "$(/usr/bin/id -u)" -ne 0 ]]; then
  echo "ERROR: run as root"; exit 1
fi
/usr/bin/id "$USER_NAME" >/dev/null
if [[ ! "$USER_NAME" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "ERROR: unexpected user name: $USER_NAME"; exit 1
fi

# Every parent must be root-owned and not group/other writable, otherwise a user
# process could swap the directory and gain root through the sudoers rule.
/bin/mkdir -p /usr/local/libexec
for d in /usr /usr/local /usr/local/libexec; do
  owner="$(/usr/bin/stat -f '%Su' "$d")"; mode="$(/usr/bin/stat -f '%Lp' "$d")"
  if [[ "$owner" != "root" ]] || (( (8#$mode & 8#022) != 0 )); then
    echo "ERROR: $d is owned by $owner with mode $mode; it must be root-owned and not group/other writable."
    echo "Fix: sudo chown root:wheel $d && sudo chmod 755 $d"
    exit 1
  fi
done

/usr/bin/install -d -o root -g wheel -m 755 "$SS_DIR"
for f in lib.sh VERSION; do
  /usr/bin/install -o root -g wheel -m 644 "$PAYLOAD/$f" "$SS_DIR/$f"
done
for f in saby-switch saby-on-root.sh saby-off-root.sh uninstall.sh; do
  /usr/bin/install -o root -g wheel -m 755 "$PAYLOAD/$f" "$SS_DIR/$f"
done

# "" after each command = no arguments allowed.
TMP="$(/usr/bin/mktemp)"
cat > "$TMP" <<EOF
# saby-switch: run the two root-owned on/off scripts without a password.
$USER_NAME ALL=(root) NOPASSWD: $SS_DIR/saby-on-root.sh "", $SS_DIR/saby-off-root.sh ""
EOF
/usr/sbin/visudo -cf "$TMP" >/dev/null
/usr/bin/install -o root -g wheel -m 440 "$TMP" "$SUDOERS"
/bin/rm -f "$TMP"

echo "installed saby-switch $(cat "$SS_DIR/VERSION") for $USER_NAME"
