#!/bin/bash
set -eu
cd "$(dirname "$0")"
swiftc -target arm64-apple-macosx26.0 -O main.swift Settings.swift Shared.swift Keys.swift History.swift -o listen
cat Shared.swift Provider.swift Phrase.swift Context.swift NativeLookup.swift Layout.swift Panel.swift worker.swift > .combined.swift
trap "rm -f .combined.swift" EXIT
swiftc -target arm64-apple-macosx26.0 -O .combined.swift -o worker
swiftc -target arm64-apple-macosx26.0 -O target.swift -o target2
