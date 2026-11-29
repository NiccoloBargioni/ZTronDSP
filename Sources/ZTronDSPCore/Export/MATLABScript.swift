import Foundation

/// Anything that exports as a MATLAB script (§6.14, MAT-1). The script defines its data as
/// variables and then plots them; it is text, and the app decides where it goes (MAT-5).
///
/// `matlabScript()` runs in the background (BG-1, MAT-6): never on the main thread. It
/// allocates the text it returns.
public protocol MATLABExportable: Sendable {
    /// The script that defines the value's data and plots it, as text.
    func matlabScript() async throws(DSPError) -> String
}

/// A MATLAB script under construction: variable definitions, then plot commands (MAT-2).
///
/// The commands are core MATLAB only, so a script also runs in GNU Octave. Numbers are
/// written so that they read back exactly: 17 significant digits from `Double`, 9 from
/// `Float`; an undefined value is written as `NaN`, which a plot skips (MAT-3). A script
/// carries no date and no machine name: equal input gives equal text (MAT-4).
///
/// A script is an immutable value; every call returns a new one. Building one allocates and
/// belongs on the background executor, never on the analysis thread.
public struct MATLABScript: Hashable, Sendable {
    /// The lines of the script, in order.
    public let lines: [String]

    /// The most elements one variable may hold (MAT-4).
    public static let elementLimit = 4_000_000

    /// An empty script.
    public init() {
        lines = []
    }

    init(lines: [String]) {
        self.lines = lines
    }

    /// The script as text, one statement per line, ending in a newline.
    public var text: String {
        lines.isEmpty ? "" : lines.joined(separator: "\n") + "\n"
    }

    private func adding(_ line: String) -> MATLABScript {
        MATLABScript(lines: lines + [line])
    }

    // MARK: Numbers

    /// A `Double` as MATLAB reads it back exactly.
    public static func format(_ value: Double) -> String {
        if value.isNaN { return "NaN" }
        if value.isInfinite { return value < 0 ? "-Inf" : "Inf" }
        return String(format: "%.17g", value)
    }

    /// A `Float` as MATLAB reads it back exactly.
    public static func format(_ value: Float) -> String {
        if value.isNaN { return "NaN" }
        if value.isInfinite { return value < 0 ? "-Inf" : "Inf" }
        return String(format: "%.9g", Double(value))
    }

    /// The words MATLAB and GNU Octave reserve: those of Octave 11.3's `iskeyword()` that begin with a
    /// letter (MATLAB's 20 keywords are among them). No variable may have one of these names.
    private static let reservedWords: Set<String> = [
        "break", "case", "catch", "classdef", "continue", "do", "else", "elseif", "end", "end_try_catch",
        "end_unwind_protect", "endarguments", "endclassdef", "endenumeration", "endevents", "endfor",
        "endfunction", "endif", "endmethods", "endparfor", "endproperties", "endspmd", "endswitch", "endwhile",
        "for", "function", "global", "if", "otherwise", "parfor", "persistent", "return", "spmd", "switch",
        "try", "until", "unwind_protect", "unwind_protect_cleanup", "while",
    ]

    /// The functions a script of this writer calls; a variable of one of these names would hide it.
    private static let writtenFunctions: Set<String> = [
        "NaN", "Inf", "complex", "zeros", "plot", "semilogx", "loglog", "stem", "imagesc", "subplot",
        "xlabel", "ylabel", "title", "grid", "hold", "colorbar", "axis",
    ]

    private static func checkName(_ name: String) throws(DSPError) {
        let scalars = Array(name.unicodeScalars)
        let isLetter: (Unicode.Scalar) -> Bool = { ("a" ... "z").contains($0) || ("A" ... "Z").contains($0) }
        let isDigit: (Unicode.Scalar) -> Bool = { ("0" ... "9").contains($0) }
        guard let first = scalars.first, isLetter(first), scalars.count <= 63,
              scalars.allSatisfy({ isLetter($0) || isDigit($0) || $0 == "_" })
        else {
            throw .invalidParameter(stage: .none, parameter: "name", reason: "\"\(name)\" is not a MATLAB variable name")
        }
        guard !reservedWords.contains(name) else {
            throw .invalidParameter(stage: .none, parameter: "name", reason: "\"\(name)\" is a reserved word of MATLAB and Octave")
        }
        guard !writtenFunctions.contains(name) else {
            throw .invalidParameter(stage: .none, parameter: "name", reason: "\"\(name)\" is a function the script calls; a variable of that name would hide it")
        }
    }

    private static func checkSize(_ elements: Int) throws(DSPError) {
        guard elements <= elementLimit else {
            throw .exportTooLarge(elements: elements, limit: elementLimit)
        }
    }

