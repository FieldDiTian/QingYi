#!/bin/bash
set -eu
cd "$(dirname "$0")"
./build.sh
dest="${DEST_DIR:-$HOME/Applications}/轻译.app"
mkdir -p "$dest/Contents/MacOS"
cp listen worker "$dest/Contents/MacOS/"
cat > "$dest/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.ditian.QingYi</string>
<key>CFBundleName</key><string>轻译</string>
<key>CFBundleExecutable</key><string>listen</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string><key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --deep --sign - "$dest"
codesign --verify --deep --strict "$dest"
