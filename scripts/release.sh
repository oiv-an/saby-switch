#!/bin/bash
# Publish a GitHub release for the version in VERSION.
# Release notes = the "## [x.y.z]" section of CHANGELOG.md (shown to users in the update dialog).
# Prerequisites: scripts/build.sh --sign done, gh CLI logged in, working tree committed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
TAG="v$VERSION"
ZIP="$ROOT/build.noindex/Saby-Switch.zip"

cd "$ROOT"
[[ -f "$ZIP" ]] || { echo "ERROR: $ZIP missing, run scripts/build.sh --sign"; exit 1; }
[[ -z "$(git status --porcelain)" ]] || { echo "ERROR: commit your changes first"; exit 1; }

NOTES="$(/usr/bin/awk -v v="$VERSION" '
  $0 ~ "^## \\[" v "\\]" {on=1; next}
  on && /^## \[/ {exit}
  on {print}
' CHANGELOG.md | sed -e '/./,$!d')"
[[ -n "$NOTES" ]] || { echo "ERROR: no CHANGELOG.md section for [$VERSION]"; exit 1; }

# The app is the only thing users run: check its version matches.
APP_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT/build.noindex/Saby Switch.app/Contents/Info.plist")"
[[ "$APP_VERSION" == "$VERSION" ]] || { echo "ERROR: built app is $APP_VERSION, VERSION is $VERSION — rebuild"; exit 1; }

git tag -a "$TAG" -m "Saby Switch $VERSION" 2>/dev/null || echo "tag $TAG exists"
git push origin HEAD "$TAG"
gh release create "$TAG" "$ZIP" --title "Saby Switch $VERSION" --notes "$NOTES"
echo "released $TAG"
