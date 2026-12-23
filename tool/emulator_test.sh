#!/usr/bin/env bash
set -uo pipefail
mkdir -p shots
( i=0; while true; do adb exec-out screencap -p > shots/$(printf %03d $i).png 2>/dev/null; i=$((i+1)); sleep 3; done ) & SHOTS=$!
flutter test integration_test/app_test.dart; status=$?
kill $SHOTS
adb logcat -d | grep -iE 'quranly|AdhanService|AndroidRuntime' | tail -300 > shots/logcat.txt || true
exit $status
