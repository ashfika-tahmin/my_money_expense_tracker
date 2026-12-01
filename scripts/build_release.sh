#!/usr/bin/env bash
# Release build for My Money (expense_tracker).
#
# Produces:
#   build/app/outputs/bundle/release/app-release.aab   (Play Store upload)
#   build/symbols/<version>/                           (Dart symbols for Crashlytics)
#   build/app/outputs/flutter-apk/app-release.apk      (optional, --apk)
#
# Usage:
#   scripts/build_release.sh            # AAB + symbols
#   scripts/build_release.sh --apk      # also build a release APK
#
# Requires android/key.properties + android/app/upload-keystore.jks
# (see docs/RELEASE.md). Without them the build fails by design.
set -euo pipefail

cd "$(dirname "$0")/.."

APK=false
for arg in "$@"; do
  case "$arg" in
    --apk) APK=true ;;
    -h|--help) grep '^#' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown argument: $arg" >&2; exit 2 ;;
  esac
done

command -v flutter >/dev/null || { echo "flutter not found on PATH" >&2; exit 1; }

VERSION="$(awk '/^version:/ {print $2; exit}' pubspec.yaml)"
SYMBOLS_DIR="build/symbols/${VERSION}"

echo "==> flutter pub get"
flutter pub get

echo "==> static analysis"
# Info-level lints are reported but don't block the release; warnings/errors do.
flutter analyze --no-fatal-infos

echo "==> tests"
flutter test

echo "==> release AAB (minified by R8, Dart code obfuscated)"
# --obfuscate + --split-debug-info strip Dart symbols from the artifact and
# write them to SYMBOLS_DIR; keep that directory with the build records so
# Crashlytics stack traces can be symbolicated later.
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info="$SYMBOLS_DIR"

if [ "$APK" = true ]; then
  echo "==> release APK"
  flutter build apk --release --obfuscate --split-debug-info="$SYMBOLS_DIR"
fi

echo
echo "Build complete."
echo "  AAB:     build/app/outputs/bundle/release/app-release.aab"
echo "  Version: ${VERSION}"
echo "  Symbols: ${SYMBOLS_DIR}  (archive these; needed to decode Crashlytics traces)"
echo
echo "Upload symbols to Crashlytics (optional but recommended):"
echo "  flutter pub global activate firebase_crashlytics"
echo "  firebase crashlytics:symbols:upload --app=<Firebase app id> ${SYMBOLS_DIR}"
echo
echo "Keystore sanity check (must match the fingerprint registered in Play):"
echo "  keytool -list -v -keystore android/app/upload-keystore.jks -alias upload"
