#!/bin/bash
# WP-113: from another module no call is made per element (checked in the benchmark's disassembly).
#
#   Scripts/check-disassembly.sh                  build the package in Release, then check
#   Scripts/check-disassembly.sh --no-build       check the last Release build as it is
#   Scripts/check-disassembly.sh --binary FILE    check FILE in place of the Core test bundle
#   Scripts/check-disassembly.sh --listing DIR    check the listings DIR/*.s against the count in
#                                                 DIR/expected-callers; builds and follows nothing
#                                                 (the self-test, Scripts/tests/test-check-disassembly.sh)
#
# The per-element callers are the out-of-line functions of
# Tests/ZTronDSPCoreTests/ToolkitBenchmarkTests.swift whose names begin with perElementCaller, one
# call of a toolkit primitive each. They are read in the Release build of the Core test bundle,
# ${ZTD_DERIVED:-.build/xcode}/Build/Products/Release-iphonesimulator/ZTronDSPCoreTests.xctest/
# ZTronDSPCoreTests, which links the Core module statically, so the toolkit's own functions are
# in it too. No caller, and no toolkit function it reaches, may make a call inside a loop;
# Scripts/lib/disassembly.py says what a loop and a call are, and which calls it follows.
#
# It reads machine code of a Release build, so it is an item of the release checklist
# (Scripts/release-check.sh), not a CI gate.
#
# Exit status: 0 every check passed; 1 a call inside a loop, a branch that cannot be read, or fewer
# callers than the test file declares; 2 a usage error, a missing binary, a failed build or a
# missing tool.

set -u -o pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CALLERS="$ROOT/Tests/ZTronDSPCoreTests/ToolkitBenchmarkTests.swift"
build=1; binary=""; listing=""
while [ $# -gt 0 ]; do
    case "$1" in
        --no-build) build=0 ;;
        --binary) [ $# -ge 2 ] || { echo "check-disassembly: --binary needs a file" >&2; exit 2; }; binary="$2"; shift ;;
        --listing) [ $# -ge 2 ] || { echo "check-disassembly: --listing needs a folder" >&2; exit 2; }; listing="$2"; shift ;;
        -h|--help) awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "${BASH_SOURCE[0]}"; exit 0 ;;
        *) echo "check-disassembly: unknown argument $1 (see --help)" >&2; exit 2 ;;
    esac
    shift
done
command -v python3 >/dev/null 2>&1 || { echo "check-disassembly: python3 is not installed" >&2; exit 2; }

if [ -n "$listing" ]; then
    [ -d "$listing" ] || { echo "check-disassembly: there is no folder $listing" >&2; exit 2; }
    exec python3 -I "$ROOT/Scripts/lib/disassembly.py" --listing "$listing"
fi

command -v xcrun >/dev/null 2>&1 || { echo "check-disassembly: xcrun is not installed (Xcode's command-line tools)" >&2; exit 2; }
[ -f "$CALLERS" ] || { echo "check-disassembly: $CALLERS is missing" >&2; exit 2; }
expected="$(grep -c '^@inline(never) func perElementCaller' "$CALLERS")"
binary="${binary:-${ZTD_DERIVED:-$ROOT/.build/xcode}/Build/Products/Release-iphonesimulator/ZTronDSPCoreTests.xctest/ZTronDSPCoreTests}"

if [ "$build" -eq 1 ]; then
    echo "check-disassembly: building the package in Release…"
    log="$(mktemp "${TMPDIR:-/tmp}/check-disassembly.XXXXXX")"
    if ! ZTD_CONFIG=Release "$ROOT/Scripts/xc.sh" build >"$log" 2>&1; then
        echo "check-disassembly: the Release build failed:" >&2
        grep -E "error" "$log" | head -20 | sed 's/^/        /' >&2
        rm -f "$log"
        exit 2
    fi
    rm -f "$log"
fi
[ -f "$binary" ] || { echo "check-disassembly: there is no binary at $binary (build the package in Release first)" >&2; exit 2; }
exec python3 -I "$ROOT/Scripts/lib/disassembly.py" --binary "$binary" --expected "$expected"
