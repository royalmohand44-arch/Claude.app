#!/usr/bin/env bash
# Generates the Android platform folder and prepares the project for `flutter build apk`.
set -e
cd "$(dirname "$0")/.."
if [ ! -d android ]; then
  flutter create --platforms=android --org com.mr1 --project-name mr1_native _scaffold
  cp -r _scaffold/android ./android
  rm -rf _scaffold
fi
M=android/app/src/main/AndroidManifest.xml
grep -q 'android.permission.INTERNET' "$M" || sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$M"
sed -i 's#android:label="[^"]*"#android:label="MR1"#' "$M"
flutter pub get
echo "Ready. Now run: flutter build apk --release"
