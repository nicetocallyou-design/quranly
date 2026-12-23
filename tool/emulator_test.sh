#!/usr/bin/env bash
set -uo pipefail
mkdir -p shots
adb root && adb wait-for-device && adb shell settings put global auto_time_zone 0 && adb shell setprop persist.sys.timezone Asia/Makassar
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart; status=$?
adb logcat -d | grep -iE 'quranly|AdhanService|AndroidRuntime' | tail -300 > shots/logcat.txt || true
exit $status
