#!/usr/bin/env bash
set -euo pipefail
command -v flutter >/dev/null 2>&1 || { echo 'Flutter is not installed or not on PATH.' >&2; exit 1; }
if [ ! -d android ]; then
  tmp="$(mktemp -d)"
  flutter create --platforms=android --project-name ai_clothing_sales_forecast "$tmp/project"
  cp -R "$tmp/project/android" ./android
  rm -rf "$tmp"
fi
flutter pub get
flutter build apk --release
echo 'APK created at: build/app/outputs/flutter-apk/app-release.apk'
