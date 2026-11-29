import Foundation
import Testing
import ZTronDSPCore
import ZTronDSPTesting

@Suite("MATLABScript (WP-120)")
struct MATLABScriptTests {
    /// The golden script: every kind of variable and every plot command, in a script that runs
    /// under GNU Octave. Tests/Golden/generators/matlab_writer.py writes it (STG-2), and
    /// Scripts/golden.sh --octave runs it (WP-910).
    private static func golden() throws -> String {
        let url = try #require(Bundle.module.url(forResource: "script_writer", withExtension: "m", subdirectory: "Golden"), "Golden/script_writer.m is not in the test bundle")
        return try String(contentsOf: url, encoding: .utf8)
    }

    private func build() throws -> MATLABScript {
        try MATLABScript()
            .comment("Pole-zero map of a second-order section")
            .comment("Written\r\nby\rthe\u{2028}writer")
            .scalar("fs", 48_000)
            .vector("w", [0.125, 0.25, 0.5, 1])
            .vector("g", [1, 0.5, 0.25] as [Float])
            .vector("p", real: [0.5, 0.5], imaginary: [0.5, -0.5])
            .matrix("H", rows: [[1, 2, 3, 4], [5, 6, 7, 8]])
            .matrix("S", values: [0, 0.5, 1, 1.5, 2, 2.5], rows: 3, columns: 2)
            .vector("d", optional: [1, nil, 3])
            .vector("q", real: [1, 1, -0.0, 1, .nan], imaginary: [.nan, -.infinity, 1, -0.0, 1])
            .matrix("E", values: [], rows: 0, columns: 3)
            .matrix("F", rows: [[], []])
            .subplot(2, 2, 1)
            .plot("w", "20*log10(abs(H(1,:)))", style: "r--")
            .hold()
            .stem("real(p)", "imag(p)", style: "x")
            .hold(false)
            .grid()
            .grid(false)
            .xlabel("Frequency (Hz)")
            .ylabel("Magnitude (dB)")
            .title("It's a filter")
            .axis("equal")
            .axis(x: 0 ... 24_000, y: -90 ... 6)
            .subplot(2, 2, 2)
            .semilogx("w", "w")
            .xlabel("Frequency (Hz)")
            .ylabel("Gain")
            .subplot(2, 2, 3)
            .loglog("w", "w")
            .xlabel("Frequency (Hz)")
            .ylabel("Gain")
            .subplot(2, 2, 4)
            .imagesc("w", "g", "S")
            .colorbar()
            .xlabel("Time (s)")
            .ylabel("Band")
    }

    @Test func emittedTextEqualsTheGoldenScript() throws {
        #expect(try build().text == Self.golden())
    }

    @Test func equalInputGivesEqualText() throws {
        #expect(try build() == build(), "no date, no machine name (MAT-4)")
        #expect(try build().text == build().text)
        #expect(MATLABScript().text == "" && MATLABScript().lines.isEmpty)
        let first = try MATLABScript().scalar("a", 1), second = MATLABScript().grid()
        #expect(first.appending(second).lines == ["a = 1;", "grid on;"])
    }

    /// MAT-3: 17 significant digits from Double, 9 from Float, so the numbers read back exactly.
    @Test func numbersReadBackExactly() {
        var generator = SeededGenerator(seed: 120)
        var doubles: [Double] = [0, -0.0, 1, 0.1, 1.0 / 3, .pi, 1e-300, 1e300, 123_456_789.123_456_789, .leastNonzeroMagnitude,
                                 .leastNormalMagnitude, .greatestFiniteMagnitude, 2.2250738585072014e-308, 4.9e-324]
        for _ in 0 ..< 2_000 { doubles.append(Double(bitPattern: generator.next())) }
        for value in doubles where value.isFinite {
            #expect(Double(MATLABScript.format(value)) == value, "\(value) → \(MATLABScript.format(value))")
        }
        var floats: [Float] = [0, 1, 0.1, 1.0 / 3, .pi, 1e-38, 1e38, .leastNonzeroMagnitude, .greatestFiniteMagnitude, 16_777_216]
        for _ in 0 ..< 2_000 { floats.append(Float(bitPattern: UInt32(truncatingIfNeeded: generator.next()))) }
        for value in floats where value.isFinite {
            #expect(Float(MATLABScript.format(value)) == value, "\(value) → \(MATLABScript.format(value))")
        }
        #expect(MATLABScript.format(0.1) == "0.10000000000000001")
        #expect(MATLABScript.format(Float(0.1)) == "0.100000001")
        #expect(MATLABScript.format(48_000.0) == "48000")
    }

    @Test func undefinedValuesAreWrittenAsNaN() throws {
        #expect(MATLABScript.format(Double.nan) == "NaN" && MATLABScript.format(Float.nan) == "NaN")
        #expect(MATLABScript.format(Double.infinity) == "Inf" && MATLABScript.format(-Double.infinity) == "-Inf")
        #expect(MATLABScript.format(Float.infinity) == "Inf" && MATLABScript.format(-Float.infinity) == "-Inf")
        #expect(try MATLABScript().vector("gd", optional: [nil, 2.5]).text == "gd = [NaN 2.5];\n")
    }

