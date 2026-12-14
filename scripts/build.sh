#!/bin/bash
# Build Saby Switch.app with the payload inside.
#   scripts/build.sh            unsigned local build -> build.noindex/Saby Switch.app
#   scripts/build.sh --sign     + Developer ID signature, notarization, staple, Saby-Switch.zip
# Signing needs SIGN_IDENTITY (and NOTARY_PROFILE for notarization), e.g.
#   SIGN_IDENTITY="Developer ID Application: Name (TEAMID)" NOTARY_PROFILE=my-notary scripts/build.sh --sign
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/build.noindex"
APP="$BUILD/Saby Switch.app"
ZIP="$BUILD/Saby-Switch.zip"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"

/bin/rm -rf "$APP" "$ZIP"
/bin/mkdir -p "$BUILD"
/usr/bin/osacompile -o "$APP" "$ROOT/src/saby-switch.applescript"

PAYLOAD="$APP/Contents/Resources/payload"
/bin/mkdir -p "$PAYLOAD"
for f in lib.sh saby-switch saby-on-root.sh saby-off-root.sh install-root.sh update.sh; do
  /bin/cp "$ROOT/libexec/$f" "$PAYLOAD/$f"
done
/bin/cp "$ROOT/uninstall.sh" "$PAYLOAD/uninstall.sh"
/bin/cp "$ROOT/VERSION" "$PAYLOAD/VERSION"
/bin/chmod 755 "$PAYLOAD"/*.sh "$PAYLOAD/saby-switch"
/bin/chmod 644 "$PAYLOAD/lib.sh" "$PAYLOAD/VERSION"

PLIST="$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier pro.ivol.saby-switch" "$PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string pro.ivol.saby-switch" "$PLIST"
for key in CFBundleShortVersionString CFBundleVersion; do
  /usr/libexec/PlistBuddy -c "Set :$key $VERSION" "$PLIST" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :$key string $VERSION" "$PLIST"
done
/usr/bin/xattr -cr "$APP"

if [[ "${1:-}" != "--sign" ]]; then
  echo "built (unsigned): $APP  version $VERSION"
  exit 0
fi

: "${SIGN_IDENTITY:?set SIGN_IDENTITY}"
/usr/bin/timeout -k 5 120 /usr/bin/codesign --force --deep --options runtime --timestamp \
  --sign "$SIGN_IDENTITY" "$APP"
/usr/bin/codesign --verify --deep --strict "$APP"
echo "signed: $APP"

/usr/bin/ditto -c -k --keepParent "$APP" "$ZIP"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  /usr/bin/timeout -k 5 1800 /usr/bin/xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  /usr/bin/xcrun stapler staple "$APP"
  /bin/rm -f "$ZIP"
  /usr/bin/ditto -c -k --keepParent "$APP" "$ZIP"
  /usr/sbin/spctl -a -vv "$APP"
fi
echo "release archive: $ZIP  version $VERSION"
