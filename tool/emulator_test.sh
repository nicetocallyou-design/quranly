#!/usr/bin/env bash
set -uo pipefail
mkdir -p shots
adb root; sleep 5; adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d "\r")" = 1 ]; do sleep 2; done
adb shell settings put global auto_time_zone 0 && adb shell setprop persist.sys.timezone Asia/Makassar
flutter drive -d emulator-5554 --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart; status=$?
adb logcat -d | grep -iE 'quranly|AdhanService|AndroidRuntime' | tail -300 > shots/logcat.txt || true
exit $status
