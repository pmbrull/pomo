#!/usr/bin/env bash
# Draws Resources/AppIcon.icns from scripts/make-icon.swift.
set -euo pipefail
cd "$(dirname "$0")/.."

iconset=.build/AppIcon.iconset
rm -rf "$iconset"
mkdir -p "$iconset"
swift scripts/make-icon.swift "$iconset"
iconutil -c icns "$iconset" -o Resources/AppIcon.icns
echo "wrote Resources/AppIcon.icns"
