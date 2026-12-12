#!/usr/bin/env bash
#
# Release build with Dart symbol obfuscation.
#
# Obfuscation strips class/function names from libapp.so, which makes the AOT
# snapshot much harder to read with tools such as reflutter/IDA. Enum names are
# left intact by the Dart obfuscator, so persisted settings keep working.
#
# `--split-debug-info` writes the symbol table used to de-obfuscate crash
# reports; keep the `build/symbols` directory safe and out of version control.
set -euo pipefail

export PATH=/opt/flutter/bin:$PATH
export ANDROID_HOME=/opt/android-sdk
export ANDROID_SDK_ROOT=/opt/android-sdk

cd "$(dirname "$0")/.."

flutter build apk --release --no-pub \
  --obfuscate \
  --split-debug-info=build/symbols \
  --extra-gen-snapshot-options=--strip

echo
echo "APK:      build/app/outputs/flutter-apk/app-release.apk"
echo "Symbols:  build/symbols"
