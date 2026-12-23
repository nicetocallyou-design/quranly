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
# Adhan recordings (CC0, Wikimedia Commons). Not stored in git.
raw=android/app/src/main/res/raw
fetch(){ curl -fsSL --retry 4 -A "QuranlyBuild/1.0 (https://github.com/nicetocallyou-design/quranly)" -o "$2" "https://commons.wikimedia.org/wiki/Special:FilePath/$1"; head -c 4 "$2" | grep -q OggS; }
fetch Beautiful_adhan.ogg $raw/adhan_full.ogg
fetch Adhan.ogg $raw/adhan_short.ogg
ls -l $raw
