#!/bin/sh
# Runs `swift test` with the Swift Testing macro plugin path. Needed because only the
# Command Line Tools are installed (no Xcode). Pass any `swift test` flags, for example:
#   scripts/test.sh --filter PickmicCoreTests
set -eu
PLUGINS="/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing"
exec swift test -Xswiftc -plugin-path -Xswiftc "$PLUGINS" "$@"
