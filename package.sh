#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p dist
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
DEST_DIR="$stage" ./install.sh
"$stage/轻译.app/Contents/MacOS/listen" --test
ditto -c -k --keepParent --norsrc "$stage/轻译.app" dist/QingYi-1.0.1-arm64.zip
cd dist
shasum -a 256 QingYi-1.0.1-arm64.zip > SHA256SUMS
