#!/bin/sh
# Builds Resources/AppIcon.icns from Resources/AppIcon-1024.png.
# The PNG is 1024 x 1024 with a transparent border (the macOS icon grid). It comes from the Figma "Logo" node.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/Resources/AppIcon-1024.png"
[ -f "$SOURCE" ] || { echo "missing $SOURCE" >&2; exit 1; }

SET="$(mktemp -d)/AppIcon.iconset"
trap 'rm -rf "$(dirname "$SET")"' EXIT
mkdir "$SET"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$SOURCE" --out "$SET/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z "$double" "$double" "$SOURCE" --out "$SET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o "$ROOT/Resources/AppIcon.icns"
echo "$ROOT/Resources/AppIcon.icns"
