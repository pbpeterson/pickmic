#!/bin/sh
# Builds Pickmic.app (ad-hoc signed) from the SwiftPM executable.
# Usage: scripts/make-app.sh [--out DIR] [--binary PATH] [--configuration release|debug]
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT=".build/app"
BINARY=""
CONFIGURATION="release"

while [ $# -gt 0 ]; do
    case "$1" in
        --out) OUT="$2"; shift 2 ;;
        --binary) BINARY="$2"; shift 2 ;;
        --configuration) CONFIGURATION="$2"; shift 2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done

case "$CONFIGURATION" in
    release|debug) ;;
    *) echo "invalid configuration: $CONFIGURATION" >&2; exit 2 ;;
esac

# Relative output paths are relative to the repo root.
case "$OUT" in
    /*) ;;
    *) OUT="$ROOT/$OUT" ;;
esac

if [ -z "$BINARY" ]; then
    (cd "$ROOT" && swift build -c "$CONFIGURATION" --product Pickmic)
    BIN_DIR="$(cd "$ROOT" && swift build -c "$CONFIGURATION" --show-bin-path)"
    BINARY="$BIN_DIR/Pickmic"
fi

if [ ! -x "$BINARY" ]; then
    echo "binary not found or not executable: $BINARY" >&2
    exit 1
fi

APP="$OUT/Pickmic.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BINARY" "$APP/Contents/MacOS/Pickmic"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

codesign --force --sign - "$APP"
plutil -lint "$APP/Contents/Info.plist"
codesign --verify --strict "$APP"

echo "$APP"
