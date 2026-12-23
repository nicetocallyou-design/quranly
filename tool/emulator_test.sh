#!/usr/bin/env bash
set -uo pipefail
mkdir -p shots
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart; status=$?
adb logcat -d | grep -iE 'quranly|AdhanService|AndroidRuntime' | tail -300 > shots/logcat.txt || true
exit $status
