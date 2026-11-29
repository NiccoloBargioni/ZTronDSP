"""The check behind Scripts/check-disassembly.sh: WP-113's "from another module no call is made per
element (checked in the benchmark's disassembly)".

    disassembly.py --binary FILE --expected N    the per-element callers of the Release build FILE
    disassembly.py --listing DIR                 the listings DIR/*.s, and DIR/expected-callers

The callers are the out-of-line functions of Tests/ZTronDSPCoreTests/ToolkitBenchmarkTests.swift whose
names begin with perElementCaller: each calls one primitive of the toolkit from another module than
the toolkit's. In the Release build of the Core test bundle, which links the Core module
statically, `xcrun nm -U` finds them; a symbol is a caller when `xcrun swift-demangle --simplified`
gives a name that begins with perElementCaller (closures and specialisations are left out). Fewer
callers than N is a problem.

Each caller is read with `xcrun otool -tV -p SYMBOL`, from its label to the next label; a line is
ADDRESS<tab>MNEMONIC<tab>OPERANDS.

  * A call is bl, blr, blraa, blraaz, blrab, blrabz, br, braa, braaz, brab or brabz; and a branch
    whose target lies outside the function, or whose operand is a symbol, is a tail call.
  * Each instruction leads to the next, except a branch (b, b.<cond>, cbz, cbnz, tbz, tbnz) to an
    address inside the function, which leads to its target (a conditional one to both), and ret,
    retaa, retab, brk, udf, hlt, br and its forms and an unconditional tail call, which lead nowhere
    in the function. A bl comes back, so it leads to the next instruction.
  * A loop is a branch to an address inside the function, at or below the branch itself, whose
    target leads back to the branch. The loop holds its target and the instructions the target leads
    to that lead on to the branch without passing the target again; an outer loop holds its inner
    ones. Its range, from the target to the branch, is what is printed. A backward branch whose
    target never comes back to it, such as the jump back to an epilogue shared with an earlier path,
    is no loop, whatever lies between the two.
  * A call the loop holds is a problem; so is a branch to an address inside the function where no
    instruction begins, since the listing cannot then be read.

A call or tail call whose operand names a symbol (`_…`, not a "symbol stub for:") is a function
defined in the binary, such as a toolkit function the optimiser left out of line: it is read the
same way, to a depth of 3 counting the caller, each symbol once. A call to a stub (vDSP_vsmul, say)
is not followed. In --listing mode nothing is followed and nothing is demangled.

Exit status: 0 no problem; 1 a call inside a loop, a branch that cannot be read, or fewer callers
than declared; 2 a usage error, a missing binary or a tool that cannot be run.
"""
import os
import re
import subprocess
import sys

CALLS = ("bl", "blr", "blraa", "blraaz", "blrab", "blrabz", "br", "braa", "braaz", "brab", "brabz")
JUMPS = ("br", "braa", "braaz", "brab", "brabz")             # calls that do not come back
BRANCHES = ("b", "cbz", "cbnz", "tbz", "tbnz")
ENDS = ("ret", "retaa", "retab", "brk", "udf", "hlt")        # nothing in the function follows them
PREFIX = "perElementCaller"
DEPTH = 3
INSTRUCTION = re.compile(r"^([0-9a-fA-F]+)\t(\S+)(?:\t(.*))?$")
ADDRESS = re.compile(r"(?:^|[\s,])0x([0-9a-fA-F]+)\b")
STUB = "symbol stub for:"


class Usage(Exception):
    """An argument, a file or a tool that is not there: exit status 2."""


def reached(start, edges, stop=None):
    """The instructions reached from the instruction start along edges, start included; a walk that
    comes to stop goes no further from it."""
    seen, pending = {start}, [start]
    while pending:
        current = pending.pop()
        if current == stop:
            continue
        for following in edges[current]:
            if following not in seen:
                seen.add(following)
                pending.append(following)
    return seen


