// SPDX-License-Identifier: Apache-2.0

/// An input or rendering failure reported by a Mermaid renderer.
///
/// ``MermaidView`` displays the source and an explanation if rendering fails.
/// Task cancellation is reported separately as `CancellationError`.
public enum MermaidError: Error, Sendable, Equatable {
    /// Mermaid rejected the source.
    ///
    /// The diagnostic contains Mermaid's message and, when Mermaid reports
    /// one, the position of the error in the source.
    case parse(MermaidDiagnostic)
    /// The source exceeds `MermaidRenderer.maximumSourceLength`.
    case tooLong
    /// An argument is invalid, for example an ID prefix with unsupported
    /// characters, a theme color Mermaid can't parse, or a PNG scale that
    /// isn't positive.
    ///
    /// The associated string describes the problem. Invalid options aren't cached.
    case invalidOptions(String)
    /// The rendering engine failed, timed out, or returned no measurable result.
    ///
    /// Engine failures are transient and aren't cached. The associated string
    /// describes the failure; don't rely on it as a stable error code.
    case engine(String)
}

/// Mermaid's explanation of a parse error, with its position when known.
///
/// ``line`` and ``column`` are 1-based and refer to the source passed to the
/// renderer, including any front matter, `%%{init}%%` directives and comments.
/// ``column`` and ``utf16Offset`` count UTF-16 code units, like `NSRange` and
/// text views; `String.Index(utf16Offset:in:)` converts the offset.
/// Mermaid reports positions for most diagram types, but not all; a position
/// is a best-effort hint for highlighting, not an exact span. ``message`` is
/// Mermaid's own text, which can number lines differently and can change
/// between Mermaid versions.
///
/// A diagnostic can be written as a string literal, which sets only its message.
public struct MermaidDiagnostic: Hashable, Sendable, Codable, CustomStringConvertible, ExpressibleByStringLiteral {
    /// Mermaid's error message.
    public var message: String
    /// The 1-based line of the error in the source, if Mermaid reported one.
    public var line: Int?
    /// The 1-based column of the error in its line, if Mermaid reported one.
    public var column: Int?
    /// Mermaid's identifier for the detected diagram type, such as
    /// `"flowchart-v2"` or `"sequence"`, or `nil` when no registered type matches.
    public var diagramType: String?
    /// The zero-based offset of the error in the source, in UTF-16 code units, if known.
    public var utf16Offset: Int?

    /// Creates a diagnostic.
    /// - Parameters:
    ///   - message: Mermaid's error message.
    ///   - line: The 1-based line of the error, if known.
    ///   - column: The 1-based column of the error, if known.
    ///   - diagramType: Mermaid's identifier for the detected diagram type, if any.
    ///   - utf16Offset: The zero-based offset of the error in UTF-16 code units, if known.
    public init(message: String, line: Int? = nil, column: Int? = nil, diagramType: String? = nil, utf16Offset: Int? = nil) {
        self.message = message
        self.line = line
        self.column = column
        self.diagramType = diagramType
        self.utf16Offset = utf16Offset
    }

    /// Creates a diagnostic that has only a message.
    /// - Parameter value: Mermaid's error message.
    public init(stringLiteral value: String) {
        self.init(message: value)
    }

    /// The message, preceded by the position when it's known.
    public var description: String {
        switch (line, column) {
        case let (line?, column?): "Line \(line), column \(column): \(message)"
        case let (line?, nil): "Line \(line): \(message)"
        default: message
        }
    }
}

/// The diagram type declared by Mermaid source, as found by
/// ``MermaidRenderer/detectType(_:)``.
public struct MermaidDiagramType: Hashable, Sendable {
    /// Mermaid's identifier for a registered diagram type, such as
    /// `"flowchart-v2"` or `"sequence"`; for a type the bundled Mermaid
    /// doesn't support, the first keyword of the diagram, such as `"zenuml"`.
    public let identifier: String
    /// Whether the bundled Mermaid has a renderer for this diagram type.
    public let isSupported: Bool

    /// Creates a diagram type.
    /// - Parameters:
    ///   - identifier: The diagram type identifier.
    ///   - isSupported: Whether the bundled Mermaid can render the type.
    public init(identifier: String, isSupported: Bool) {
        self.identifier = identifier
        self.isSupported = isSupported
    }
}
