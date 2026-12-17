#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

APP="BatteriVarsel.app"
rm -rf "$APP" AppIcon.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" AppIcon.iconset

swiftc -O -swift-version 5 -framework IOKit main.swift Popup.swift -o "$APP/Contents/MacOS/BatteriVarsel"
cp Info.plist "$APP/Contents/Info.plist"

"$APP/Contents/MacOS/BatteriVarsel" --icon AppIcon.iconset
iconutil -c icns AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$APP"
echo "Built $(pwd)/$APP"
