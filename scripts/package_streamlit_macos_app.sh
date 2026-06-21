#!/usr/bin/env bash
set -euo pipefail

APP_NAME="基金助手"
APP_DISPLAY_NAME="基金助手"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STREAMLIT_DIR="$ROOT_DIR/apps/streamlit"
BUILD_DIR="$ROOT_DIR/build/streamlit"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
APP_SOURCE_DIR="$RESOURCES_DIR/app"
VENV_DIR="$RESOURCES_DIR/venv"
DMG_ROOT="$BUILD_DIR/dmgroot"
DMG_PATH="$BUILD_DIR/$APP_NAME.dmg"

rm -rf "$BUILD_DIR"
mkdir -p "$MACOS_DIR" "$APP_SOURCE_DIR" "$VENV_DIR" "$DMG_ROOT"

cp "$STREAMLIT_DIR/app.py" "$APP_SOURCE_DIR/"
cp "$STREAMLIT_DIR/requirements.txt" "$APP_SOURCE_DIR/"
cp -R "$STREAMLIT_DIR/fond_web" "$APP_SOURCE_DIR/"
if [[ -d "$STREAMLIT_DIR/data" ]]; then
  cp -R "$STREAMLIT_DIR/data" "$APP_SOURCE_DIR/"
fi

/usr/bin/python3 -m venv "$VENV_DIR"
"$VENV_DIR/bin/python" -m pip install --upgrade pip
"$VENV_DIR/bin/python" -m pip install -r "$STREAMLIT_DIR/requirements.txt"

cat > "$CONTENTS_DIR/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>local.fond.streamlit</string>
  <key>CFBundleName</key>
  <string>$APP_DISPLAY_NAME</string>
  <key>CFBundleDisplayName</key>
  <string>$APP_DISPLAY_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>12.0</string>
</dict>
</plist>
PLIST

cat > "$MACOS_DIR/$APP_NAME" <<'LAUNCHER'
#!/usr/bin/env bash
set -euo pipefail

CONTENTS_DIR="$(cd "$(dirname "$0")/.." && pwd)"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
PYTHON="$RESOURCES_DIR/venv/bin/python"
APP_DIR="$RESOURCES_DIR/app"
DATA_DIR="$HOME/Library/Application Support/Fond"
LOG_FILE="$DATA_DIR/Fond.log"
PID_FILE="$DATA_DIR/Fond.pid"

mkdir -p "$DATA_DIR"
export FOND_DATA_DIR="$DATA_DIR"
export STREAMLIT_BROWSER_GATHER_USAGE_STATS=false

if [[ -f "$PID_FILE" ]]; then
  OLD_PID="$(cat "$PID_FILE" 2>/dev/null || true)"
  if [[ "$OLD_PID" =~ ^[0-9]+$ ]] && /bin/kill -0 "$OLD_PID" >/dev/null 2>&1; then
    /bin/kill "$OLD_PID" >/dev/null 2>&1 || true
    sleep 0.5
  fi
fi

PORT="$("$PYTHON" - <<'PY'
import socket

for port in range(8501, 8600):
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        try:
            sock.bind(("127.0.0.1", port))
        except OSError:
            continue
        print(port)
        break
else:
    raise SystemExit("No available local port between 8501 and 8599")
PY
)"

cd "$APP_DIR"
"$PYTHON" -m streamlit run "$APP_DIR/app.py" \
  --server.address 127.0.0.1 \
  --server.port "$PORT" \
  --server.headless true \
  --browser.gatherUsageStats false \
  --global.developmentMode false \
  > "$LOG_FILE" 2>&1 &

SERVER_PID=$!
echo "$SERVER_PID" > "$PID_FILE"
trap 'rm -f "$PID_FILE"' EXIT

for _ in {1..50}; do
  if /usr/bin/curl -fsS "http://127.0.0.1:$PORT/_stcore/health" >/dev/null 2>&1; then
    /usr/bin/open "http://127.0.0.1:$PORT"
    wait "$SERVER_PID"
    exit $?
  fi
  sleep 0.2
done

/usr/bin/open "http://127.0.0.1:$PORT"
wait "$SERVER_PID"
LAUNCHER

chmod +x "$MACOS_DIR/$APP_NAME"
ln -s /Applications "$DMG_ROOT/Applications"
cp -R "$APP_BUNDLE" "$DMG_ROOT/"

/usr/bin/hdiutil create \
  -volname "$APP_DISPLAY_NAME" \
  -srcfolder "$DMG_ROOT" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "Created: $APP_BUNDLE"
echo "Created: $DMG_PATH"
