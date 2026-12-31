#!/bin/bash
# Builds "build/Meepso Cursor.app" for Apple silicon and Intel. Needs only Apple's Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${VERSION:-1.2.0}"; VERSION="${VERSION#v}"
ARCHS="${ARCHS:-arm64 x86_64}"   # ARCHS=arm64 is quicker while developing
DONE="build/Meepso Cursor.app"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
APP="$TMP/Meepso Cursor.app"   # put together here, so a build that fails leaves the last good app alone

# Command Line Tools sometimes ship an SDK newer than their compiler, so pick one that really compiles.
echo 'import AppKit; print(NSApplication.shared)' > "$TMP/probe.swift"
works() { SDKROOT="$1" swiftc -typecheck "$TMP/probe.swift" >/dev/null 2>&1; }
SDK=""
for s in "$(xcrun --show-sdk-path 2>/dev/null || true)" $(ls -d /Library/Developer/CommandLineTools/SDKs/MacOSX[0-9]*.*.sdk 2>/dev/null | sort -rV); do
  if [ -n "$s" ] && works "$s"; then SDK="$s"; break; fi
done
[ -n "$SDK" ] || { echo "No usable macOS SDK found. Run: xcode-select --install" >&2; exit 1; }
export SDKROOT="$SDK"

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
pids=()
for arch in $ARCHS; do
  swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" -module-name MeepsoCursor Sources/*.swift -o "$TMP/$arch" & pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
lipo -create $(for a in $ARCHS; do echo "$TMP/$a"; done) -output "$APP/Contents/MacOS/MeepsoCursor"

cp -R Resources/Models "$APP/Contents/Resources/"
mkdir "$TMP/icon.iconset"
for s in 16 32 128 256 512; do
  sips -z $s $s Resources/icon.png --out "$TMP/icon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) Resources/icon.png --out "$TMP/icon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$TMP/icon.iconset" -o "$APP/Contents/Resources/icon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>app.meepsocursor.MeepsoCursor</string>
<key>CFBundleName</key><string>Meepso Cursor</string>
<key>CFBundleExecutable</key><string>MeepsoCursor</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
mkdir -p build; rm -rf "$DONE"; mv "$APP" "$DONE"; APP="$DONE"
rm -f build/MeepsoCursor.zip
ditto -c -k --keepParent "$APP" build/MeepsoCursor.zip
echo "Built $APP and build/MeepsoCursor.zip"
