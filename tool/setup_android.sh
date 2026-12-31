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
# Release signing uses the owner's permanent key when CI provides it; without it, the debug key.
s=s.replace('    buildTypes {','''    signingConfigs {
        System.getenv("KEYSTORE_FILE")?.let { path ->
            create("owner") {
                storeFile = file(path)
                storePassword = System.getenv("KEYSTORE_PASSWORD")
                keyAlias = "quranly"
                keyPassword = System.getenv("KEYSTORE_PASSWORD")
            }
        }
    }

    buildTypes {''',1)
line='signingConfig = signingConfigs.getByName("debug")'
assert line in s, 'Flutter template changed: signing line not found'
s=s.replace(line,'signingConfig = signingConfigs.findByName("owner") ?: signingConfigs.getByName("debug")')
open(p,'w').write(s)
PY
# Adhan recordings are downloaded at build time, not stored in git.
./tool/fetch_adhan.sh android/app/src/main/res/raw
ls -l android/app/src/main/res/raw
