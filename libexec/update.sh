#!/bin/bash
# saby-switch updater. Ships inside Saby Switch.app (Contents/Resources/payload/), runs as the user.
#   update.sh check <current-version>  -> "OK" | "UPDATE <version>" + release notes (plain text)
#   update.sh apply <app-path>         -> download latest release, verify signature, replace app,
#                                         reinstall root components (one administrator prompt)
set -uo pipefail

REPO_SLUG="oiv-an/saby-switch"
API="https://api.github.com/repos/$REPO_SLUG/releases/latest"
TEAM_ID="DS7F734RRM"
ASSET_NAME="Saby-Switch.zip"
APP_NAME="Saby Switch.app"
CACHE="${TMPDIR:-/tmp}/saby-switch-update"

json_get() { # file key -> raw value (plutil understands JSON on macOS 12+)
  /usr/bin/plutil -extract "$2" raw -o - "$1" 2>/dev/null
}

# 1 if $1 > $2 (numeric dotted versions, leading "v" ignored).
version_gt() {
  local a="${1#v}" b="${2#v}" i x y
  IFS=. read -r -a A <<< "$a"
  IFS=. read -r -a B <<< "$b"
  for i in 0 1 2 3; do
    x="${A[$i]:-0}"; y="${B[$i]:-0}"
    x="${x//[^0-9]/}"; y="${y//[^0-9]/}"
    x="${x:-0}"; y="${y:-0}"
    (( 10#$x > 10#$y )) && return 0
    (( 10#$x < 10#$y )) && return 1
  done
  return 1
}

fetch_release() {
  /bin/mkdir -p "$CACHE"
  /usr/bin/curl -fsSL --max-time 8 -H "Accept: application/vnd.github+json" "$API" -o "$CACHE/latest.json"
}

cmd_check() {
  local current="${1:?current version}" tag body
  fetch_release || { echo "OK"; return 0; }   # offline / rate-limited: stay quiet
  tag="$(json_get "$CACHE/latest.json" tag_name)" || { echo "OK"; return 0; }
  if version_gt "$tag" "$current"; then
    echo "UPDATE ${tag#v}"
    body="$(json_get "$CACHE/latest.json" body)"
    # Markdown -> plain text for the dialog.
    printf '%s\n' "$body" | sed -E \
      -e 's/\r$//' \
      -e 's/^#{1,6} *//' \
      -e 's/^[-*] /• /' \
      -e 's/\*\*([^*]+)\*\*/\1/g' \
      -e 's/`([^`]+)`/\1/g' \
      | /usr/bin/awk 'NF || prev {print} {prev=NF}' | head -40
  else
    echo "OK"
  fi
}

cmd_apply() {
  local app_path="${1:?app path}" url count i name work new_app team user
  fetch_release || { echo "ERROR: cannot reach GitHub"; exit 1; }

  url=""
  count="$(/usr/bin/plutil -extract assets raw -o - "$CACHE/latest.json" 2>/dev/null || echo 0)"
  for ((i = 0; i < count; i++)); do
    name="$(json_get "$CACHE/latest.json" "assets.$i.name")"
    if [[ "$name" == "$ASSET_NAME" ]]; then
      url="$(json_get "$CACHE/latest.json" "assets.$i.browser_download_url")"
    fi
  done
  case "$url" in
    https://github.com/$REPO_SLUG/releases/download/*) ;;
    *) echo "ERROR: release asset $ASSET_NAME not found"; exit 1 ;;
  esac

  work="$CACHE/work"
  /bin/rm -rf "$work"; /bin/mkdir -p "$work"
  /usr/bin/curl -fsSL --max-time 120 "$url" -o "$work/$ASSET_NAME" || { echo "ERROR: download failed"; exit 1; }
  /usr/bin/ditto -x -k "$work/$ASSET_NAME" "$work/x" || { echo "ERROR: bad archive"; exit 1; }
  new_app="$work/x/$APP_NAME"
  [[ -d "$new_app" ]] || { echo "ERROR: $APP_NAME not in archive"; exit 1; }

  # Only accept an app signed by the project's Developer ID and accepted by Gatekeeper.
  /usr/bin/codesign --verify --deep --strict "$new_app" 2>/dev/null || { echo "ERROR: signature invalid"; exit 1; }
  team="$(/usr/bin/codesign -dv "$new_app" 2>&1 | sed -n 's/^TeamIdentifier=//p')"
  [[ "$team" == "$TEAM_ID" ]] || { echo "ERROR: unexpected signer ($team)"; exit 1; }
  /usr/sbin/spctl -a -t exec "$new_app" 2>/dev/null || { echo "ERROR: rejected by Gatekeeper"; exit 1; }

  # Root components first (one administrator prompt); app files only after that succeeds.
  user="$(/usr/bin/id -un)"
  /usr/bin/osascript -e "do shell script \"/bin/bash \" & quoted form of \"$new_app/Contents/Resources/payload/install-root.sh\" & \" $user\" with administrator privileges" \
    || { echo "ERROR: administrator step cancelled"; exit 1; }

  /bin/rm -rf "$app_path.old"
  /bin/mv "$app_path" "$app_path.old" || { echo "ERROR: cannot replace $app_path"; exit 1; }
  if ! /usr/bin/ditto "$new_app" "$app_path"; then
    /bin/mv "$app_path.old" "$app_path"
    echo "ERROR: copy failed, old version restored"; exit 1
  fi
  /bin/rm -rf "$app_path.old" "$work"
  echo "UPDATED"
}

case "${1:-}" in
  check) cmd_check "${2:-0}" ;;
  apply) cmd_apply "${2:-}" ;;
  *) echo "Usage: update.sh check <version> | apply <app-path>"; exit 2 ;;
esac
