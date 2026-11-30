#!/bin/bash
# Self-test of Scripts/lib/perf_annotations.py, the list check that Scripts/check-perf-annotations.sh
# runs first (RT-7, layer 2; B-14): the pure-Swift leaf loops that carry `@_noAllocation @_noLocks`
# behind ZTRONDSP_PERF_ANNOTATIONS are exactly those Scripts/ci/perf-annotated.txt lists.
#
# Each fixture under Tests/Fixtures/PerfAnnotations/static holds Sources/Leaf.swift and its
# perf-annotated.txt: good/ agrees, missing/ lists a function that lost its block, unlisted/ has
# an annotated function its list leaves out. The last check holds the package's own tree.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$ROOT/Scripts/tests/lib.sh"
CHECK="$ROOT/Scripts/lib/perf_annotations.py"
FIXTURES="$ROOT/Tests/Fixtures/PerfAnnotations/static"
make_scratch perf-annotations-test

check_fixture() { # fixture folder → the check of its sources against its list
    python3 -I "$CHECK" --root "$1" --list "$1/perf-annotated.txt"
}

echo "check-perf-annotations"
expect_status 0 "sources and a list that agree pass" check_fixture "$FIXTURES/good"
expect_contains "… and the annotated declarations are counted" "perf annotations list: 2 functions annotated as listed"
expect_status 1 "a listed function without its block fails" check_fixture "$FIXTURES/missing"
expect_contains "… and is named" "listed, not annotated: Sources/Leaf.swift halved"
expect_status 1 "an annotated function the list leaves out fails" check_fixture "$FIXTURES/unlisted"
expect_contains "… and is named" "annotated, not listed: Sources/Leaf.swift halved"

expect_status 2 "a list that cannot be read is an error of use" python3 -I "$CHECK" --root "$FIXTURES/good" --list /nonexistent
expect_contains "… and says so" "/nonexistent cannot be read"
printf 'Sources/Leaf.swift halved\n' > "$SCRATCH/malformed.txt"
expect_status 2 "a line without its | is an error of use" python3 -I "$CHECK" --root "$FIXTURES/good" --list "$SCRATCH/malformed.txt"
expect_contains "… that names the line" "line 1 is not"

mkdir -p "$SCRATCH/half/Sources"
cp "$FIXTURES/good/perf-annotated.txt" "$SCRATCH/half/perf-annotated.txt"
block="$(grep -n '^#if ZTRONDSP_PERF_ANNOTATIONS' "$FIXTURES/good/Sources/Leaf.swift" | head -1 | cut -d: -f1)"
awk -v line="$((block + 1))" 'NR == line { print "@_noAllocation"; next } { print }' "$FIXTURES/good/Sources/Leaf.swift" > "$SCRATCH/half/Sources/Leaf.swift"
expect_status 1 "a block that holds one attribute of the two fails" check_fixture "$SCRATCH/half"
expect_contains "… at the line of its #if" "block without both attributes: Sources/Leaf.swift:$block"

expect_status 0 "the package's annotated leaf loops are those of Scripts/ci/perf-annotated.txt" python3 -I "$CHECK"
expect_contains "… all of them" "perf annotations list: 25 functions annotated as listed"
finish
