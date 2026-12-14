#!/bin/sh
# Builds a universal (Apple Silicon + Intel) Pickmic.app. Makes a zip and a disk image (dmg) for download.
# Usage: scripts/make-release.sh [--out DIR]
# The app has an ad-hoc signature only. It is not notarized (that needs an Apple Developer ID).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT=".build/release"

while [ $# -gt 0 ]; do
    case "$1" in
        --out) OUT="$2"; shift 2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done

# Relative output paths are relative to the repo root.
case "$OUT" in
    /*) ;;
    *) OUT="$ROOT/$OUT" ;;
esac

(cd "$ROOT" && swift build -c release --product Pickmic --arch arm64 --arch x86_64)
BIN_DIR="$(cd "$ROOT" && swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"

"$ROOT/scripts/make-app.sh" --out "$OUT" --binary "$BIN_DIR/Pickmic" >/dev/null

APP="$OUT/Pickmic.app"
VERSION="$(plutil -extract CFBundleShortVersionString raw -o - "$APP/Contents/Info.plist")"
ARCHS="$(lipo -archs "$APP/Contents/MacOS/Pickmic")"
case "$ARCHS" in
    *arm64*x86_64*|*x86_64*arm64*) ;;
    *) echo "binary is not universal: $ARCHS" >&2; exit 1 ;;
esac

ZIP="$OUT/Pickmic-$VERSION.zip"
rm -f "$ZIP"
# ditto keeps the code signature and the bundle structure intact. A plain zip can break them.
ditto -c -k --keepParent "$APP" "$ZIP"

# The disk image shows the app next to a shortcut to /Applications, so the user drags one onto the other.
DMG="$OUT/Pickmic-$VERSION.dmg"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
ditto "$APP" "$STAGING/Pickmic.app"
ln -s /Applications "$STAGING/Applications"
rm -f "$DMG"
hdiutil create -quiet -volname "Pickmic" -srcfolder "$STAGING" -format UDZO -ov "$DMG"

echo "$ZIP"
echo "$DMG"
shasum -a 256 "$ZIP" "$DMG"
