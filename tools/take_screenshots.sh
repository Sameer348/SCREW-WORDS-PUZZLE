#!/bin/bash
# Captures App Store screenshots from a booted simulator using the DEBUG screenshot mode.
# Usage: tools/take_screenshots.sh <simulator-udid> <output-dir>
set -euo pipefail
UDID="$1"; OUT="$2"
BUNDLE=com.qurat.screwwordquest
mkdir -p "$OUT"
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true
shot() {
  local name="$1" screen="$2" wait="${3:-7}"
  xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" -SWQDemo YES -SWQScreen "$screen" >/dev/null
  sleep "$wait"
  xcrun simctl io "$UDID" screenshot --type=png "$OUT/$name.png" >/dev/null 2>&1
  echo "saved $OUT/$name.png"
}
shot 01_home home
shot 02_gameplay game:24
shot 03_levels levels
shot 04_hard_level game:72
shot 05_stats stats
shot 06_tutorial tutorial
