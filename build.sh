#!/bin/bash
# Builds "Canon Shutter Count.app" and a zip for release into ./dist
set -e
cd "$(dirname "$0")"
APP="dist/Canon Shutter Count.app"
rm -rf dist && mkdir -p "$APP/Contents/MacOS"
cp src/Info.plist "$APP/Contents/Info.plist"
cp src/ShutterCount.sh "$APP/Contents/MacOS/ShutterCount"
chmod +x "$APP/Contents/MacOS/ShutterCount"
(cd dist && zip -qrX "Canon-Shutter-Count.zip" "Canon Shutter Count.app")
echo "Built dist/Canon-Shutter-Count.zip"