    @Test func anOversizedVariableIsExportTooLarge() throws {
        let limit = MATLABScript.elementLimit
        #expect(limit == 4_000_000)
        #expect(throws: DSPError.exportTooLarge(elements: limit + 1, limit: limit)) {
            try MATLABScript().vector("x", [Float](repeating: 0, count: limit + 1))
        }
        #expect(throws: DSPError.exportTooLarge(elements: limit + 1, limit: limit)) {
            try MATLABScript().vector("x", [Double](repeating: 0, count: limit + 1))
        }
        #expect(throws: DSPError.exportTooLarge(elements: 2_001 * 2_000, limit: limit)) {
            try MATLABScript().matrix("x", values: [Float](repeating: 0, count: 2_001 * 2_000), rows: 2_001, columns: 2_000)
        }
        #expect(throws: DSPError.exportTooLarge(elements: 2_001 * 2_000, limit: limit)) {
            try MATLABScript().matrix("x", rows: [[Double]](repeating: [Double](repeating: 0, count: 2_000), count: 2_001))
        }
        #expect(throws: DSPError.exportTooLarge(elements: limit + 1, limit: limit)) {
            try MATLABScript().vector("x", real: [Double](repeating: 0, count: limit + 1), imaginary: [Double](repeating: 0, count: limit + 1))
        }
        // Exactly at the limit is accepted.
        #expect(try MATLABScript().matrix("x", values: [Float](repeating: 0, count: 2_000 * 2_000), rows: 2_000, columns: 2_000).lines.count == 1)
    }

    @Test(arguments: ["", "1x", "a b", "a-b", "x.y", "é", "_x", String(repeating: "a", count: 64),
                      "end", "for", "endfunction", "unwind_protect_cleanup", "NaN", "complex", "plot"])
    func namesThatAreNotMATLABIdentifiersAreRejected(name: String) {
        #expect(throws: DSPError.self) { try MATLABScript().scalar(name, 1) }
        #expect(throws: DSPError.self) { try MATLABScript().vector(name, [1.0]) }
        #expect(throws: DSPError.self) { try MATLABScript().vector(name, [1] as [Float]) }
        #expect(throws: DSPError.self) { try MATLABScript().vector(name, real: [1], imaginary: [1]) }
        #expect(throws: DSPError.self) { try MATLABScript().matrix(name, rows: [[1]]) }
        #expect(throws: DSPError.self) { try MATLABScript().matrix(name, values: [1], rows: 1, columns: 1) }
    }

    @Test func validNamesAndShapes() throws {
        #expect(try MATLABScript().scalar("x_1", 2).text == "x_1 = 2;\n")
        #expect(try MATLABScript().scalar(String(repeating: "a", count: 63), 2).lines.count == 1)
        #expect(try MATLABScript().vector("e", [Double]()).text == "e = [];\n")
        #expect(try MATLABScript().matrix("m", rows: []).text == "m = [];\n")
        #expect(try MATLABScript().vector("z", real: [1, -2], imaginary: [-0.0, 3]).text == "z = complex([1 -2], [-0 3]);\n")
        #expect(throws: DSPError.self) { try MATLABScript().matrix("m", rows: [[1, 2], [3]]) }
        #expect(throws: DSPError.self) { try MATLABScript().matrix("m", values: [1, 2, 3], rows: 2, columns: 2) }
        #expect(throws: DSPError.self) { try MATLABScript().matrix("m", values: [], rows: -1, columns: 0) }
        #expect(throws: DSPError.self) { try MATLABScript().vector("z", real: [1], imaginary: [1, 2]) }
    }

    /// Every line break is folded, so no text can end a statement or a comment (A-46, B-27), and
    /// `axis` takes only its five keywords.
    @Test func textInCommandsCannotBreakOutOfItsQuotes() throws {
        #expect(MATLABScript().title("a'); system('rm -rf /');\nx").lines == ["title('a''); system(''rm -rf /''); x');"])
        #expect(MATLABScript().comment("two\nlines").lines == ["% two lines"])
        #expect(MATLABScript().title("a\rb\r\nc\u{2028}d").lines == ["title('a b c d');"])
        #expect(MATLABScript().comment("a\rb\r\nc\u{2028}d").lines == ["% a b c d"])
        #expect(MATLABScript().plot("x\ndisp(1)", "y").lines == ["plot(x disp(1), y);"])
        #expect(MATLABScript().imagesc("x", "y\r", "c").lines == ["imagesc(x, y , c);", "axis xy;"])
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "axis", reason: "\"tight; quit\" is not one of the keywords equal, tight, square, xy and ij")) {
            try MATLABScript().axis("tight; quit")
        }
    }

    /// A complex vector that literals cannot hold is written with `complex`, which keeps NaN, ±∞
    /// and −0 in both parts (MAT-3; A-45, B-12).
    @Test func aComplexVectorThatLiteralsCannotHoldIsWrittenWithComplex() throws {
        let every = try MATLABScript().vector("z", real: [1, 1, 1, -0.0, 1, .nan, 2], imaginary: [.nan, .infinity, -.infinity, 1, -0.0, 1, 0.5])
        #expect(every.text == "z = complex([1 1 1 -0 1 NaN 2], [NaN Inf -Inf 1 -0 1 0.5]);\n")
        #expect(try MATLABScript().vector("z", real: [1, 2], imaginary: [.nan, 1]).text == "z = complex([1 2], [NaN 1]);\n", "a NaN imaginary part")
        #expect(try MATLABScript().vector("z", real: [1, 2], imaginary: [-.infinity, 1]).text == "z = complex([1 2], [-Inf 1]);\n", "an infinite imaginary part")
        #expect(try MATLABScript().vector("z", real: [-0.0, 2], imaginary: [1, 1]).text == "z = complex([-0 2], [1 1]);\n", "a −0 real part")
        #expect(try MATLABScript().vector("z", real: [1, 2], imaginary: [-0.0, 1]).text == "z = complex([1 2], [-0 1]);\n", "a −0 imaginary part")
        #expect(try MATLABScript().vector("z", real: [.nan, .infinity, -.infinity, 0], imaginary: [1, -2, 0.5, 0]).text == "z = [NaN+1i Inf-2i -Inf+0.5i 0+0i];\n",
                "a real part that is not finite stays a literal, which MATLAB and Octave read exactly")
    }

    /// A shape whose element count overflows is a typed error, not a trap (§9.3; A-44, B-13).
    @Test func aShapeWhoseProductOverflowsIsATypedError() {
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "m", reason: "2 values do not fill 9223372036854775807 × 2")) {
            try MATLABScript().matrix("m", values: [1, 2], rows: .max, columns: 2)
        }
        #expect(throws: DSPError.self) { try MATLABScript().matrix("m", values: [], rows: 2, columns: .max) }
        #expect(throws: DSPError.self) { try MATLABScript().matrix("m", values: [], rows: .max, columns: .max) }
    }

    /// An empty matrix with rows or columns is written `zeros`, so its shape reads back (MAT-3; B-27).
    @Test func anEmptyMatrixKeepsItsShape() throws {
        #expect(try MATLABScript().matrix("E", values: [], rows: 0, columns: 3).text == "E = zeros(0, 3);\n")
        #expect(try MATLABScript().matrix("E", values: [], rows: 2, columns: 0).text == "E = zeros(2, 0);\n")
        #expect(try MATLABScript().matrix("E", values: [], rows: 0, columns: 0).text == "E = [];\n")
        #expect(try MATLABScript().matrix("F", rows: [[], []]).text == "F = zeros(2, 0);\n")
        #expect(try MATLABScript().matrix("F", rows: []).text == "F = [];\n")
    }

    /// The reserved words of MATLAB and Octave and the functions the script calls are not names
    /// (A-46, B-27); `i`, `j` and `pi` stay names, as the writer writes the unit only as a suffix.
    @Test func reservedWordsAndTheWritersFunctionsAreNotNames() throws {
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "name", reason: "\"end\" is a reserved word of MATLAB and Octave")) {
            try MATLABScript().scalar("end", 1)
        }
        #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "name", reason: "\"zeros\" is a function the script calls; a variable of that name would hide it")) {
            try MATLABScript().scalar("zeros", 1)
        }
        for name in ["i", "j", "pi", "End", "ends"] {
            #expect(try MATLABScript().scalar(name, 1).lines == ["\(name) = 1;"])
        }
    }

    /// `subplot` names a panel of its grid and `axis` one of its keywords, or they throw (A-46, B-27).
    @Test func aSubplotOrAxisThatNamesNoPanelIsATypedError() throws {
        for (rows, columns, index) in [(0, 1, 1), (2, 2, 5), (1, -1, 1), (2, 2, 0)] {
            #expect(throws: DSPError.invalidParameter(stage: .none, parameter: "subplot", reason: "subplot(\(rows), \(columns), \(index)) names no panel: rows and columns from 1, and an index from 1 to rows · columns")) {
                try MATLABScript().subplot(rows, columns, index)
            }
        }
        #expect(try MATLABScript().subplot(.max, .max, .max).lines == ["subplot(\(Int.max), \(Int.max), \(Int.max));"],
                "rows · columns overflows, so every index is inside the grid")
        #expect(throws: DSPError.self) { try MATLABScript().axis("") }
        #expect(throws: DSPError.self) { try MATLABScript().axis("x y") }
        #expect(try MATLABScript().subplot(2, 2, 4).lines == ["subplot(2, 2, 4);"])
        for keyword in ["equal", "tight", "square", "xy", "ij"] {
            #expect(try MATLABScript().axis(keyword).lines == ["axis \(keyword);"])
        }
    }
}
