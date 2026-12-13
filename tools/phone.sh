#!/usr/bin/env bash
# Builds the game and puts it on the phone plugged in by USB, then opens it.
#   tools/phone.sh            build, install, open
#   tools/phone.sh shot NAME  screenshot the phone into shots/phone-NAME.png (only while the game is in front)
#   tools/phone.sh log        the game's log since it opened
# Needs the tools in C:\devwork\tools (see README.md, "Testing on the phone").
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
GODOT=/c/devwork/tools/godot/Godot_v4.7.2-stable_win64_console.exe
ADB=/c/devwork/tools/android-sdk/platform-tools/adb.exe
PKG=com.chickenbanana.city2064.dev

front() { "$ADB" shell dumpsys activity activities | grep -m1 topResumedActivity | grep -q "$PKG"; }

case "${1:-run}" in
  shot)
    front || { echo "The game is not in front on the phone: no screenshot taken."; exit 1; }
    mkdir -p "$HERE/shots"
    "$ADB" exec-out screencap -p > "$HERE/shots/phone-${2:-now}.png"
    echo "$HERE/shots/phone-${2:-now}.png"
    ;;
  log)
    "$ADB" logcat -d -s godot:* | tail -n "${2:-60}"
    ;;
  run)
    mkdir -p "$HERE/godot/build"
    t0=$(date +%s)
    "$GODOT" --headless --path "$HERE/godot" --export-debug "Android" "$HERE/godot/build/city-2064.apk" 2>&1 | grep -E "ERROR|SCRIPT ERROR|Signed" || true
    t1=$(date +%s)
    "$ADB" install -r "$HERE/godot/build/city-2064.apk" | tail -1
    "$ADB" logcat -c
    "$ADB" shell am force-stop "$PKG"
    "$ADB" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > /dev/null
    echo "built in $((t1 - t0))s, on the phone in $(( $(date +%s) - t1 ))s"
    ;;
esac
