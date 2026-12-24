#!/bin/bash
# Builds android/build/TopFuel1000.apk from ../topfuel.nes. No Android Studio needed. On Ubuntu / WSL:
#   sudo apt install default-jdk-headless aapt zipalign apksigner dalvik-exchange libandroid-23-java android-framework-res
# Android only installs an update that is signed with the same key as the installed app, so keep
# android/release.keystore (made on the first build, not in git) somewhere safe.
set -euo pipefail
cd "$(dirname "$0")"
FRAMEWORK=${FRAMEWORK:-/usr/share/android-framework-res/framework-res.apk}
ANDROID_JAR=${ANDROID_JAR:-/usr/lib/android-sdk/platforms/android-23/android.jar}
KEYSTORE=${KEYSTORE:-release.keystore}
export KEYPASS=${KEYPASS:-topfuel1000}
rm -rf build && mkdir -p build/gen build/classes build/assets
cp ../topfuel.nes build/assets/
aapt package -f -m -J build/gen -M AndroidManifest.xml -S res -A build/assets -I "$FRAMEWORK" -F build/base.apk
javac -nowarn -Xlint:-options -source 8 -target 8 -bootclasspath "$ANDROID_JAR" -d build/classes $(find src build/gen -name '*.java')
dalvik-exchange --dex --min-sdk-version=23 --output=build/classes.dex build/classes
(cd build && aapt add base.apk classes.dex > /dev/null)
zipalign -f 4 build/base.apk build/aligned.apk
[ -f "$KEYSTORE" ] || keytool -genkeypair -keystore "$KEYSTORE" -storepass:env KEYPASS -alias topfuel -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Top Fuel 1000"
apksigner sign --ks "$KEYSTORE" --ks-pass env:KEYPASS --out build/TopFuel1000.apk build/aligned.apk
apksigner verify --verbose build/TopFuel1000.apk | head -4
ls -l build/TopFuel1000.apk
