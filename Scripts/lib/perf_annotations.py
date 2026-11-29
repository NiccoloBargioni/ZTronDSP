"""The pure-Swift leaf loops that carry `@_noAllocation @_noLocks` behind the build setting
ZTRONDSP_PERF_ANNOTATIONS (RT-7, layer 2), held against their list (B-14).

    perf_annotations.py [--root DIR] [--list FILE]

  --root DIR    the tree whose Sources/ are read; by default the tree this script belongs to
  --list FILE   the list; by default Scripts/ci/perf-annotated.txt of the tree this script belongs
                to, whatever --root is

The list holds one line per function, `path | function [| count]`: the file, relative to the root,
the name of the function, and how many of its declarations in that file carry the block (1 when
left out). Blank lines and lines that begin with # are skipped.

In every Sources/**/*.swift, a line that reads `#if ZTRONDSP_PERF_ANNOTATIONS` begins a block and
the next line that reads `#endif` ends it; the lines between must hold both attributes. After the
block, lines that begin with `@` and declare no function (`@inlinable`, `@inline(__always)`, …) are
passed over, and the first line that declares a `func` names the function the block annotates.

A listed function with fewer annotated declarations than its count is "listed, not annotated"; an
annotated function that is not listed, or has more annotated declarations than its count, is
"annotated, not listed". Scripts/check-perf-annotations.sh runs this check first.

Exit status: 0 the sources and the list agree; 1 they differ, or a block is malformed; 2 the list
cannot be read or holds a line that is not `path | function [| count]`.
"""
import argparse
import os
import re
import sys

TREE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BLOCK = "#if ZTRONDSP_PERF_ANNOTATIONS"
FUNCTION = re.compile(r"\bfunc\s+(\w+)")
NAME = re.compile(r"\w+")
COUNT = re.compile(r"[1-9][0-9]*")


class Usage(Exception):
    """A list that cannot be read, or a line of it that is malformed: exit status 2."""


def read_list(path):
    """The listed functions, {(path, name): count}, in the order of the list."""
    try:
        with open(path, encoding="utf-8") as handle:
            lines = handle.read().splitlines()
    except (OSError, UnicodeDecodeError):
        raise Usage("perf annotations list: %s cannot be read" % path)
    listed = {}
    for number, line in enumerate(lines, 1):
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        fields = [field.strip() for field in stripped.split("|")]
        if (len(fields) not in (2, 3) or not fields[0] or not NAME.fullmatch(fields[1])
                or (len(fields) == 3 and not COUNT.fullmatch(fields[2]))):
            raise Usage("perf annotations list: line %d is not `path | function [| count]`" % number)
        key = (fields[0], fields[1])
        if key in listed:
            raise Usage("perf annotations list: line %d repeats %s %s" % (number, key[0], key[1]))
        listed[key] = int(fields[2]) if len(fields) == 3 else 1
    return listed


def swift_files(root):
    found = []
    for folder, folders, names in os.walk(os.path.join(root, "Sources")):
        folders.sort()
        found += [os.path.join(folder, name) for name in names if name.endswith(".swift")]
    return sorted(found)


def read_sources(root):
    """The problems of the blocks, and the annotated functions, {(path, name): count}."""
    problems, annotated = [], {}
    for file in swift_files(root):
        relative = os.path.relpath(file, root)
        with open(file, encoding="utf-8") as handle:
            lines = handle.read().splitlines()
        index = 0
        while index < len(lines):
            if lines[index].strip() != BLOCK:
                index += 1
                continue
            start = index
            end = start + 1
            while end < len(lines) and lines[end].strip() != "#endif":
                end += 1
            inside = "\n".join(lines[start + 1:end])
            if "@_noAllocation" not in inside or "@_noLocks" not in inside:
                problems.append("block without both attributes: %s:%d" % (relative, start + 1))
            name, following = None, end + 1
            while following < len(lines):
                text = lines[following].strip()
                match = FUNCTION.search(text)
                if match:
                    name = match.group(1)
                    break
                if not text.startswith("@"):
                    break
                following += 1
            if name is None:
                problems.append("annotation block not followed by a function: %s:%d" % (relative, start + 1))
            else:
                annotated[(relative, name)] = annotated.get((relative, name), 0) + 1
            index = end + 1
    return problems, annotated


def main(arguments):
    parser = argparse.ArgumentParser(prog="perf_annotations.py", description="The annotated leaf loops against their list (RT-7, B-14).")
    parser.add_argument("--root", default=TREE)
    parser.add_argument("--list", default=os.path.join(TREE, "Scripts", "ci", "perf-annotated.txt"))
    options = parser.parse_args(arguments)
    try:
        listed = read_list(options.list)
    except Usage as error:
        print(error)
        return 2
    problems, annotated = read_sources(options.root)
    for (path, name), count in listed.items():
        if annotated.get((path, name), 0) < count:
            problems.append("listed, not annotated: %s %s" % (path, name))
    for path, name in sorted(annotated):
        if annotated[(path, name)] > listed.get((path, name), 0):
            problems.append("annotated, not listed: %s %s" % (path, name))
    for problem in problems:
        print(problem)
    if problems:
        print("perf annotations list: %d problem(s)" % len(problems))
        return 1
    print("perf annotations list: %d functions annotated as listed" % sum(annotated.values()))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