class Listing:
    """One function: its instructions, its loops and its calls."""

    def __init__(self, label, lines):
        self.label = label
        self.instructions = []
        for line in lines:
            match = INSTRUCTION.match(line.rstrip("\n"))
            if match:
                operands = match.group(3) or ""
                comment = ""
                if " ; " in operands:
                    operands, comment = operands.split(" ; ", 1)
                self.instructions.append((int(match.group(1), 16), match.group(2), operands.strip(), comment.strip()))
        # A loop is (target address, branch address, the indices of the instructions it holds); a call
        # is (index, text, the symbol to follow or None); an unreadable branch (address, text, target).
        self.loops, self.calls, self.unreadable = [], [], []
        if not self.instructions:
            return
        count = len(self.instructions)
        low, high = self.instructions[0][0], self.instructions[-1][0]
        position = {instruction[0]: index for index, instruction in enumerate(self.instructions)}
        successors, backward = [], []
        for index, (address, mnemonic, operands, comment) in enumerate(self.instructions):
            text = mnemonic + (" " + operands if operands else "") + (" ; " + comment if comment else "")
            symbol = operands if operands.startswith("_") else None
            following = [index + 1] if index + 1 < count else []
            if mnemonic in CALLS:
                self.calls.append((index, text, None if STUB in comment else symbol))
                successors.append([] if mnemonic in JUMPS else following)
                continue
            if mnemonic in ENDS:
                successors.append([])
                continue
            if not (mnemonic in BRANCHES or mnemonic.startswith("b.")):
                successors.append(following)
                continue
            onward = following if mnemonic != "b" else []        # where a conditional branch falls through
            if symbol is not None:
                self.calls.append((index, text, symbol))             # a tail call by name
                successors.append(onward)
                continue
            targets = ADDRESS.findall(operands)
            if not targets:
                successors.append(following)
                continue
            target = int(targets[-1], 16)
            if not low <= target <= high:
                self.calls.append((index, text, None))               # a tail call outside the function
                successors.append(onward)
            elif target not in position:
                self.unreadable.append((address, text, target))
                successors.append(following)
            else:
                successors.append([position[target]] + onward)
                if target <= address:
                    backward.append((position[target], index))
        predecessors = [[] for _ in range(count)]
        for index, leads in enumerate(successors):
            for following in leads:
                predecessors[following].append(index)
        for start, end in backward:
            ahead = reached(start, successors)
            if end in ahead:                                         # the target comes back: a cycle
                held = ahead & reached(end, predecessors, stop=start)
                self.loops.append((self.instructions[start][0], self.instructions[end][0], held))

    def calls_inside_loops(self):
        """Each call that a loop holds, once, with the innermost loop that holds it."""
        inside = []
        for index, text, _ in self.calls:
            holding = [loop for loop in self.loops if index in loop[2]]
            if holding:
                inside.append((self.instructions[index][0], text, min(holding, key=lambda loop: len(loop[2]))))
        return inside

    def followed(self):
        """The symbols this function calls or tail-calls by name, in order, each once."""
        seen, symbols = set(), []
        for _, _, symbol in self.calls:
            if symbol is not None and symbol not in seen:
                seen.add(symbol)
                symbols.append(symbol)
        return symbols


def run(arguments, what):
    try:
        return subprocess.run(arguments, capture_output=True, text=True, check=True).stdout
    except FileNotFoundError:
        raise Usage("check-disassembly: %s cannot be run (is Xcode's command-line toolchain installed?)" % what)
    except subprocess.CalledProcessError as error:
        raise Usage("check-disassembly: %s failed: %s" % (what, (error.stderr or "").strip().splitlines()[:1]))


def demangled(symbols):
    """The simplified Swift names of the symbols (a symbol that is no Swift name stays as it is)."""
    names = {}
    if not symbols:
        return names
    output = run(["xcrun", "swift-demangle", "--simplified"] + list(symbols), "xcrun swift-demangle")
    for symbol, line in zip(symbols, output.splitlines()):
        names[symbol] = line.split(" ---> ", 1)[1] if " ---> " in line else line
    return names


def read_function(binary, symbol):
    """The listing of one function, from its label to the next; None when otool does not show it."""
    label = symbol + ":"
    try:
        process = subprocess.Popen(["xcrun", "otool", "-tV", "-p", symbol, binary], stdout=subprocess.PIPE,
                                   stderr=subprocess.DEVNULL, text=True)
    except FileNotFoundError:
        raise Usage("check-disassembly: xcrun otool cannot be run (is Xcode's command-line toolchain installed?)")
    lines, started, header = [], False, 0
    try:
        for line in process.stdout:
            line = line.rstrip("\n")
            if not started:
                header += 1
                if line == label:
                    started = True
                elif header > 4:        # otool prints the file and the section first; no label, no function
                    break
                continue
            if not INSTRUCTION.match(line) and line.endswith(":"):
                break                   # the next label
            lines.append(line)
    finally:
        process.kill()
        process.wait()
    return Listing(symbol, lines) if started else None


