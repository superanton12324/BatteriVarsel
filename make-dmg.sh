#!/bin/bash
# Builds the app and packs it in a DMG with a shortcut to the Applications folder.
set -euo pipefail
cd "$(dirname "$0")"

./build.sh
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
ditto BatteriVarsel.app "$STAGE/Batteri-varsel.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Batteri-varsel" -srcfolder "$STAGE" -format UDZO -ov Batteri-varsel.dmg
