#!/bin/bash
set -eu
cd "$(dirname "$0")"
../../Scripts/build.sh
swiftc target.swift -o ../../.build/target2
cd ../Fixtures
textutil -convert docx fixture.txt
textutil -convert rtf fixture.txt
cupsfilter fixture.txt > fixture.pdf
for a in Safari 'Google Chrome'; do
 for f in html pdf txt; do bash ../Tools/check.sh "$a" fixture.$f; done
done
for f in txt docx rtf; do bash ../Tools/check.sh TextEdit fixture.$f; done
bash ../Tools/check.sh Preview fixture.pdf
bash ../Tools/check.sh 'Visual Studio Code' fixture.txt
bash ../Tools/check.sh 'Pages Creator Studio' fixture.docx