def describe(listing, name):
    inside = listing.calls_inside_loops()
    return "%s: %d instructions, %d loop(s), %d call(s), %s" % (
        name, len(listing.instructions), len(listing.loops), len(listing.calls),
        "none inside a loop" if not inside else "%d inside a loop" % len(inside))


def problems_of(listing, name):
    unreadable = ["check-disassembly: FAIL %s: the branch at 0x%x (%s) goes to 0x%x, where no instruction of the function begins" % (name, address, text, target)
                  for address, text, target in listing.unreadable]
    return unreadable + ["check-disassembly: FAIL %s: the call at 0x%x (%s) lies inside the loop 0x%x…0x%x" % (name, address, text, loop[0], loop[1])
                         for address, text, loop in listing.calls_inside_loops()]


def check_listings(folder):
    try:
        expected = int(open(os.path.join(folder, "expected-callers"), encoding="utf-8").read().strip())
    except (OSError, ValueError):
        raise Usage("check-disassembly: %s/expected-callers does not hold a number" % folder)
    files = sorted(name for name in os.listdir(folder) if name.endswith(".s"))
    problems, callers = [], 0
    for file in files:
        lines = open(os.path.join(folder, file), encoding="utf-8").read().splitlines()
        labels = [index for index, line in enumerate(lines) if not INSTRUCTION.match(line) and line.endswith(":")]
        if not labels:
            raise Usage("check-disassembly: %s has no label line" % file)
        label = lines[labels[0]][:-1]
        end = labels[1] if len(labels) > 1 else len(lines)
        listing = Listing(label, lines[labels[0] + 1:end])
        name = label[1:] if label.startswith("_") else label
        callers += 1
        print("check-disassembly: " + describe(listing, name))
        problems += problems_of(listing, name)
    if callers < expected:
        problems.append("check-disassembly: FAIL found %d of %d callers" % (callers, expected))
    return callers, problems


def check_binary(binary, expected):
    if not os.path.isfile(binary):
        raise Usage("check-disassembly: there is no binary at %s (build the package in Release: ZTD_CONFIG=Release Scripts/xc.sh build)" % binary)
    symbols = []
    for line in run(["xcrun", "nm", "-U", binary], "xcrun nm").splitlines():
        fields = line.split()
        if len(fields) >= 3 and PREFIX in fields[2]:
            symbols.append(fields[2])
    names = demangled(sorted(set(symbols)))
    callers = sorted((name, symbol) for symbol, name in names.items() if name.startswith(PREFIX))
    problems, read = [], {}
    for name, symbol in callers:
        listing = read_function(binary, symbol)
        if listing is None:
            problems.append("check-disassembly: FAIL %s: otool shows no listing for %s" % (name, symbol))
            continue
        print("check-disassembly: " + describe(listing, name))
        problems += problems_of(listing, name)
        # What the caller reaches by name, breadth first, to a depth of 3 counting the caller.
        level, depth = [listing], 1
        while level and depth < DEPTH:
            following = []
            for function in level:
                for target in function.followed():
                    if target in read:
                        continue
                    read[target] = read_function(binary, target)
                    if read[target] is not None:
                        following.append(read[target])
            if following:
                labels = demangled([function.label for function in following])
                for function in following:
                    reached = labels.get(function.label, function.label)
                    print("check-disassembly:     reaches " + describe(function, reached))
                    problems += problems_of(function, "%s, in %s" % (name, reached))
            level, depth = following, depth + 1
    if len(callers) < expected:
        problems.append("check-disassembly: FAIL found %d of %d callers" % (len(callers), expected))
    return len(callers), problems


def main(arguments):
    try:
        if len(arguments) == 2 and arguments[0] == "--listing":
            callers, problems = check_listings(arguments[1])
        elif len(arguments) == 4 and arguments[0] == "--binary" and arguments[2] == "--expected" and arguments[3].isdigit():
            callers, problems = check_binary(arguments[1], int(arguments[3]))
        else:
            raise Usage("usage: disassembly.py --binary FILE --expected N | --listing DIR")
    except Usage as error:
        print(error, file=sys.stderr)
        return 2
    for problem in problems:
        print(problem)
    if problems:
        print("check-disassembly: FAILED (%d problem(s))" % len(problems))
        return 1
    print("check-disassembly: all checks passed (%d callers, no call inside a loop)" % callers)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
