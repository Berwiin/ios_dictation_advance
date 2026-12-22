#!/bin/bash
# Sestaví Diktuj pro Mac s Apple silicon a zabalí ho do DMG.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodegen >/dev/null || brew install xcodegen
mkdir -p Generated
xcodegen generate
xcodebuild -project Diktuj.xcodeproj -scheme DiktujMac -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath build \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
APP=build/Build/Products/Release/Diktuj.app
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
lipo -archs "$APP/Contents/MacOS/Diktuj"
rm -rf build/dmg Diktuj-Mac-AppleSilicon.dmg
mkdir -p build/dmg
cp -R "$APP" build/dmg/
ln -s /Applications build/dmg/Applications
hdiutil create -volname Diktuj -srcfolder build/dmg -ov -format UDZO Diktuj-Mac-AppleSilicon.dmg
