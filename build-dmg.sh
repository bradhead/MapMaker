#!/bin/bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
mkdir -p dist
work=$(mktemp -d "$PWD/dist/.mapmaker.XXXXXX")
trap 'rm -rf "$work"' EXIT

echo "Building MapMaker for Intel and Apple silicon..."
xcodebuild -quiet -project MapMaker.xcodeproj -scheme MapMaker \
    -configuration Release -destination 'generic/platform=macOS' \
    -derivedDataPath "$work/DerivedData" build

stage="$work/staging"
app="$stage/MapMaker.app"
mkdir "$stage"
ditto "$work/DerivedData/Build/Products/Release/MapMaker.app" "$app"
codesign --verify --deep --strict "$app"
for arch in arm64 x86_64; do
    lipo "$app/Contents/MacOS/MapMaker" -verify_arch "$arch"
done
ln -s /Applications "$stage/Applications"
cp LICENSE "$stage/License.txt"

version=$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist")
output="$PWD/dist/MapMaker-$version.dmg"
echo "Packaging MapMaker $version..."
hdiutil create -quiet -volname MapMaker -srcfolder "$stage" \
    -format UDZO -fs HFS+ "$work/MapMaker.dmg"
hdiutil verify -quiet "$work/MapMaker.dmg"

# Keep any previous release intact until the replacement passes verification.
mv -f "$work/MapMaker.dmg" "$output"
printf 'Created %s\n' "$output"
