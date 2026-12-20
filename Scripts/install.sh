#!/bin/bash
set -eu
cd "$(dirname "$0")"
source ./Version.env
./build.sh
target="${DEST_DIR:-$HOME/Applications}/叩文.app"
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
dest="$stage/叩文.app"
mkdir -p "$dest/Contents/MacOS"
cp ../.build/listen ../.build/worker "$dest/Contents/MacOS/"
mkdir -p "$dest/Contents/Resources"
xcrun actool --compile "$dest/Contents/Resources" --platform macosx \
  --minimum-deployment-target 26.0 --target-device mac --app-icon Kouwen \
  --output-partial-info-plist "$stage/icon.plist" "$(cd .. && pwd)/Sources/Resources/Kouwen.icon"
cat > "$dest/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.ditian.QingYi</string>
<key>CFBundleDisplayName</key><string>叩文</string>
<key>CFBundleName</key><string>叩文</string>
<key>CFBundleExecutable</key><string>listen</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>$BUILD</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string><key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
/usr/libexec/PlistBuddy -c "Merge '$stage/icon.plist'" "$dest/Contents/Info.plist"
codesign --force --sign "$identity" --identifier worker "$dest/Contents/MacOS/worker"
codesign --force --sign "$identity" "$dest"
codesign --verify --deep --strict "$dest"

# Check the new app and helper against the installed version's identity before replacement.
legacy="$HOME/Applications/轻译.app"
reference="${QY_REFERENCE:-$HOME/Applications/叩文.app}"
if [[ ! -d "$reference" && -d "$legacy" ]]; then reference="$legacy"; fi
for previous in "$target" "$reference"; do
  [[ -d "$previous" ]] || continue
  for suffix in "" "/Contents/MacOS/worker"; do
    requirement=$(codesign -dr - "$previous$suffix" 2>&1 | sed -n 's/^designated => //p')
    if [[ -z "$requirement" ]] || ! codesign --verify --strict -R="$requirement" "$dest$suffix"; then
      echo "Signing identity changed. Existing installation left untouched." >&2
      exit 1
    fi
  done
  [[ "$previous" != "$reference" ]] || break
done
mkdir -p "$(dirname "$target")"
# Replace the complete signed bundle so older, unsealed icon resources cannot survive.
if [[ -e "$target" ]]; then
  mv "$target" "$stage/previous.bundle"
fi
if ! ditto "$dest" "$target" || ! codesign --verify --deep --strict "$target"; then
  [[ ! -e "$target" ]] || mv "$target" "$stage/incomplete.bundle"
  [[ ! -e "$stage/previous.bundle" ]] || mv "$stage/previous.bundle" "$target"
  exit 1
fi
