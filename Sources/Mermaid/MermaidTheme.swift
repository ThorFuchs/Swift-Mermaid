// SPDX-License-Identifier: Apache-2.0
import Foundation

/// A Mermaid color theme: one of Mermaid's built-in themes or an app-defined style.
///
/// Pass a theme to ``MermaidRenderer/render(_:theme:)``, in
/// ``MermaidRenderOptions``, or to ``MermaidView``. If a view has no explicit
/// theme, it chooses ``default`` or ``dark`` from the SwiftUI color scheme.
///
/// By default, ``MermaidRenderOptions/lockTheme`` prevents front matter and
/// `%%{init}%%` directives in the diagram source from changing the theme, so
/// the colors always come from the app.
public enum MermaidTheme: Hashable, Sendable {
    /// Mermaid's default light theme.
    case `default`
    /// Mermaid's dark theme, intended for a dark background.
    case dark
    /// Mermaid's green forest theme.
    case forest
    /// Mermaid's grayscale neutral theme.
    case neutral
    /// Mermaid's `base` theme with app-defined colors and fonts.
    ///
    /// Mermaid derives the colors you leave unset from the ones you set.
    case custom(MermaidThemeVariables)

    /// Mermaid's name for the theme; custom styles use the `base` theme.
    var engineName: String {
        switch self {
        case .default: "default"
        case .dark: "dark"
        case .forest: "forest"
        case .neutral: "neutral"
        case .custom: "base"
        }
    }

    /// A stable textual digest of the theme for cache keys.
    var digest: String {
        switch self {
        case .custom(let variables): "base:" + variables.canonicalJSON
        default: engineName
        }
    }
}

/// Colors and fonts for a ``MermaidTheme/custom(_:)`` theme.
///
/// Each color is a CSS color string that Mermaid's color library accepts, such
/// as `"#1f6feb"`, `"rgb(31, 111, 235)"` or `"hsl(215, 84%, 52%)"`. Leave a
/// property `nil` to let Mermaid derive it from the others. The properties map
/// to Mermaid's theme variables of the same names; see
/// [Mermaid's theming guide](https://mermaid.js.org/config/theming.html).
///
/// ```swift
/// var style = MermaidThemeVariables()
/// style.primaryColor = "#e8f0fe"
/// style.primaryBorderColor = "#1f6feb"
/// style.lineColor = "#57606a"
/// style.fontFamily = "Georgia, serif"
/// style.fontSize = 14
/// let theme = MermaidTheme.custom(style)
/// ```
///
/// Values may contain letters, digits, spaces and the characters `# ( ) , . % + - / _`;
/// font families may also contain quotes. Other characters are rejected with
/// ``MermaidError/invalidOptions(_:)`` because Mermaid copies the values into
/// the diagram's stylesheet.
public struct MermaidThemeVariables: Hashable, Sendable, Codable {
    /// Whether Mermaid derives colors for a dark background.
    public var darkMode: Bool?
    /// The diagram background. Defaults to `transparent`.
    public var background: String?
    /// The CSS font family for diagram text. Defaults to the system font stack.
    public var fontFamily: String?
    /// The base font size in points (CSS pixels).
    public var fontSize: Double?
    /// The fill of primary nodes; Mermaid derives most other colors from it.
    public var primaryColor: String?
    /// Text on primary nodes.
    public var primaryTextColor: String?
    /// Borders of primary nodes.
    public var primaryBorderColor: String?
    /// The fill of secondary elements.
    public var secondaryColor: String?
    /// Text on secondary elements.
    public var secondaryTextColor: String?
    /// Borders of secondary elements.
    public var secondaryBorderColor: String?
    /// The fill of tertiary elements, such as clusters.
    public var tertiaryColor: String?
    /// Text on tertiary elements.
    public var tertiaryTextColor: String?
    /// Borders of tertiary elements.
    public var tertiaryBorderColor: String?
    /// The background of node shapes.
    public var mainBkg: String?
    /// Lines and arrows.
    public var lineColor: String?
    /// Text outside nodes, such as titles and edge labels.
    public var textColor: String?
    /// The fill of notes.
    public var noteBkgColor: String?
    /// Text in notes.
    public var noteTextColor: String?
    /// Borders of notes.
    public var noteBorderColor: String?
    /// The fill of error markers.
    public var errorBkgColor: String?
    /// Text of error markers.
    public var errorTextColor: String?
    /// Further Mermaid theme variables by name, such as `"pie1"` or `"git0"`.
    ///
    /// Names must start with a letter and contain only letters and digits.
    /// The named properties take precedence over entries with the same name.
    public var additional: [String: String]

