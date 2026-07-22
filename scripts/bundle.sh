#!/bin/bash
# Builds Moonitor (release) and wraps the binary into a launchable Moonitor.app bundle.
# No Xcode required - uses Swift Package Manager + a hand-written Info.plist.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"   # project root
SRC="$ROOT/src"
APP="$ROOT/Monitor.app"

cd "$SRC"
echo "==> swift build -c release"
swift build -c release

BIN="$SRC/.build/release/moonitor"
if [ ! -f "$BIN" ]; then
  echo "ERROR: built binary not found at $BIN" >&2
  exit 1
fi

echo "==> packaging $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/moonitor"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Monitor</string>
  <key>CFBundleDisplayName</key><string>Monitor</string>
  <key>CFBundleIdentifier</key><string>com.joe.moonitor</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleShortVersionString</key><string>0.2.0</string>
  <key>CFBundleExecutable</key><string>moonitor</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticTermination</key><false/>
</dict>
</plist>
PLIST

echo "==> done: $APP"
echo "    launch: open \"$APP\""
