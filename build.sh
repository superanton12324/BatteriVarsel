#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

APP="BatteriVarsel.app"
rm -rf "$APP" AppIcon.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" AppIcon.iconset

# One build per Mac type, joined into a single app that runs on macOS 13 and later.
for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" -framework IOKit main.swift Popup.swift Scenes.swift -o "BatteriVarsel-$arch"
done
lipo -create BatteriVarsel-arm64 BatteriVarsel-x86_64 -output "$APP/Contents/MacOS/BatteriVarsel"
rm BatteriVarsel-arm64 BatteriVarsel-x86_64
cp Info.plist "$APP/Contents/Info.plist"

"$APP/Contents/MacOS/BatteriVarsel" --icon AppIcon.iconset
iconutil -c icns AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$APP"
echo "Built $(pwd)/$APP"
