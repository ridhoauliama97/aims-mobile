#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

flutter build apk --release --dart-define-from-file=config/release.json

version=$(grep '^version:' pubspec.yaml | awk '{print $2}')
source_apk=build/app/outputs/flutter-apk/app-release.apk
target=build/app/outputs/flutter-apk/aims-mobile-$version.apk
cp "$source_apk" "$target"
echo "Release APK: $target"
