#!/usr/bin/env bash
set -euo pipefail

EXECUTABLE_NAME="Fond"
APP_NAME="基金助手"
BUNDLE_ID="local.fond.native"
MIN_SYSTEM_VERSION="14.0"
ICON_NAME="AppIcon"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_DIR="$ROOT_DIR/build"
FINAL_DMG="$OUTPUT_DIR/${APP_NAME}-Native.dmg"
FINAL_APP_DIR="$OUTPUT_DIR/native"
FINAL_APP="$FINAL_APP_DIR/$APP_NAME.app"
ICON_SVG="$ROOT_DIR/assets/${ICON_NAME}.svg"

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/fond-package.XXXXXX")"
APP_BUNDLE="$WORK_DIR/$APP_NAME.app"
APP_CONTENTS="$APP_BUNDLE/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_RESOURCES="$APP_CONTENTS/Resources"
APP_BINARY="$APP_MACOS/$EXECUTABLE_NAME"
INFO_PLIST="$APP_CONTENTS/Info.plist"
DMG_ROOT="$WORK_DIR/dmgroot"
TEMP_DMG="$WORK_DIR/${APP_NAME}-Native.dmg"
ICONSET_DIR="$WORK_DIR/${ICON_NAME}.iconset"
ICON_PREVIEW_PNG="$WORK_DIR/${ICON_NAME}-1024.png"
ICNS_PATH="$APP_RESOURCES/${ICON_NAME}.icns"
MOUNT_DIR="$WORK_DIR/mount"

cleanup() {
  if /sbin/mount | /usr/bin/grep -Fq " on $MOUNT_DIR "; then
    /usr/bin/hdiutil detach "$MOUNT_DIR" >/dev/null 2>&1 || true
  fi
  /bin/rm -rf "$WORK_DIR"
}
trap cleanup EXIT

if [[ ! -f "$ICON_SVG" ]]; then
  echo "Missing app icon source: $ICON_SVG" >&2
  exit 1
fi

for tool in qlmanage sips iconutil codesign hdiutil xattr ditto; do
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

  mkdir -p "$iconset_dir"

  /usr/bin/qlmanage -t -s 1024 -o "$WORK_DIR" "$source_svg" >/dev/null 2>&1
  rendered_png="$WORK_DIR/$(basename "$source_svg").png"

  if [[ ! -f "$rendered_png" ]]; then
    echo "Failed to render SVG icon: $source_svg" >&2
    exit 1
  fi

  /bin/mv "$rendered_png" "$preview_png"

  /usr/bin/sips -z 16 16 "$preview_png" --out "$iconset_dir/icon_16x16.png" >/dev/null
  /usr/bin/sips -z 32 32 "$preview_png" --out "$iconset_dir/icon_16x16@2x.png" >/dev/null
  /usr/bin/sips -z 32 32 "$preview_png" --out "$iconset_dir/icon_32x32.png" >/dev/null
  /usr/bin/sips -z 64 64 "$preview_png" --out "$iconset_dir/icon_32x32@2x.png" >/dev/null
  /usr/bin/sips -z 128 128 "$preview_png" --out "$iconset_dir/icon_128x128.png" >/dev/null
  /usr/bin/sips -z 256 256 "$preview_png" --out "$iconset_dir/icon_128x128@2x.png" >/dev/null
  /usr/bin/sips -z 256 256 "$preview_png" --out "$iconset_dir/icon_256x256.png" >/dev/null
  /usr/bin/sips -z 512 512 "$preview_png" --out "$iconset_dir/icon_256x256@2x.png" >/dev/null
  /usr/bin/sips -z 512 512 "$preview_png" --out "$iconset_dir/icon_512x512.png" >/dev/null
  /bin/cp "$preview_png" "$iconset_dir/icon_512x512@2x.png"

  /usr/bin/iconutil -c icns "$iconset_dir" -o "$output_icns"
}

mkdir -p "$OUTPUT_DIR" "$FINAL_APP_DIR"

cd "$ROOT_DIR"
swift build -c release --arch arm64
BUILD_BINARY="$(swift build -c release --arch arm64 --show-bin-path)/$EXECUTABLE_NAME"

mkdir -p "$APP_MACOS" "$APP_RESOURCES" "$DMG_ROOT"
/bin/cp "$BUILD_BINARY" "$APP_BINARY"
/bin/chmod +x "$APP_BINARY"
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

# 在系统临时目录中清理所有 Finder、AppleDouble 和扩展属性元数据。
/usr/bin/find "$APP_BUNDLE" -name '._*' -delete
/usr/bin/xattr -cr "$APP_BUNDLE"

/usr/bin/codesign --force --sign - "$APP_BUNDLE" >/dev/null
/usr/bin/codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

/bin/ln -s /Applications "$DMG_ROOT/Applications"
COPYFILE_DISABLE=1 /usr/bin/ditto --noextattr --noqtn "$APP_BUNDLE" "$DMG_ROOT/$APP_NAME.app"
/usr/bin/xattr -cr "$DMG_ROOT/$APP_NAME.app"
/usr/bin/codesign --verify --deep --strict --verbose=2 "$DMG_ROOT/$APP_NAME.app"

/usr/bin/hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$DMG_ROOT" \
  -ov \
  -format UDZO \
  "$TEMP_DMG"

# 挂载生成的 DMG，再次验证其中的应用签名。
mkdir -p "$MOUNT_DIR"
/usr/bin/hdiutil attach "$TEMP_DMG" -nobrowse -readonly -mountpoint "$MOUNT_DIR" >/dev/null
/usr/bin/codesign --verify --deep --strict --verbose=2 "$MOUNT_DIR/$APP_NAME.app"
/usr/bin/hdiutil detach "$MOUNT_DIR" >/dev/null

/bin/rm -f "$FINAL_DMG"
/bin/mv "$TEMP_DMG" "$FINAL_DMG"

# 额外保留一个开发用 .app 副本；发布时以 DMG 内的应用为准。
/bin/rm -rf "$FINAL_APP"
COPYFILE_DISABLE=1 /usr/bin/ditto --noextattr --noqtn "$APP_BUNDLE" "$FINAL_APP"
/usr/bin/xattr -cr "$FINAL_APP" || true

echo "Created release DMG: $FINAL_DMG"
echo "Created development app copy: $FINAL_APP"
echo "Verified signed app inside DMG successfully."