    private static func oneLine(_ text: String) -> String { String(text.map { $0.isNewline ? " " : $0 }) }

    private static func quoted(_ text: String) -> String {
        "'" + oneLine(text).replacingOccurrences(of: "'", with: "''") + "'"
    }

    // MARK: Variables

    /// A comment line.
    public func comment(_ text: String) -> MATLABScript {
        adding("% " + Self.oneLine(text))
    }

    /// A scalar.
    public func scalar(_ name: String, _ value: Double) throws(DSPError) -> MATLABScript {
        try Self.checkName(name)
        return adding("\(name) = \(Self.format(value));")
    }

    /// A row vector of doubles.
    public func vector(_ name: String, _ values: [Double]) throws(DSPError) -> MATLABScript {
        try Self.checkName(name)
        try Self.checkSize(values.count)
        return adding("\(name) = [\(values.map { Self.format($0) }.joined(separator: " "))];")
    }

    /// A row vector of single-precision values.
    public func vector(_ name: String, _ values: [Float]) throws(DSPError) -> MATLABScript {
        try Self.checkName(name)
        try Self.checkSize(values.count)
        return adding("\(name) = [\(values.map { Self.format($0) }.joined(separator: " "))];")
    }

    /// A row vector of optional values; `nil` is written as `NaN` (MAT-3).
    public func vector(_ name: String, optional values: [Double?]) throws(DSPError) -> MATLABScript {
        try vector(name, values.map { $0 ?? .nan })
    }

    /// A complex row vector. Elements are written as literals `a+bi`. When one has an imaginary part
    /// that is NaN or infinite, or a part that is −0, the vector is written
    /// `complex([real parts], [imaginary parts])`, which keeps every part exactly (MAT-3).
    public func vector(_ name: String, real: [Double], imaginary: [Double]) throws(DSPError) -> MATLABScript {
        try Self.checkName(name)
        guard real.count == imaginary.count else {
            throw .invalidParameter(stage: .none, parameter: name, reason: "\(real.count) real parts and \(imaginary.count) imaginary parts")
        }
        try Self.checkSize(real.count)
        let isNegativeZero: (Double) -> Bool = { $0 == 0 && $0.sign == .minus }
        if zip(real, imaginary).contains(where: { re, im in !im.isFinite || isNegativeZero(re) || isNegativeZero(im) }) {
            let reals = real.map { Self.format($0) }.joined(separator: " ")
            let imaginaries = imaginary.map { Self.format($0) }.joined(separator: " ")
            return adding("\(name) = complex([\(reals)], [\(imaginaries)]);")
        }
        let elements = zip(real, imaginary).map { re, im -> String in
            let sign = im.sign == .minus ? "-" : "+"
            return "\(Self.format(re))\(sign)\(Self.format(abs(im)))i"
        }
        return adding("\(name) = [\(elements.joined(separator: " "))];")
    }

    /// A matrix from its rows, which must be of equal length. An empty matrix with rows or columns is
    /// written `zeros(rows, columns)`, so its shape reads back.
    public func matrix(_ name: String, rows: [[Double]]) throws(DSPError) -> MATLABScript {
        try Self.checkName(name)
        let columns = rows.first?.count ?? 0
        guard rows.allSatisfy({ $0.count == columns }) else {
            throw .invalidParameter(stage: .none, parameter: name, reason: "the rows of a matrix must be of equal length")
        }
        let (elements, overflow) = rows.count.multipliedReportingOverflow(by: columns)
        try Self.checkSize(overflow ? .max : elements)
        if elements == 0, !rows.isEmpty { return adding("\(name) = zeros(\(rows.count), 0);") }
        let body = rows.map { $0.map { Self.format($0) }.joined(separator: " ") }.joined(separator: "; ")
        return adding("\(name) = [\(body)];")
    }

    /// A single-precision matrix stored row by row: `rows · columns` values. An empty matrix with
    /// rows or columns is written `zeros(rows, columns)`, so its shape reads back.
    public func matrix(_ name: String, values: [Float], rows: Int, columns: Int) throws(DSPError) -> MATLABScript {
        try Self.checkName(name)
        let (elements, overflow) = rows.multipliedReportingOverflow(by: columns)
        guard rows >= 0, columns >= 0, !overflow, values.count == elements else {
            throw .invalidParameter(stage: .none, parameter: name, reason: "\(values.count) values do not fill \(rows) × \(columns)")
        }
        try Self.checkSize(values.count)
        if elements == 0, rows != 0 || columns != 0 { return adding("\(name) = zeros(\(rows), \(columns));") }
        var parts: [String] = []
        parts.reserveCapacity(rows)
        for row in 0 ..< rows {
            parts.append(values[row * columns ..< (row + 1) * columns].map { Self.format($0) }.joined(separator: " "))
        }
        return adding("\(name) = [\(parts.joined(separator: "; "))];")
    }

