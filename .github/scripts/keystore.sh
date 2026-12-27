#!/usr/bin/env bash
# Clé qui signe l'APK : celle des secrets du dépôt si elle existe, sinon une clé jetable fabriquée ici et oubliée ensuite.
set -euo pipefail
KS="$RUNNER_TEMP/balade.keystore"
PASS="${KEYSTORE_PASS:-}"
if [ -n "${KEYSTORE_B64:-}" ]; then
  echo "$KEYSTORE_B64" | base64 -d > "$KS"
  echo "Clé de signature fournie par le secret BALADE_KEYSTORE_BASE64."
else
  PASS="$(openssl rand -hex 16)"
  echo "::add-mask::$PASS"
  keytool -genkeypair -keystore "$KS" -alias balade -keyalg RSA -keysize 2048 -validity 10000 -storepass "$PASS" -keypass "$PASS" -dname "CN=Balade feerique VR, O=janintibo-art, C=FR"
  echo "::notice::Clé de signature jetable : désinstaller l'ancienne version du casque avant d'installer celle-ci."
fi
{
  echo "GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$KS"
  echo "GODOT_ANDROID_KEYSTORE_RELEASE_USER=balade"
  echo "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$PASS"
} >> "$GITHUB_ENV"
