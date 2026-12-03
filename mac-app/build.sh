#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
rm -rf build && mkdir -p build/Scorekeeper.app/Contents/{MacOS,Resources}
APP=build/Scorekeeper.app
# universal binary: Apple Silicon + Intel, macOS 12+
swiftc -O -target arm64-apple-macos12  -o build/sk-arm64  main.swift
swiftc -O -target x86_64-apple-macos12 -o build/sk-x86_64 main.swift
lipo -create build/sk-arm64 build/sk-x86_64 -output $APP/Contents/MacOS/Scorekeeper
cp Info.plist $APP/Contents/Info.plist
cp ../Scorekeeper.html $APP/Contents/Resources/index.html
# icon
swiftc -O -o build/mkicon icon.swift && build/mkicon build/icon1024.png
mkdir -p build/AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s build/icon1024.png --out build/AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) build/icon1024.png --out build/AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o $APP/Contents/Resources/AppIcon.icns
codesign --force --deep --sign - $APP
cd build && ditto -c -k --keepParent Scorekeeper.app Scorekeeper-mac.zip
echo BUILD_OK
