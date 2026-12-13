# Sourced by build-app.sh and install.sh. Signs a local (non-release) build.
#
# Why not plain ad hoc: an ad hoc signature's identity is its cdhash, which
# changes on every rebuild. macOS then treats each rebuild as a new app --
# every Keychain token read prompts again (blocking launch until answered)
# and SMAppService cannot keep a Login Items record for the embedded
# controller LaunchAgent ("Launch agent not running"). An "Apple Development"
# certificate gives every rebuild the same designated requirement.
#
# Never auto-picks "Developer ID Application": that identity is reserved for
# notarized releases (sign-and-notarize-dmg.sh), and verify-distribution.sh
# treats it as a release signature.
#
# Override: LOCAL_CODESIGN_IDENTITY="<name or SHA-1>"; "-" forces ad hoc.

local_codesign_identity() {
  if [ -n "${LOCAL_CODESIGN_IDENTITY:-}" ]; then
    printf '%s\n' "$LOCAL_CODESIGN_IDENTITY"
    return
  fi
  local found
  found="$(security find-identity -v -p codesigning 2>/dev/null \
    | sed -n 's/.*[[:space:]]\([0-9A-F]\{40\}\)[[:space:]]"Apple Development: .*/\1/p' \
    | head -n 1)"
  printf '%s\n' "${found:--}"
}

# Signs the embedded controller first (it lives in Resources/, where --deep
# only seals it as a resource), then the app bundle.
sign_local_app() {
  local app="$1"
  local identity
  identity="$(local_codesign_identity)"
  local controller="$app/Contents/Resources/ModelSwitchboardController"
  if [ -f "$controller" ]; then
    codesign --force --sign "$identity" "$controller" >/dev/null 2>&1 \
      || codesign --force --sign - "$controller" >/dev/null 2>&1 || true
  fi
  codesign --force --deep --sign "$identity" "$app" >/dev/null 2>&1 \
    || codesign --force --deep --sign - "$app" >/dev/null 2>&1 || true
}
