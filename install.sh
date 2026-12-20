#!/bin/bash
set -eu
cd "$(dirname "$0")"
source ./Version.env
./build.sh
target="${DEST_DIR:-$HOME/Applications}/轻译.app"
identity="${QY_SIGN:-}"
if [[ -z "$identity" ]]; then
  identity=$(security find-identity -p codesigning -v | awk '/Apple Development:/{print $2}')
fi
if [[ -z "$identity" || "$identity" == "-" || "$identity" == *$'\n'* ]]; then
  echo "Set QY_SIGN to one valid signing identity. Refusing an ambiguous or ad hoc build." >&2
  exit 1
fi
stage=$(mktemp -d)
trap 'rm -r "$stage"' EXIT
dest="$stage/轻译.app"
mkdir -p "$dest/Contents/MacOS"
cp listen worker "$dest/Contents/MacOS/"
mkdir -p "$stage/QingYi.iconset" "$dest/Contents/Resources"
swift Icon.swift "$stage/QingYi.iconset"
iconutil -c icns "$stage/QingYi.iconset" -o "$dest/Contents/Resources/QingYi.icns"
cat > "$dest/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.ditian.QingYi</string>
<key>CFBundleName</key><string>轻译</string>
<key>CFBundleExecutable</key><string>listen</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>$BUILD</string>
<key>CFBundleIconFile</key><string>QingYi.icns</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string><key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign "$identity" --identifier worker "$dest/Contents/MacOS/worker"
codesign --force --sign "$identity" "$dest"
codesign --verify --deep --strict "$dest"

# Check the new app and helper against the installed version's identity before replacement.
for previous in "$target" "${QY_REFERENCE:-$HOME/Applications/轻译.app}"; do
  [[ -d "$previous" ]] || continue
  for suffix in "" "/Contents/MacOS/worker"; do
    requirement=$(codesign -dr - "$previous$suffix" 2>&1 | sed -n 's/^designated => //p')
    if [[ -z "$requirement" ]] || ! codesign --verify --strict -R="$requirement" "$dest$suffix"; then
      echo "Signing identity changed. Existing installation left untouched." >&2
      exit 1
    fi
  done
  [[ "$previous" != "$HOME/Applications/轻译.app" ]] || break
done
mkdir -p "$(dirname "$target")"
ditto "$dest" "$target"
codesign --verify --deep --strict "$target"
