#!/bin/bash
# Self-test of Scripts/check-disassembly.sh and Scripts/lib/disassembly.py (WP-113: from another
# module no call is made per element, checked in the benchmark's disassembly).
#
# The listings under Tests/Fixtures/Disassembly are read with --listing, which builds and follows
# nothing: clean/ holds a loop with no call in it, dirty/ the same loop with a call to a stub inside
# it, epilogue/ backward jumps to an epilogue shared with an earlier path, a tail call between the
# two, beside a loop with no call in it (the shape the Release build gives
# perElementCallerAutomaticMaximum), and missing/ one caller where expected-callers declares two.
# The check of the real Release build is Scripts/check-disassembly.sh itself, an item of
# Scripts/release-check.sh.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$ROOT/Scripts/tests/lib.sh"
CHECK="$ROOT/Scripts/check-disassembly.sh"
FIXTURES="$ROOT/Tests/Fixtures/Disassembly"

echo "check-disassembly"
expect_status 0 "a caller whose loop makes no call passes" "$CHECK" --listing "$FIXTURES/clean"
expect_contains "… and the count of callers is said" "check-disassembly: all checks passed (1 callers, no call inside a loop)"
expect_contains "… with a line for the caller" "perElementCallerFixture: 10 instructions, 1 loop(s), 0 call(s), none inside a loop"
expect_status 1 "a call inside a loop fails" "$CHECK" --listing "$FIXTURES/dirty"
expect_contains "… naming the call and the loop" "the call at 0x1010 (bl 0x2000 ; symbol stub for: _swift_retain) lies inside the loop 0x100c…0x1024"
expect_contains "… and the tally" "check-disassembly: FAILED (1 problem(s))"
expect_status 0 "a jump back to a shared epilogue is no loop, though a tail call lies between the two" "$CHECK" --listing "$FIXTURES/epilogue"
expect_contains "… only the loop that comes back counts" "perElementCallerFixture: 23 instructions, 1 loop(s), 2 call(s), none inside a loop"
expect_status 1 "fewer callers than declared fail" "$CHECK" --listing "$FIXTURES/missing"
expect_contains "… and say how many" "found 1 of 2 callers"
expect_status 2 "a binary that does not exist is an error of use, not a pass" "$CHECK" --no-build --binary /nonexistent
expect_contains "… and says where it looked" "there is no binary at /nonexistent"
expect_status 2 "an unknown option is an error of use" "$CHECK" --frobnicate
expect_contains "… and says so" "unknown argument --frobnicate"
finish
