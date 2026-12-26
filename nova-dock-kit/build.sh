#!/bin/sh
# Builds padkeys for ARM64 Android and packages the Magisk module zip.
set -e
cd "$(dirname "$0")"

aarch64-linux-gnu-gcc -O2 -static -s -Wall -Wno-format-truncation \
  -o module/padkeys src/padkeys.c

VERSION=$(grep '^version=' module/module.prop | cut -d= -f2)
OUT="Nova-Dock-Kit-$VERSION.zip"

cp GUIDE.md module/GUIDE.md
rm -f "$OUT"
(cd module && zip -r -X "../$OUT" . -x '.*')
rm -f module/GUIDE.md

echo "Built $OUT"
