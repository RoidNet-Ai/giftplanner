#!/usr/bin/env bash
# Build the signed release APK for giftplanner, fail-closed.
#
# Usage: tools/qa/build_release_apk.sh <target-platforms> <output-apk-path>
#   e.g. tools/qa/build_release_apk.sh android-arm64 dist/giftplanner-1.0.0+5-arm64-release.apk
#        tools/qa/build_release_apk.sh android-arm64,android-x64 dist/...-proof.apk
#
# Signing comes only from the same org secrets android_release.yml uses:
#   KEYSTORE_BASE64, KEYSTORE_STORE_PASSWORD, KEYSTORE_KEY_ALIAS
#   KEYSTORE_KEY_PASSWORD (optional: PKCS12 keystores use the store password)
# Optional, same names as android_release.yml:
#   RC_ANDROID_KEY, ADMOB_APP_ID_ANDROID
#
# android/app/build.gradle.kts falls back to DEBUG signing when
# android/key.properties is absent. That fallback must never ship, so this
# script refuses to build without the secrets, and afterwards verifies the
# APK signer is not the Android Debug certificate. Secret values are never
# printed; only missing secret NAMES are reported.
set -euo pipefail

TARGET_PLATFORMS="${1:?usage: build_release_apk.sh <target-platforms> <output-apk-path>}"
OUTPUT_APK="${2:?usage: build_release_apk.sh <target-platforms> <output-apk-path>}"
PACKAGE="com.roidnet.giftplanner"

cd "$(dirname "$0")/../.."

VERSION="$(grep -E '^version:' pubspec.yaml | head -1 | awk '{print $2}')"
VERSION_NAME="${VERSION%%+*}"
VERSION_CODE="${VERSION##*+}"
echo "Building $PACKAGE $VERSION for $TARGET_PLATFORMS"

# --- Fail closed on signing secrets (names only, never values) -------------
missing=()
for name in KEYSTORE_BASE64 KEYSTORE_STORE_PASSWORD KEYSTORE_KEY_ALIAS; do
  if [ -z "${!name:-}" ]; then missing+=("$name"); fi
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "::error::Missing required signing secret(s): ${missing[*]}"
  echo "Refusing to build: without them Gradle would silently fall back to debug signing."
  exit 1
fi
KEY_PASSWORD="${KEYSTORE_KEY_PASSWORD:-$KEYSTORE_STORE_PASSWORD}"

if [ -e android/key.properties ] || [ -e android/app/upload-key.jks ]; then
  echo "::error::android/key.properties or android/app/upload-key.jks already exists; refusing to overwrite signing material."
  exit 1
fi

cleanup_signing() {
  rm -f android/key.properties android/app/upload-key.jks
}
trap cleanup_signing EXIT

umask 077
{
  printf 'storePassword=%s\n' "$KEYSTORE_STORE_PASSWORD"
  printf 'keyPassword=%s\n' "$KEY_PASSWORD"
  printf 'keyAlias=%s\n' "$KEYSTORE_KEY_ALIAS"
  printf 'storeFile=upload-key.jks\n'
} > android/key.properties
printf '%s' "$KEYSTORE_BASE64" | base64 --decode > android/app/upload-key.jks
if [ ! -s android/app/upload-key.jks ]; then
  echo "::error::KEYSTORE_BASE64 decoded to an empty keystore."
  exit 1
fi
# Same environment fix android_release.yml applies.
sed -i '/org.gradle.java.home/d' android/gradle.properties || true

# AdMob app/unit ids are pinned in code by the admob_pin workflow (exact
# name giftplanner). A dart-define/secret may override, never blank.
if ! grep -qE 'pinnedAdmobAppId = "ca-app-pub-[0-9]+' android/app/build.gradle.kts && [ -z "${ADMOB_APP_ID_ANDROID:-}" ]; then
  echo "::error::AdMob ids not pinned yet. Run the AdMob pin workflow first."
  exit 1
fi
echo "AdMob ids: pinned in code (masked)"
flutter pub get
# Same dart-defines the shared release workflow injects. PROOF_TEST_ADS=1
# builds a clearly separate proof APK on Google test units; the shipped
# build never sets it and refuses the test publisher.
DEFINES=(
  --dart-define=RC_ANDROID_KEY="${RC_ANDROID_KEY:-}"
  --dart-define=ADMOB_BANNER_ANDROID="${ADMOB_BANNER_ANDROID:-}"
  --dart-define=ADMOB_INTERSTITIAL_ANDROID="${ADMOB_INTERSTITIAL_ANDROID:-}"
  --dart-define=ADMOB_REWARDED_ANDROID="${ADMOB_REWARDED_ANDROID:-}"
  --dart-define=ADMOB_NATIVE_ANDROID="${ADMOB_NATIVE_ANDROID:-}"
  --dart-define=ADMOB_APPOPEN_ANDROID="${ADMOB_APPOPEN_ANDROID:-${ADMOB_APP_OPEN_ANDROID:-}}"
)
if [ "${PROOF_UI_RELEASE:-0}" = "1" ]; then
  # Release UI proof: test APPLICATION_ID in manifest only (prevents
  # MobileAdsInitProvider crash), no ad unit defines, ads unconfigured.
  # Clearly not shipped; shipped build requires real AdMob id.
  export ALLOW_TEST_ADMOB=true
  unset ADMOB_APP_ID_ANDROID ORG_GRADLE_PROJECT_ADMOB_APP_ID_ANDROID || true
  DEFINES=(
    --dart-define=RC_ANDROID_KEY="${RC_ANDROID_KEY:-}"
  )
  echo "PROOF UI release build: ads unconfigured, manifest test app id only"