    // MARK: Plot commands (core MATLAB only)

    /// The line styles a plot command takes, such as `"-"`, `"o"`, `"r--"`.
    private func plotting(_ command: String, _ x: String, _ y: String, _ style: String?) -> MATLABScript {
        let x = Self.oneLine(x), y = Self.oneLine(y)
        return adding(style.map { "\(command)(\(x), \(y), \(Self.quoted($0)));" } ?? "\(command)(\(x), \(y));")
    }

    /// `plot(x, y)`: the names of two variables, or expressions over them. The expressions are MATLAB
    /// code inserted as given, with line breaks replaced by spaces.
    public func plot(_ x: String, _ y: String, style: String? = nil) -> MATLABScript { plotting("plot", x, y, style) }
    /// `semilogx(x, y)`. The expressions are MATLAB code inserted as given, with line breaks replaced
    /// by spaces.
    public func semilogx(_ x: String, _ y: String, style: String? = nil) -> MATLABScript { plotting("semilogx", x, y, style) }
    /// `loglog(x, y)`. The expressions are MATLAB code inserted as given, with line breaks replaced by
    /// spaces.
    public func loglog(_ x: String, _ y: String, style: String? = nil) -> MATLABScript { plotting("loglog", x, y, style) }
    /// `stem(x, y)`. The expressions are MATLAB code inserted as given, with line breaks replaced by
    /// spaces.
    public func stem(_ x: String, _ y: String, style: String? = nil) -> MATLABScript { plotting("stem", x, y, style) }

    /// `imagesc(x, y, c)` with the y axis pointing up, as a heat map is read. The expressions are
    /// MATLAB code inserted as given, with line breaks replaced by spaces.
    public func imagesc(_ x: String, _ y: String, _ c: String) -> MATLABScript {
        adding("imagesc(\(Self.oneLine(x)), \(Self.oneLine(y)), \(Self.oneLine(c)));").adding("axis xy;")
    }

    /// `subplot(rows, columns, index)`.
    ///
    /// - Throws: `DSPError.invalidParameter` unless rows and columns are at least 1 and the index lies in
    ///   `1 … rows · columns`.
    public func subplot(_ rows: Int, _ columns: Int, _ index: Int) throws(DSPError) -> MATLABScript {
        let (cells, overflow) = rows.multipliedReportingOverflow(by: columns)
        guard rows >= 1, columns >= 1, index >= 1, overflow || index <= cells else {
            throw .invalidParameter(stage: .none, parameter: "subplot", reason: "subplot(\(rows), \(columns), \(index)) names no panel: rows and columns from 1, and an index from 1 to rows · columns")
        }
        return adding("subplot(\(rows), \(columns), \(index));")
    }

    /// `xlabel('…')`, with `text` quoted for MATLAB.
    public func xlabel(_ text: String) -> MATLABScript { adding("xlabel(\(Self.quoted(text)));") }
    /// `ylabel('…')`, with `text` quoted for MATLAB.
    public func ylabel(_ text: String) -> MATLABScript { adding("ylabel(\(Self.quoted(text)));") }
    /// `title('…')`, with `text` quoted for MATLAB.
    public func title(_ text: String) -> MATLABScript { adding("title(\(Self.quoted(text)));") }
    /// `grid on` or `grid off`.
    public func grid(_ on: Bool = true) -> MATLABScript { adding(on ? "grid on;" : "grid off;") }
    /// `hold on` or `hold off`.
    public func hold(_ on: Bool = true) -> MATLABScript { adding(on ? "hold on;" : "hold off;") }
    /// `colorbar`.
    public func colorbar() -> MATLABScript { adding("colorbar;") }
    /// `axis` with a keyword: `equal`, `tight`, `square`, `xy` or `ij`.
    ///
    /// - Throws: `DSPError.invalidParameter` for any other text.
    public func axis(_ keyword: String) throws(DSPError) -> MATLABScript {
        guard ["equal", "tight", "square", "xy", "ij"].contains(keyword) else {
            throw .invalidParameter(stage: .none, parameter: "axis", reason: "\"\(keyword)\" is not one of the keywords equal, tight, square, xy and ij")
        }
        return adding("axis \(keyword);")
    }
    /// `axis([xmin xmax ymin ymax])`.
    public func axis(x: ClosedRange<Double>, y: ClosedRange<Double>) -> MATLABScript {
        adding("axis([\(Self.format(x.lowerBound)) \(Self.format(x.upperBound)) \(Self.format(y.lowerBound)) \(Self.format(y.upperBound))]);")
    }

    /// The scripts joined, this one first.
    public func appending(_ other: MATLABScript) -> MATLABScript {
        MATLABScript(lines: lines + other.lines)
    }
}
