#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build
swiftc -target arm64-apple-macosx26.0 -O Sources/{App,Shared}/*.swift -o .build/listen
swiftc -target arm64-apple-macosx26.0 -O Sources/{Lookup,Translation,Shared}/*.swift -o .build/worker
