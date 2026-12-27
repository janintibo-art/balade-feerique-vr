#!/usr/bin/env bash
# Met en place le gabarit Gradle et le plugin OpenXR de Meta.
set -euo pipefail
rm -rf /tmp/vendors addons/godotopenxrvendors android
mkdir -p addons /tmp/vendors
unzip -q -o ~/godot_dl/vendors.zip -d /tmp/vendors
cp -r /tmp/vendors/asset/addons/godotopenxrvendors addons/
mkdir -p android/build
echo "${GODOT_VERSION}.stable" > android/.build_version
touch android/build/.gdignore
unzip -q -o ~/godot_dl/templates/android_source.zip -d android/build
chmod +x android/build/gradlew
