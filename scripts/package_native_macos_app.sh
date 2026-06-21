#!/usr/bin/env bash
set -euo pipefail

EXECUTABLE_NAME="Fond"
# APP_NAME="${1:-Fond}"
APP_NAME="基金助手"
BUNDLE_ID="local.fond.native"
MIN_SYSTEM_VERSION="14.0"
ICON_NAME="AppIcon"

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
ICON_SVG="$ROOT_DIR/Resources/${ICON_NAME}.svg"
ICONSET_DIR="$BUILD_DIR/${ICON_NAME}.iconset"
ICON_PREVIEW_PNG="$BUILD_DIR/${ICON_NAME}-1024.png"
ICNS_PATH="$APP_RESOURCES/${ICON_NAME}.icns"

if [[ ! -f "$ICON_SVG" ]]; then
  echo "Missing app icon source: $ICON_SVG" >&2
  exit 1
fi

for tool in qlmanage sips iconutil; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Required tool not found: $tool" >&2
    exit 1
  fi
done

generate_app_icon() {
  local source_svg="$1"
  local iconset_dir="$2"
  local preview_png="$3"
  local output_icns="$4"
  local rendered_png

  rm -rf "$iconset_dir" "$preview_png"
  mkdir -p "$iconset_dir"

  /usr/bin/qlmanage -t -s 1024 -o "$BUILD_DIR" "$source_svg" >/dev/null 2>&1
  rendered_png="$BUILD_DIR/$(basename "$source_svg").png"

  if [[ ! -f "$rendered_png" ]]; then
    echo "Failed to render SVG icon: $source_svg" >&2
    exit 1
  fi

  mv "$rendered_png" "$preview_png"

  /usr/bin/sips -z 16 16 "$preview_png" --out "$iconset_dir/icon_16x16.png" >/dev/null
  /usr/bin/sips -z 32 32 "$preview_png" --out "$iconset_dir/icon_16x16@2x.png" >/dev/null
  /usr/bin/sips -z 32 32 "$preview_png" --out "$iconset_dir/icon_32x32.png" >/dev/null
  /usr/bin/sips -z 64 64 "$preview_png" --out "$iconset_dir/icon_32x32@2x.png" >/dev/null
  /usr/bin/sips -z 128 128 "$preview_png" --out "$iconset_dir/icon_128x128.png" >/dev/null
  /usr/bin/sips -z 256 256 "$preview_png" --out "$iconset_dir/icon_128x128@2x.png" >/dev/null
  /usr/bin/sips -z 256 256 "$preview_png" --out "$iconset_dir/icon_256x256.png" >/dev/null
  /usr/bin/sips -z 512 512 "$preview_png" --out "$iconset_dir/icon_256x256@2x.png" >/dev/null
  /usr/bin/sips -z 512 512 "$preview_png" --out "$iconset_dir/icon_512x512.png" >/dev/null
  cp "$preview_png" "$iconset_dir/icon_512x512@2x.png"

  /usr/bin/iconutil -c icns "$iconset_dir" -o "$output_icns"
  rm -rf "$iconset_dir" "$preview_png"
}

cd "$ROOT_DIR"
swift build -c release --arch arm64
BUILD_BINARY="$(swift build -c release --arch arm64 --show-bin-path)/$EXECUTABLE_NAME"

rm -rf "$APP_BUNDLE" "$DMG_ROOT" "$DMG_PATH"
mkdir -p "$APP_MACOS" "$APP_RESOURCES" "$DMG_ROOT"
cp "$BUILD_BINARY" "$APP_BINARY"
chmod +x "$APP_BINARY"
cp "$ROOT_DIR"/*.json "$APP_RESOURCES"/
generate_app_icon "$ICON_SVG" "$ICONSET_DIR" "$ICON_PREVIEW_PNG" "$ICNS_PATH"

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
  <key>CFBundleIconFile</key>
  <string>$ICON_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.3.5</string>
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
echo "Icon: $ICNS_PATH"
