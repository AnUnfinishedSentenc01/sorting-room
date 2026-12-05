#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:-0.1.0}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Use a numeric version such as 0.1.0"; exit 1; }
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
app="$scratch/The Sorting Room.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" dist
cp game/index.html game/archive.html "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleDisplayName</key><string>The Sorting Room</string>
<key>CFBundleName</key><string>The Sorting Room</string>
<key>CFBundleExecutable</key><string>SortingRoom</string>
<key>CFBundleIdentifier</key><string>com.anunfinishedsentenc01.sortingroom</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>11.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
sdk="$(xcrun --sdk macosx --show-sdk-path)"
for arch in arm64 x86_64; do
  xcrun swiftc -O -sdk "$sdk" -target "$arch-apple-macos11.0" mac/main.swift -o "$scratch/$arch"
done
xcrun lipo -create "$scratch/arm64" "$scratch/x86_64" -output "$app/Contents/MacOS/SortingRoom"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
xcrun lipo "$app/Contents/MacOS/SortingRoom" -verify_arch arm64 x86_64
archive="dist/The-Sorting-Room-$version-mac.zip"
rm -f "$archive"
ditto -c -k --keepParent "$app" "$archive"
