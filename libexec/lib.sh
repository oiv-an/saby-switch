# saby-switch: shared constants. Sourced by every script, macOS /bin/bash 3.2 compatible.
# Installed root-owned into /usr/local/libexec/saby-switch/ — edit the repo copy and re-run install.sh.

SS_DIR="/usr/local/libexec/saby-switch"
SS_STATE_DIR="/Library/Application Support/saby-switch"
SS_PARKED="$SS_STATE_DIR/nmh-parked"
SS_CA_MARKER="$SS_STATE_DIR/ca-trust-removed"

SABY_APP="/Applications/Saby.app"
# Main Saby process: old layout and the SabyBase.app layout (Saby 26.5+).
SABY_MAIN_PATTERN='^/Applications/Saby\.app/Contents/MacOS/(SabyBase\.app/Contents/MacOS/)?saby$'
SABY_CENTER_PATTERN='^/Applications/Saby Center\.app/Contents/MacOS/sabycenter'

# System-wide browser native-messaging host dirs: "<dir>|<tag>".
NMH_DIRS=(
  "/Library/Google/Chrome/NativeMessagingHosts|chrome"
  "/Library/Application Support/Chromium/NativeMessagingHosts|chromium"
  "/Library/Application Support/Mozilla/NativeMessagingHosts|mozilla"
  "/Library/Application Support/Yandex/YandexBrowser/NativeMessagingHosts|yandex"
  "/Library/Microsoft/Edge/NativeMessagingHosts|edge"
)
# Browser bridges of the signing stack: Saby plugin, Gosplugin, CryptoPro, Rutoken.
NMH_NAMES=(
  "ru.tensor.sbis_plugin_nmh.json"
  "chrome.gosuslugi.plugin.json"
  "opera.gosuslugi.plugin.json"
  "firefox.gosuslugi.plugin.json"
  "ru.cryptopro.nmcades.json"
  "ru.rtlabs.ifcplugin.json"
)

# System daemons of Saby Center: "<label>|<plist>".
SYSTEM_DAEMONS=(
  "ru.sbis.sabycenter_service|/Library/LaunchDaemons/ru.sbis.sabycenter.plist"
  "ru.saby.sabycenter_checker|/Library/LaunchDaemons/ru.saby.sabycenter_checker.plist"
)

# Per-user agents: Saby plugin autorun at login, Gosplugin (KeepAlive).
USER_AGENTS=(ru.sbis.sbis3plugin_autorun ru.iitrust.guagent)
GOSPLUGIN_LABEL="ru.iitrust.guagent"
GOSPLUGIN_PLIST="/Library/LaunchAgents/gosuslugi.plugin.plist"

# Everything that gets killed on "off".
KILL_PATTERNS=(
  '^/Applications/Saby\.app/'
  '^/Applications/Saby Center\.app/'
  '^/Applications/Sbis3PluginDiagnostics\.app/'
  '^/Library/Tensor/Saby/'
  '^/Library/Tensor/Saby Center/'
  '^/Library/NmhTransport/'
  '^/Applications/Госплагин\.app/'
  '^/Applications/CryptoPro_ECP\.app/'
  '^/Library/Internet Plug-Ins/IFCPlugin\.plugin/'
)

# Root CA that Saby's "install CA certificates" step marks fully trusted in macOS.
# "off" removes only the trust (certificate stays in the keychain), "on" restores it.
CA_NAME="Russian Trusted Root CA"
CA_SHA1="8FF915CCAB7BC16F8C5C8099D53E0E115B3AEC2F"
CA_KEYCHAIN="/Library/Keychains/System.keychain"

ca_is_trusted() {
  /usr/bin/security dump-trust-settings -d 2>/dev/null | grep -q "$CA_NAME"
}

# Exports the CA to a temp PEM and prints its path if the SHA-1 matches; fails otherwise.
ca_export_verified() {
  local pem fp
  pem="$(/usr/bin/mktemp -t saby-switch-ca)" || return 1
  if ! /usr/bin/security find-certificate -c "$CA_NAME" -p "$CA_KEYCHAIN" > "$pem" 2>/dev/null; then
    rm -f "$pem"; return 1
  fi
  fp="$(/usr/bin/openssl x509 -in "$pem" -noout -fingerprint -sha1 2>/dev/null | sed 's/.*=//; s/://g')"
  if [[ "$fp" != "$CA_SHA1" ]]; then
    echo "  WARNING: $CA_NAME SHA-1 mismatch ($fp), trust not changed" >&2
    rm -f "$pem"; return 1
  fi
  echo "$pem"
}
