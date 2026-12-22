#!/bin/bash
# Builds Harry.app into ./dist. Needs only Apple's free command line tools.
set -euo pipefail
cd "$(dirname "$0")/.."
for A in arm64 x86_64; do swift build -c release --arch $A; done
APP=dist/Harry.app; rm -rf dist; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create -output "$APP/Contents/MacOS/Harry" $(for A in arm64 x86_64; do echo "$(swift build -c release --arch $A --show-bin-path)/Harry"; done)
cp -R Resources/Art Resources/layout.json "$APP/Contents/Resources/"
sips -z 512 512 Resources/icon.png --out dist/i.png >/dev/null; mkdir dist/I.iconset
for s in 16 32 128 256 512; do sips -z $s $s dist/i.png --out dist/I.iconset/icon_${s}x${s}.png >/dev/null; done
iconutil -c icns dist/I.iconset -o "$APP/Contents/Resources/Harry.icns"; rm -rf dist/I.iconset dist/i.png
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Harry</string><key>CFBundleExecutable</key><string>Harry</string><key>CFBundleIdentifier</key><string>app.harry.companion</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>0.1</string><key>CFBundleVersion</key><string>${GITHUB_RUN_NUMBER:-1}</string>
<key>CFBundleIconFile</key><string>Harry</string><key>LSMinimumSystemVersion</key><string>15.0</string><key>LSUIElement</key><true/><key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - --identifier app.harry.companion "$APP"
codesign --verify --strict "$APP"
if [ "${1:-}" = "--install" ]; then mkdir -p ~/Applications; rm -rf ~/Applications/Harry.app; cp -R "$APP" ~/Applications/; open ~/Applications/Harry.app; fi
echo "Built $APP"
