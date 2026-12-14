# Releasing a new version

1. Bump `VERSION` (e.g. `1.0.1`).
2. Add a `## [1.0.1] — YYYY-MM-DD` section to `CHANGELOG.md` with «Добавлено» / «Изменено» / «Исправлено».
   This text is what users see in the in-app update dialog.
3. Commit.
4. Build, sign, notarize:
   ```bash
   SIGN_IDENTITY="Developer ID Application: <Name> (<TEAMID>)" NOTARY_PROFILE=<keychain-profile> scripts/build.sh --sign
   ```
5. Publish: `scripts/release.sh` (tags `v<VERSION>`, pushes, creates the GitHub release with `Saby-Switch.zip` and the changelog section as notes).

Installed apps pick the release up on their next launch. The updater accepts only apps signed by Team ID set in `libexec/update.sh` (`TEAM_ID`) and accepted by Gatekeeper — keep it in sync with the signing identity.
