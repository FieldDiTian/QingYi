#!/bin/bash
set -eu
cd "$(dirname "$0")"
swiftc -target arm64-apple-macosx26.0 -O main.swift -o listen
cat Panel.swift worker.swift > .combined.swift
trap "rm -f .combined.swift" EXIT
swiftc -target arm64-apple-macosx26.0 -O .combined.swift -o worker
swiftc -target arm64-apple-macosx26.0 -O target.swift -o target2
