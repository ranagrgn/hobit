#!/bin/bash
# Builds the watch app, opens it in a watch simulator and takes screenshots.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p screenshots
xcodegen generate

UDID=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d["udid"] for rt, ds in sorted(json.load(sys.stdin)["devices"].items())
         if "watchOS" in rt for d in ds]
print(found[-1] if found else "")')
if [ -z "$UDID" ]; then
  echo "No watch simulator on this Mac"; xcrun simctl list; exit 1
fi

xcodebuild -project HobitWatchPreview.xcodeproj -scheme HobitWatch \
  -configuration Debug -destination "id=$UDID" -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO build

xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl install "$UDID" build/Build/Products/Debug-watchsimulator/HobitWatch.app
SIMCTL_CHILD_HOBIT_DEMO=1 xcrun simctl launch "$UDID" com.hobit.watchpreview
sleep 12
xcrun simctl io "$UDID" screenshot screenshots/1-liste.png
sleep 25
xcrun simctl io "$UDID" screenshot screenshots/2-isaretlendi.png
