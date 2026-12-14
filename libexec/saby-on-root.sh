#!/bin/bash
# saby-switch: privileged part of "on". Runs as root via sudo (see install.sh). Takes no arguments.
set -uo pipefail
source "/usr/local/libexec/saby-switch/lib.sh"

if [[ "$(/usr/bin/id -u)" -ne 0 ]]; then
  echo "ERROR: must run as root"
  exit 1
fi

# 1. Put parked browser bridges back.
for pair in "${NMH_DIRS[@]}"; do
  dir="${pair%|*}"
  tag="${pair##*|}"
  for name in "${NMH_NAMES[@]}"; do
    src="$SS_PARKED/$tag-$name"
    if [[ -f "$src" ]]; then
      /bin/mkdir -p "$dir"
      /bin/mv "$src" "$dir/$name"
      echo "  bridge restored: $tag/$name"
    fi
  done
done

# 2. Saby Center daemons.
for pair in "${SYSTEM_DAEMONS[@]}"; do
  label="${pair%|*}"
  plist="${pair##*|}"
  /bin/launchctl enable "system/$label" 2>/dev/null || true
  [[ -f "$plist" ]] && /bin/launchctl bootstrap system "$plist" 2>/dev/null || true
done

# 3. Restore CA trust, but only if saby-switch removed it earlier
#    (never adds trust the user did not have before).
if [[ -f "$SS_CA_MARKER" ]]; then
  if ca_is_trusted; then
    echo "  CA trust already on: $CA_NAME"
    /bin/rm -f "$SS_CA_MARKER"
  elif pem="$(ca_export_verified)"; then
    if /usr/bin/security add-trusted-cert -d -r trustRoot -k "$CA_KEYCHAIN" "$pem"; then
      echo "  CA trust restored: $CA_NAME"
      /bin/rm -f "$SS_CA_MARKER"
    fi
    /bin/rm -f "$pem"
  fi
fi

echo "  root part done"
