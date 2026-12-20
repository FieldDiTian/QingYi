#!/bin/bash
set -eu
tmp=$(mktemp -d)
trap 'rm -f "$tmp/s.png"; rmdir "$tmp"' EXIT
open -a "$1" "$2"
sleep 3
screencapture -x -D 1 "$tmp/s.png"
xy=$(../../.build/target2 "$tmp/s.png")
echo "$1 $2 $xy"
if [[ -n "$xy" ]]; then time ../../.build/worker $xy; fi
