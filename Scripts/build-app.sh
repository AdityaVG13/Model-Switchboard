#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="${CONFIGURATION:-Release}"
DIST_DIR="$ROOT_DIR/dist"
APP_NAME="Model Switchboard.app"
PRODUCT_NAME="ModelSwitchboard.app"
SOURCE_APP="$ROOT_DIR/.xcodebuild/Build/Products/$CONFIGURATION/$PRODUCT_NAME"
TARGET_APP="$DIST_DIR/$APP_NAME"
# shellcheck source=Scripts/codesign-local.sh
. "$ROOT_DIR/Scripts/codesign-local.sh"

strip_macho_binaries() {
  local bundle_path="$1"
  local candidate
  local description

  while IFS= read -r -d '' candidate; do
    description="$(file -b "$candidate" 2>/dev/null || true)"
    if [[ "$description" == *"Mach-O"* ]]; then
      xcrun strip -S -x "$candidate" >/dev/null
    fi
  done < <(find "$bundle_path" -type f -print0)
}

cd "$ROOT_DIR"
# Skip nested embed; build-app embeds once into SOURCE_APP then copies to dist.
SKIP_CONTROLLER_EMBED=1 CONFIGURATION="$CONFIGURATION" \
  "$ROOT_DIR/Scripts/build-xcode-app.sh" >/dev/null
"$ROOT_DIR/Scripts/embed-controller.sh" "$SOURCE_APP" >/dev/null

rm -rf "$TARGET_APP"
mkdir -p "$DIST_DIR"
cp -R "$SOURCE_APP" "$TARGET_APP"
strip_macho_binaries "$TARGET_APP"
xattr -dr com.apple.quarantine "$TARGET_APP" >/dev/null 2>&1 || true
sign_local_app "$TARGET_APP"

printf 'app=%s\n' "$TARGET_APP"
