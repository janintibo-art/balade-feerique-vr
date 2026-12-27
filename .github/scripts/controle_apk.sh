#!/usr/bin/env bash
# Vérifie que l'APK est bien signé et bien fait pour les casques Quest 2 et 3.
set -euo pipefail
APK="$1"; BT="${ANDROID_SDK_ROOT:-$ANDROID_HOME}/build-tools/36.1.0"
"$BT/apksigner" verify --verbose "$APK" | grep -E "Verifies|scheme v[23] " 
"$BT/aapt2" dump badging "$APK" | grep -E "^package|dkVersion|native-code|application-label:"
"$BT/aapt2" dump xmltree --file AndroidManifest.xml "$APK" > /tmp/manifeste.txt
grep -oE "quest[a-z0-9|]*" /tmp/manifeste.txt | sort -u
unzip -l "$APK" > /tmp/contenu.txt
for attendu in "lib/arm64-v8a/libgodot_android.so" "lib/arm64-v8a/libopenxr_loader.so" "mondes/kayak.scn" "mondes/canoe.scn" "mondes/rafting.scn" "mondes/canyoning.scn" "mondes/kayak_x.scn" "mondes/canoe_x.scn" "mondes/rafting_x.scn" "mondes/canyoning_x.scn"; do
  grep -q "$attendu" /tmp/contenu.txt && echo "présent : $attendu" || { echo "::error::absent de l'APK : $attendu"; exit 1; }
done
grep -q "quest2" /tmp/manifeste.txt && grep -q "quest3" /tmp/manifeste.txt || { echo "::error::Quest 2 ou Quest 3 non déclaré"; exit 1; }
grep -q "com.oculus.intent.category.VR\|org.khronos.openxr.intent.category.IMMERSIVE_HMD" /tmp/manifeste.txt || { echo "::error::l'application n'est pas déclarée comme application VR"; exit 1; }