    /// Creates theme variables; every property defaults to `nil`.
    public init(darkMode: Bool? = nil, background: String? = nil, fontFamily: String? = nil, fontSize: Double? = nil,
                primaryColor: String? = nil, primaryTextColor: String? = nil, primaryBorderColor: String? = nil,
                secondaryColor: String? = nil, secondaryTextColor: String? = nil, secondaryBorderColor: String? = nil,
                tertiaryColor: String? = nil, tertiaryTextColor: String? = nil, tertiaryBorderColor: String? = nil,
                mainBkg: String? = nil, lineColor: String? = nil, textColor: String? = nil,
                noteBkgColor: String? = nil, noteTextColor: String? = nil, noteBorderColor: String? = nil,
                errorBkgColor: String? = nil, errorTextColor: String? = nil, additional: [String: String] = [:]) {
        self.darkMode = darkMode
        self.background = background
        self.fontFamily = fontFamily
        self.fontSize = fontSize
        self.primaryColor = primaryColor
        self.primaryTextColor = primaryTextColor
        self.primaryBorderColor = primaryBorderColor
        self.secondaryColor = secondaryColor
        self.secondaryTextColor = secondaryTextColor
        self.secondaryBorderColor = secondaryBorderColor
        self.tertiaryColor = tertiaryColor
        self.tertiaryTextColor = tertiaryTextColor
        self.tertiaryBorderColor = tertiaryBorderColor
        self.mainBkg = mainBkg
        self.lineColor = lineColor
        self.textColor = textColor
        self.noteBkgColor = noteBkgColor
        self.noteTextColor = noteTextColor
        self.noteBorderColor = noteBorderColor
        self.errorBkgColor = errorBkgColor
        self.errorTextColor = errorTextColor
        self.additional = additional
    }

    /// The color properties with their Mermaid variable names.
    private var namedColors: [(String, String?)] {
        [("background", background), ("primaryColor", primaryColor), ("primaryTextColor", primaryTextColor),
         ("primaryBorderColor", primaryBorderColor), ("secondaryColor", secondaryColor),
         ("secondaryTextColor", secondaryTextColor), ("secondaryBorderColor", secondaryBorderColor),
         ("tertiaryColor", tertiaryColor), ("tertiaryTextColor", tertiaryTextColor),
         ("tertiaryBorderColor", tertiaryBorderColor), ("mainBkg", mainBkg), ("lineColor", lineColor),
         ("textColor", textColor), ("noteBkgColor", noteBkgColor), ("noteTextColor", noteTextColor),
         ("noteBorderColor", noteBorderColor), ("errorBkgColor", errorBkgColor), ("errorTextColor", errorTextColor)]
    }

    /// Whether a color or other value uses only characters of CSS colors and lengths.
    static func isSafeValue(_ value: String) -> Bool {
        !value.isEmpty && value.count <= 200 && value.unicodeScalars.allSatisfy { s in
            (s.isASCII && (CharacterSet.alphanumerics.contains(s) || " #(),.%+-/_".unicodeScalars.contains(s)))
        }
    }

    /// Whether a font family list uses only letters, digits, spaces, quotes and `,.-_`.
    static func isSafeFontFamily(_ value: String) -> Bool {
        !value.isEmpty && value.count <= 200 && value.unicodeScalars.allSatisfy { s in
            s.properties.isAlphabetic || s.properties.numericType != nil || " ,.-_'\"".unicodeScalars.contains(s)
        }
    }

    /// Whether `name` is an ASCII identifier that starts with a letter.
    static func isVariableName(_ name: String) -> Bool {
        guard let first = name.unicodeScalars.first, first.isASCII, CharacterSet.letters.contains(first) else { return false }
        return name.count <= 64 && name.unicodeScalars.allSatisfy { $0.isASCII && CharacterSet.alphanumerics.contains($0) }
    }

    /// Checks the values and returns Mermaid's `themeVariables`.
    func engineVariables(defaultFontFamily: String) throws -> [String: Any] {
        var result: [String: Any] = [:]
        for (name, value) in additional.sorted(by: { $0.key < $1.key }) {
            guard Self.isVariableName(name) else { throw MermaidError.invalidOptions("Invalid theme variable name \"\(name)\"") }
            guard Self.isSafeValue(value) else { throw MermaidError.invalidOptions("Invalid value for theme variable \(name)") }
            result[name] = value
        }
        for case let (name, value?) in namedColors {
            guard Self.isSafeValue(value) else { throw MermaidError.invalidOptions("Invalid value for theme variable \(name)") }
            result[name] = value
        }
        if let fontFamily, !Self.isSafeFontFamily(fontFamily) { throw MermaidError.invalidOptions("Invalid font family") }
        result["fontFamily"] = fontFamily ?? defaultFontFamily
        if let fontSize {
            guard fontSize.isFinite, fontSize > 0, fontSize <= 200 else { throw MermaidError.invalidOptions("Invalid font size") }
            result["fontSize"] = Self.cssPixels(fontSize)
        }
        if result["background"] == nil { result["background"] = "transparent" }
        if let darkMode { result["darkMode"] = darkMode }
        return result
    }

    /// Formats a size as CSS pixels with at most three decimals, such as `14.5px`.
    static func cssPixels(_ value: Double) -> String {
        let rounded = (value * 1000).rounded() / 1000
        return rounded == rounded.rounded() ? "\(Int(rounded))px" : "\(rounded)px"
    }

    /// Every property in a stable order, for cache keys and digests.
    var canonicalJSON: String {
        var object: [String: Any] = ["additional": additional]
        for case let (name, value?) in namedColors { object[name] = value }
        if let darkMode { object["darkMode"] = darkMode }
        if let fontFamily { object["fontFamily"] = fontFamily }
        if let fontSize { object["fontSize"] = fontSize }
        let data = (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])) ?? Data()
        return String(decoding: data, as: UTF8.self)
    }
}
