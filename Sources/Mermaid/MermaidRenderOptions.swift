// SPDX-License-Identifier: Apache-2.0
import CryptoKit
import DiagramKitWeb
import Foundation

/// Options that control how ``MermaidRenderer`` renders a diagram.
///
/// Rendering is deterministic: the same source, options and bundled Mermaid
/// version on the same operating system produce byte-identical SVG. All
/// options are part of the cache key.
///
/// ```swift
/// var options = MermaidRenderOptions(theme: .dark)
/// options.idPrefix = "diagram-3"
/// options.htmlLabels = false
/// ```
public struct MermaidRenderOptions: Hashable, Sendable {
    /// The color theme. Defaults to ``MermaidTheme/default``.
    public var theme: MermaidTheme
    /// The prefix for every `id` in the SVG, or `nil` to derive one from the
    /// source and options.
    ///
    /// The SVG's root element uses the prefix as its ID; all other IDs have the
    /// form `<prefix>-<n>`, numbered in document order. Give each diagram that
    /// is embedded inline in the same HTML page its own prefix so the IDs and
    /// the diagrams' stylesheets don't collide. A prefix has 1 to 64 ASCII
    /// letters, digits, `-` or `_`, and starts with a letter so it's a valid
    /// CSS ID selector; see ``MermaidRenderOptions/isValidIDPrefix(_:)``.
    ///
    /// The derived prefix is `mermaid-` followed by 16 hexadecimal digits of
    /// a SHA-256 digest of the source and the other options, so different
    /// diagrams get different prefixes while identical input gets identical output.
    public var idPrefix: String?
    /// Whether the diagram source is prevented from changing the theme.
    ///
    /// When `true` (the default), Mermaid ignores `theme`, `themeVariables`,
    /// `themeCSS`, `fontFamily`, `darkMode` and `look` in front matter and
    /// `%%{init}%%` directives, so the app's style always applies. Other
    /// diagram settings in the source, such as layout options, still apply.
    public var lockTheme: Bool
    /// Whether Mermaid may render labels as HTML inside SVG `foreignObject` elements.
    ///
    /// When `true` (the default), Mermaid uses its defaults and the source may
    /// configure label rendering. When `false`, labels are SVG `text` elements,
    /// and the source can't turn HTML labels back on, so SVG consumers without
    /// HTML support (such as usvg, Typst and many EPUB readers) show the
    /// labels. Markdown formatting and line wrapping in labels are more limited
    /// as SVG text. Event modeling diagrams always use HTML labels.
    public var htmlLabels: Bool
    /// Whether lines and areas are exact or drawn as in a notebook. Defaults to `.normal`.
    ///
    /// The notebook look draws wavering lines and hatched areas on the same
    /// layout, for every diagram type, in the system's handwriting font,
    /// Noteworthy, unless a custom theme names another
    /// (``MermaidThemeVariables/fontFamily``). Areas stay plain where hatching
    /// would harm reading, such as under light text. Mermaid's own `look`
    /// setting in the source has no effect on such a diagram.
    public var look: DiagramLook = .normal

    /// Creates render options.
    /// - Parameters:
    ///   - theme: The color theme.
    ///   - idPrefix: The SVG ID prefix, or `nil` to derive one from the input.
    ///   - lockTheme: Whether the source is prevented from changing the theme.
    ///   - htmlLabels: Whether labels may be HTML inside `foreignObject` elements.
    public init(theme: MermaidTheme = .default, idPrefix: String? = nil, lockTheme: Bool = true, htmlLabels: Bool = true) {
        self.theme = theme
        self.idPrefix = idPrefix
        self.lockTheme = lockTheme
        self.htmlLabels = htmlLabels
    }

    /// Returns whether a string can be used as ``idPrefix``.
    ///
    /// A valid prefix has 1 to 64 characters from `A`–`Z`, `a`–`z`, `0`–`9`,
    /// `-` and `_`, and starts with a letter.
    /// - Parameter prefix: The candidate prefix.
    /// - Returns: `true` if the renderer accepts the prefix.
    public static func isValidIDPrefix(_ prefix: String) -> Bool {
        let scalars = prefix.unicodeScalars
        guard (1...64).contains(scalars.count), let first = scalars.first, first.isASCII,
              CharacterSet.letters.contains(first) else { return false }
        return scalars.allSatisfy { $0.isASCII && (CharacterSet.alphanumerics.contains($0) || $0 == "-" || $0 == "_") }
    }

    /// The options without the ID prefix, in a stable textual form.
    var digest: String {
        "v1|theme=\(theme.digest)|lock=\(lockTheme)|html=\(htmlLabels)"
            + (look == .notebook ? "|look=notebook.\(WebNotebook.version)" : "")
    }

    /// The ID prefix used for `source`, after validation.
    func resolvedIDPrefix(for source: Data) throws -> String {
        if let idPrefix {
            guard Self.isValidIDPrefix(idPrefix) else {
                throw MermaidError.invalidOptions("Invalid ID prefix \"\(idPrefix)\": use 1 to 64 ASCII letters, digits, - or _, starting with a letter")
            }
            return idPrefix
        }
        var hasher = SHA256()
        hasher.update(data: Data(digest.utf8))
        hasher.update(data: Data([0]))
        hasher.update(data: source)
        return "mermaid-" + hasher.finalize().prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}
