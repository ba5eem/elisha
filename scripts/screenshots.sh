#!/usr/bin/env bash
# Builds Elisha for the simulator and screenshots key screens on an iPhone
# and an iPad, using the DEBUG-only -route launch argument.
# Usage: scripts/screenshots.sh [output-dir]
set -euo pipefail
OUT="${1:-screenshots}"
mkdir -p "$OUT"
BUNDLE=com.ba5eem.elisha

pick() { # $1 = name prefix
  xcrun simctl list devices available -j | python3 -c '
import json, sys
prefix = sys.argv[1]
devices = json.load(sys.stdin)["devices"]
for rt in sorted((k for k in devices if "iOS" in k), reverse=True):
    for d in devices[rt]:
        if d["name"].startswith(prefix):
            print(d["udid"]); sys.exit(0)
' "$1"
}

xcodebuild build -project Elisha.xcodeproj -scheme Elisha -configuration Debug \
  -destination "generic/platform=iOS Simulator" -derivedDataPath build CODE_SIGNING_ALLOWED=NO -quiet
APP=$(find build/Build/Products/Debug-iphonesimulator -maxdepth 1 -name "Elisha.app" | head -1)

ROUTES=("home" "map" "region:0" "game:0:0" "game:0:1" "game:0:2" "game:0:3" "game:0:4" "game:0:5" "game:0:6" "game:0:7" "game:0:8" "game:6:8" "game:8:7" "treasures")

for DEVICE in iPhone iPad; do
  UDID=$(pick "$DEVICE")
  [ -z "$UDID" ] && continue
  xcrun simctl boot "$UDID" || true
  xcrun simctl bootstatus "$UDID" -b
  xcrun simctl install "$UDID" "$APP"
  for R in "${ROUTES[@]}"; do
    for HINT in "" "-showHint"; do
      case "$R" in game:*) ;; *) [ -n "$HINT" ] && continue ;; esac
      xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
      xcrun simctl launch "$UDID" "$BUNDLE" -route "$R" $HINT -AppleLanguages "(en)" >/dev/null
      sleep 3
      NAME="${DEVICE}_${R//:/-}${HINT:+_hint}.png"
      xcrun simctl io "$UDID" screenshot "$OUT/$NAME" >/dev/null 2>&1
    done
  done
  xcrun simctl shutdown "$UDID" || true
done
ls "$OUT"
