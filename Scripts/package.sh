#!/bin/bash
set -eu
cd "$(dirname "$0")"
source ./Version.env
mkdir -p ../dist
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
DEST_DIR="$stage" ./install.sh
"$stage/叩文.app/Contents/MacOS/listen" --test
ditto -c -k --keepParent --norsrc "$stage/叩文.app" ../dist/Kouwen-${VERSION}-arm64.zip
cd ../dist
shasum -a 256 Kouwen-${VERSION}-arm64.zip > SHA256SUMS
