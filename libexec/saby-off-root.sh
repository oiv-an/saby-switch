#!/bin/bash
# saby-switch: privileged part of "off". Runs as root via sudo (see install.sh). Takes no arguments.
set -uo pipefail
source "/usr/local/libexec/saby-switch/lib.sh"

if [[ "$(/usr/bin/id -u)" -ne 0 ]]; then
  echo "ERROR: must run as root"
  exit 1
fi

/bin/mkdir -p "$SS_PARKED"
/bin/chmod 755 "$SS_STATE_DIR"

# 1. Saby Center daemons: disable and unload.
for pair in "${SYSTEM_DAEMONS[@]}"; do
  label="${pair%|*}"
  /bin/launchctl disable "system/$label" 2>/dev/null || true
  /bin/launchctl bootout "system/$label" 2>/dev/null || true
done

# 2. Park browser bridges: without them a web page cannot start the signing helpers.
for pair in "${NMH_DIRS[@]}"; do
  dir="${pair%|*}"
  tag="${pair##*|}"
  for name in "${NMH_NAMES[@]}"; do
    if [[ -f "$dir/$name" ]]; then
      /bin/mv "$dir/$name" "$SS_PARKED/$tag-$name"
      echo "  bridge parked: $tag/$name"
    fi
  done
done

# 3. Remove macOS trust for the root CA (certificate itself stays in the keychain).
#    A marker remembers that saby-switch did it, so "on" restores only what was there.
if ca_is_trusted; then
  if pem="$(ca_export_verified)"; then
    if /usr/bin/security remove-trusted-cert -d "$pem"; then
      /usr/bin/touch "$SS_CA_MARKER"
      echo "  CA trust removed: $CA_NAME"
    fi
    /bin/rm -f "$pem"
  fi
fi

# 4. Stop everything still running.
for p in "${KILL_PATTERNS[@]}"; do
  /usr/bin/pkill -TERM -f "$p" 2>/dev/null || true
done
sleep 3
for p in "${KILL_PATTERNS[@]}"; do
  /usr/bin/pkill -KILL -f "$p" 2>/dev/null || true
done

echo "  root part done"
