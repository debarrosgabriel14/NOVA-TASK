#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
flutter build ios --release --no-codesign
app="$PWD/build/ios/iphoneos/Runner.app"
test -x "$app/Runner"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/Payload"
ditto "$app" "$stage/Payload/Runner.app"
out="$PWD/build/ios/NOVA-Task-sem-assinatura.ipa"
(cd "$stage" && /usr/bin/zip -qry pacote.ipa Payload)
unzip -tq "$stage/pacote.ipa"
mv "$stage/pacote.ipa" "$out"
echo "$out"