elif [ "${PROOF_TEST_ADS:-0}" = "1" ]; then
  export ALLOW_TEST_ADMOB=true
  unset ADMOB_APP_ID_ANDROID ORG_GRADLE_PROJECT_ADMOB_APP_ID_ANDROID || true
  DEFINES+=(--dart-define=ADMOB_PROOF=true)
  echo "PROOF build: Google test ad units (not the shipped build)"
fi
BUILD_MODE=release
if [ "${PROOF_TEST_ADS:-0}" = "1" ]; then
  # Fleet guard: test units are gated on ADMOB_PROOF and !kReleaseMode,
  # so the proof APK is a profile build, clearly not the shipped build.
  BUILD_MODE=profile
fi
flutter build apk --$BUILD_MODE \
  --target-platform "$TARGET_PLATFORMS" \
  "${DEFINES[@]}"

BUILT_APK="build/app/outputs/flutter-apk/app-$BUILD_MODE.apk"
if [ ! -s "$BUILT_APK" ]; then
  echo "::error::Expected APK not found: $BUILT_APK"
  exit 1
fi
mkdir -p "$(dirname "$OUTPUT_APK")"
cp "$BUILT_APK" "$OUTPUT_APK"

# --- Verify the artifact: identity, version, ABIs, signer, icon ------------
SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
BUILD_TOOLS=""
if [ -n "$SDK_ROOT" ] && [ -d "$SDK_ROOT/build-tools" ]; then
  BUILD_TOOLS="$(ls -d "$SDK_ROOT"/build-tools/*/ | sort -V | tail -1)"
fi
if [ -z "$BUILD_TOOLS" ] || [ ! -x "${BUILD_TOOLS}aapt2" ] || [ ! -x "${BUILD_TOOLS}apksigner" ]; then
  echo "::error::aapt2/apksigner not found under ANDROID_SDK_ROOT/ANDROID_HOME; cannot verify the APK."
  exit 1
fi

BADGING="$("${BUILD_TOOLS}aapt2" dump badging "$OUTPUT_APK")"
echo "$BADGING" | grep -E "^package:|^native-code:|^application-label:" || true
echo "$BADGING" | grep -q "name='$PACKAGE'" \
  || { echo "::error::APK package is not $PACKAGE"; exit 1; }
echo "$BADGING" | grep -q "versionCode='$VERSION_CODE'" \
  || { echo "::error::APK versionCode is not $VERSION_CODE (pubspec $VERSION)"; exit 1; }
echo "$BADGING" | grep -q "versionName='$VERSION_NAME'" \
  || { echo "::error::APK versionName is not $VERSION_NAME (pubspec $VERSION)"; exit 1; }
echo "$BADGING" | grep -E "^native-code:" | grep -q "arm64-v8a" \
  || { echo "::error::APK has no arm64-v8a native code"; exit 1; }
case ",$TARGET_PLATFORMS," in
  *,android-x64,*)
    echo "$BADGING" | grep -E "^native-code:" | grep -q "x86_64" \
      || { echo "::error::APK has no x86_64 native code (emulator cannot install it)"; exit 1; }
    ;;
esac

CERTS="$("${BUILD_TOOLS}apksigner" verify --print-certs "$OUTPUT_APK")"
if echo "$CERTS" | grep -qi "Android Debug"; then
  if [ "${PROOF_TEST_ADS:-0}" = "1" ]; then
    echo "Proof APK is debug-signed (profile build); not the shipped build."
  else
    echo "::error::APK is DEBUG-signed. Refusing to hand it over as a release build."
    exit 1
  fi
fi
echo "Signer verified: release certificate (not Android Debug)."
echo "$CERTS" | grep -E "certificate SHA-256 digest" | head -1 || true

# Launcher icon resource must be inside the APK (the emulator proof shows it
# on the launcher; this only proves the resource shipped).
# Resource names are shrunk/obfuscated in release, so prove the icon via
# aapt badging (application-icon line) instead of the zip listing.
if echo "$BADGING" | grep -q "^application-icon"; then
  echo "Launcher icon present in APK (aapt badging)."
else
  echo "::error::No application icon in APK badging."
  exit 1
fi

sha256sum "$OUTPUT_APK" | tee "$OUTPUT_APK.sha256"
ls -lh "$OUTPUT_APK"
echo "APK_OK $OUTPUT_APK version=$VERSION platforms=$TARGET_PLATFORMS"
