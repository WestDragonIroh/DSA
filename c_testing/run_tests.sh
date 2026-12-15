#!/usr/bin/env sh
set -eu

ZIG=${ZIG:-zig}
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TESTDIR="$ROOT/c_testing"
BUILD_DIR=$(mktemp -d /tmp/c-generic-tests.XXXXXX)
trap 'rm -rf "$BUILD_DIR"' EXIT INT TERM
CFLAGS="-std=c11 -Wall -Wextra -Wpedantic -Wconversion -Wshadow -Wstrict-prototypes -Werror -Wno-unused-function -fsanitize=address,undefined -g"

if ! command -v "$ZIG" >/dev/null 2>&1; then
    echo "Error: Zig compiler '$ZIG' was not found. Install Zig or set ZIG=/path/to/zig." >&2
    exit 127
fi

for test_name in runtime graph_fuzz lists doubly containers failures; do
    echo "[build] $test_name (zig cc)"
    # Intentional word splitting for CFLAGS.
    # shellcheck disable=SC2086
    "$ZIG" cc $CFLAGS "$TESTDIR/test_${test_name}.c" -o "$BUILD_DIR/test_${test_name}"
    echo "[run]   $test_name"
    ASAN_OPTIONS=detect_leaks=1 "$BUILD_DIR/test_${test_name}"
done

echo "All regression tests passed."
