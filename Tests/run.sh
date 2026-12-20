#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
Scripts/build.sh
.build/listen --test
bash Tests/test-features.sh
cat Sources/Lookup/Layout.swift Tests/layout-test.txt | swift -
cat Sources/Translation/Phrase.swift Tests/phrase-test.txt | swift -
