#!/usr/bin/env bash
# Creates the Android host project with the pinned Flutter SDK, then lays QURANLY's native code on top.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf android
flutter create --platforms=android --org com.nuckdesign --project-name quranly . >/dev/null
rm -f test/widget_test.dart
# Replace the template's icons, styles and activity with ours.
rm -rf android/app/src/main/res android/app/src/main/kotlin android/app/src/main/java
cp -r android_overlay/. android/
python3 - <<'PY'
import re
p='android/app/build.gradle.kts'; s=open(p).read()
s=re.sub(r'minSdk\s*=\s*[\w.]+','minSdk = 26',s)
s+='''
dependencies {
    implementation("com.batoulapps.adhan:adhan:1.2.1")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
'''
open(p,'w').write(s)
PY
# Adhan recordings are downloaded at build time, not stored in git.
./tool/fetch_adhan.sh android/app/src/main/res/raw
ls -l android/app/src/main/res/raw
./tool/fetch_photos.sh assets/photos
ls -l assets/photos
