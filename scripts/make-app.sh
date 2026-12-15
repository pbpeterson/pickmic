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
# The app icon. Info.plist names it with CFBundleIconFile. Rebuild it with scripts/make-icns.sh.
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

# The app texts: SwiftPM puts them in a resource bundle next to the executable. The app looks for it
# in Contents/Resources.
BIN_DIR="$(dirname "$BINARY")"
for bundle in "$BIN_DIR"/Pickmic_*.bundle; do
    [ -d "$bundle" ] && cp -R "$bundle" "$APP/Contents/Resources/"
done

# One folder per language in the app itself, so macOS also translates its own words (menus, "Settings").
index=0
while language="$(plutil -extract "CFBundleLocalizations.$index" raw -o - "$APP/Contents/Info.plist" 2>/dev/null)"; do
    mkdir -p "$APP/Contents/Resources/$language.lproj"
    printf 'CFBundleName = "Pickmic";\nCFBundleDisplayName = "Pickmic";\n' \
        > "$APP/Contents/Resources/$language.lproj/InfoPlist.strings"
    index=$((index + 1))
done

# Sparkle (auto-update). SwiftPM puts the framework next to the executable.
SPARKLE="$BIN_DIR/Sparkle.framework"
if [ ! -d "$SPARKLE" ]; then
    SPARKLE="$ROOT/.build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
fi
if [ ! -d "$SPARKLE" ]; then
    echo "Sparkle.framework not found. Run swift build first." >&2
    exit 1
fi
mkdir -p "$APP/Contents/Frameworks"
# ditto keeps the symbolic links of the framework.
ditto "$SPARKLE" "$APP/Contents/Frameworks/Sparkle.framework"
# The linker adds the rpath (see Package.swift). A binary that links Sparkle without it cannot start.
EXEC="$APP/Contents/MacOS/Pickmic"
if otool -L "$EXEC" | grep -q "Sparkle.framework" &&
    ! otool -l "$EXEC" | grep -q "path @executable_path/../Frameworks "; then
    echo "the executable has no rpath to Contents/Frameworks" >&2
    exit 1
fi

# Ad-hoc sign from the inside out. Sparkle ships with its own signature. Replace it with ours, so
# every part of the app has the same (ad-hoc) identity and the library validation accepts it.
FRAMEWORK="$APP/Contents/Frameworks/Sparkle.framework"
B="$FRAMEWORK/Versions/B"
codesign --force --sign - "$B/XPCServices/Installer.xpc"
codesign --force --sign - "$B/XPCServices/Downloader.xpc"
codesign --force --sign - "$B/Autoupdate"
codesign --force --sign - "$B/Updater.app"
codesign --force --sign - "$FRAMEWORK"
codesign --force --sign - "$APP"
plutil -lint "$APP/Contents/Info.plist"
codesign --verify --deep --strict "$APP"

echo "$APP"
