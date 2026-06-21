#!/usr/bin/env bash
set -euo pipefail

EXECUTABLE_NAME="Fond"
# APP_NAME="${1:-Fond}"
APP_NAME="基金助手"
BUNDLE_ID="local.fond.native"
MIN_SYSTEM_VERSION="14.0"

if [[ -z "$APP_NAME" ]]; then
  echo "Usage: $0 [应用名称]" >&2
  exit 1
fi
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$ROOT_DIR/build"
NATIVE_BUILD_DIR="$BUILD_DIR/native"
APP_BUNDLE="$NATIVE_BUILD_DIR/$APP_NAME.app"
APP_CONTENTS="$APP_BUNDLE/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_RESOURCES="$APP_CONTENTS/Resources"
APP_BINARY="$APP_MACOS/$EXECUTABLE_NAME"
INFO_PLIST="$APP_CONTENTS/Info.plist"
DMG_ROOT="$BUILD_DIR/native-dmgroot"
DMG_PATH="$BUILD_DIR/${APP_NAME}-Native.dmg"

cd "$ROOT_DIR"
swift build -c release --arch arm64
BUILD_BINARY="$(swift build -c release --arch arm64 --show-bin-path)/$EXECUTABLE_NAME"

rm -rf "$APP_BUNDLE" "$DMG_ROOT" "$DMG_PATH"
mkdir -p "$APP_MACOS" "$APP_RESOURCES" "$DMG_ROOT"
cp "$BUILD_BINARY" "$APP_BINARY"
chmod +x "$APP_BINARY"
cp "$ROOT_DIR"/*.json "$APP_RESOURCES"/

cat >"$INFO_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>$EXECUTABLE_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundleDisplayName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>2.0.0</string>
  <key>CFBundleVersion</key>
  <string>2</string>
  <key>LSMinimumSystemVersion</key>
  <string>$MIN_SYSTEM_VERSION</string>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
  <key>NSAppTransportSecurity</key>
  <dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
  </dict>
</dict>
</plist>
PLIST

/usr/bin/codesign --force --sign - "$APP_BUNDLE" >/dev/null

ln -s /Applications "$DMG_ROOT/Applications"
cp -R "$APP_BUNDLE" "$DMG_ROOT/"

/usr/bin/hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$DMG_ROOT" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "Created: $APP_BUNDLE"
echo "Created: $DMG_PATH"
