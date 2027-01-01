#!/bin/bash
set -eu
cd "$(dirname "$0")"
swift build -c release
app=.build/Terrarium.app
mkdir -p "$app/Contents/MacOS"
cp .build/release/Terrarium "$app/Contents/MacOS/"
mkdir -p "$app/Contents/Resources"
ditto Sources/Terrarium/Sounds "$app/Contents/Resources/Sounds"
cat > "$app/Contents/Info.plist" <<PLIST
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Terrarium</string>
<key>CFBundleIdentifier</key><string>com.nickgrout.Terrarium</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleName</key><string>Terrarium</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
