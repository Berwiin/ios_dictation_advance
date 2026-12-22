#!/bin/bash
# Sestaví Diktuj.ipa pro SideStore. Potřebuje macOS, Xcode a Homebrew.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodegen >/dev/null || brew install xcodegen
mkdir -p Generated
xcodegen generate
xcodebuild -project Diktuj.xcodeproj -scheme Diktuj -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
APP=build/Build/Products/Release-iphoneos/Diktuj.app
# SideStore čte App Group z podpisu, proto dočasný podpis ad hoc. SideStore ho nahradí tvým.
codesign --force --sign - --entitlements Diktuj.entitlements "$APP/PlugIns/DiktujKeyboard.appex"
codesign --force --sign - --entitlements Diktuj.entitlements "$APP"
rm -rf build/ipa Diktuj.ipa
mkdir -p build/ipa/Payload
cp -R "$APP" build/ipa/Payload/
(cd build/ipa && zip -qry ../../Diktuj.ipa Payload)
echo "Hotovo: Diktuj.ipa"
