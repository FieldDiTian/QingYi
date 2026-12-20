#!/bin/bash
set -eu
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cat ../Sources/Shared/Shared.swift ../Sources/Translation/{Phrase,Provider}.swift feature-test.txt > "$d/main.swift"
swiftc "$d/main.swift" -o "$d/test"
"$d/test"
