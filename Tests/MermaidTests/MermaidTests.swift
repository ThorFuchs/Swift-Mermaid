import CoreGraphics
import DiagramKitWeb
import Foundation
@testable import Mermaid
import PDFKit
import Testing

extension WebKitTestSuite {
@MainActor @Suite(.serialized) struct MermaidRendering {
    let renderer = MermaidRenderer.shared

    nonisolated static let diagrams = [
        "graph TD\n  A[Start] --> B{Ok?}\n  B -->|yes| C[Done]\n  B -->|no| A",
        "sequenceDiagram\n  participant U as User\n  participant A as Assistant\n  U->>A: Question\n  A-->>U: Answer",
        "classDiagram\n  class Library {\n    +String id\n    +open()\n  }\n  Library <|-- Corpus",
        "stateDiagram-v2\n  [*] --> Idle\n  Idle --> Building: update\n  Building --> Idle: activate",
        "erDiagram\n  CONVERSATION ||--o{ SECTION : has\n  SECTION ||--|{ MESSAGE : holds",
        "gantt\n  dateFormat YYYY-MM-DD\n  section RC1\n  Phase A :a1, 2026-11-14, 2d\n  M6.1 :after a1, 5d",
        "pie title Work modes\n  \"Research\" : 845\n  \"Build\" : 443",
        "mindmap\n  root((Chat Library))\n    Reader\n    Export\n    Search",
    ]

    @Test(arguments: diagrams) func rendersCommonDiagramTypes(_ source: String) async throws {
        let art = try await renderer.render(source)
        #expect(art.pdf.starts(with: Array("%PDF".utf8)))
        #expect(art.size.width > 40 && art.size.height > 20)
        #expect(art.page != nil)
    }

    @Test(arguments: diagrams) func drawsEveryTypeAsInANotebook(_ source: String) async throws {
        var options = MermaidRenderOptions(theme: .custom(MermaidThemeVariables(fontFamily: "Helvetica")), idPrefix: "fixed")
        let exact = try await renderer.render(source, options: options)
        options.look = .notebook
        let art = try await renderer.render(source, options: options)
        #expect(art.svg != exact.svg && art.size == exact.size, "the layout stays")
        #expect(art.svg.contains("!important") && XMLParser(data: Data(art.svg.utf8)).parse())
        #expect(art.pdf.starts(with: Array("%PDF".utf8)) && art.page != nil)
        let again = try await MermaidRenderer().render(source, options: options)
        #expect(again.svg == art.svg, "deterministic")
    }

    @Test func theNotebookLookUsesHandwritingAndKeepsArrowheads() async throws {
        var options = MermaidRenderOptions()
        options.look = .notebook
        let art = try await renderer.render("%%{init: {'look': 'handDrawn'}}%%\ngraph LR\n  A[Start] --> B[Done]", options: options)
        #expect(art.svg.contains(WebNotebook.fontFamily) && art.svg.contains("marker-end:url(#"))
        #expect(PDFDocument(data: art.pdf)?.page(at: 0)?.string?.contains("Start") == true, "text stays text")
        let exact = try await renderer.render("graph LR\n  A[Start] --> B[Done]")
        #expect(!exact.svg.contains(WebNotebook.fontFamily))
    }

    /// The hatching is the only part that is drawn 1.4 points wide.
    @Test func darkThemesAreHatchedAndSlicesAreAlike() async throws {
        let pie = "pie\n  \"Research\" : 845\n  \"Build\" : 443\n  \"Meet\" : 300"
        func hatched(darkMode: Bool, text: String, pie1: String) async throws -> Int {
            let variables = MermaidThemeVariables(darkMode: darkMode, primaryTextColor: text, textColor: text, additional: [
                "pie1": pie1, "pie2": "#34C759", "pie3": "#FF8D28", "pieSectionTextColor": text,
            ])
            var options = MermaidRenderOptions(theme: .custom(variables))
            options.look = .notebook
            return try await renderer.render(pie, options: options).svg.matches(of: /stroke-width: ?1\.4!important/).count
        }
        // Three slices and their keys in the legend.
        #expect(try await hatched(darkMode: true, text: "#F2F2F7", pie1: "#0088FF") == 6)
        #expect(try await hatched(darkMode: false, text: "#1C1C1E", pie1: "#0088FF") == 6)
        #expect(try await hatched(darkMode: false, text: "#1C1C1E", pie1: "#ECECFF") == 0, "a light slice keeps all plain")
    }

    @Test func aWideDiagramDoesNotChangeTheNextGanttChart() async throws {
        let gantt = Self.diagrams[5]
        let options = MermaidRenderOptions(idPrefix: "fixed")
        let fresh = try await MermaidRenderer().render(gantt, options: options)
        let used = MermaidRenderer()
        let wide = try await used.render("graph LR\n  " + (0..<30).map { "N\($0)[Step \($0)]" }.joined(separator: " --> "))
        #expect(wide.size.width > 1300)
        let next = try await used.render(gantt, options: options)
        #expect(next.size == fresh.size && next.svg == fresh.svg)
    }

    @Test func invalidSourceIsAParseError() async {
        await #expect(throws: MermaidError.self) { try await renderer.render("graph TD\n  A -->") }
        do { _ = try await renderer.render("this is not mermaid") } catch MermaidError.parse(let diagnostic) {
            #expect(!diagnostic.message.isEmpty)
            #expect(diagnostic.diagramType == nil)
        } catch { Issue.record("unexpected \(error)") }
    }

    @Test func strictSecurityLeavesNoLinksOrScripts() async throws {
        let source = """
        graph TD
          A["<img src=x onerror=alert(1)> <b>bold</b>"] --> B[Next]
          click A "https://example.com" "tooltip"
          click B call alert()
        """
        let art = try await renderer.render(source)
        let page = try #require(PDFDocument(data: art.pdf)?.page(at: 0))
        #expect(page.annotations.isEmpty, "strict mode: no link annotations")
    }

    @Test(arguments: [
        "flowchart LR\nA-->B",
        "sequenceDiagram\nAlice->>Bob: Hello",
        "classDiagram\nA <|-- B",
        "stateDiagram-v2\n[*] --> Active",
        "erDiagram\nUSER ||--o{ POST : writes",
        "gantt\n title A\n dateFormat YYYY-MM-DD\n section X\n Task :a, 2020-01-01, 2d",
        "pie\n \"A\" : 2\n \"B\" : 3",
        "mindmap\n  root((Root))\n    Child",
    ]) func rendersSwiftMDCompatibilitySamples(_ source: String) async throws {
        // Shared syntax examples, not a guarantee that other Mermaid renderers behave identically.
        let artwork = try await renderer.render(source)
        #expect(artwork.page != nil && artwork.size.width > 0 && artwork.size.height > 0)
    }

    @Test func darkAndLightAreSeparateRenders() async throws {
        let light = try await renderer.render(Self.diagrams[0], dark: false)
        let again = try await renderer.render(Self.diagrams[0], dark: false)
        let dark = try await renderer.render(Self.diagrams[0], dark: true)
        #expect(light === again)
        #expect(light !== dark)
    }

    @Test func themesHaveSeparateCacheEntriesAndLegacyCallsMatch() async throws {
        let renderer = MermaidRenderer()
        let source = Self.diagrams[0]
        let light = try await renderer.render(source, theme: .default)
        let dark = try await renderer.render(source, theme: .dark)
        let forest = try await renderer.render(source, theme: .forest)
        let neutral = try await renderer.render(source, theme: .neutral)
        #expect(try await renderer.render(source) === light)
        #expect(try await renderer.render(source, dark: true) === dark)
        #expect(try renderer.cached(source, theme: .forest)?.get() === forest)
        #expect(forest !== neutral && forest !== light && dark !== light)
        #expect(Set([light.svg, dark.svg, forest.svg, neutral.svg]).count == 4)
    }

    @Test func artworkContainsWellFormedSVGAndPDF() async throws {
        let art = try await renderer.render(Self.diagrams[0], theme: .forest)
        let parser = XMLParser(data: Data(art.svg.utf8))
        #expect(parser.parse(), "SVG must be well-formed XML: \(String(describing: parser.parserError))")
        #expect(art.svg.contains("<svg"))
        #expect(art.svg.contains("viewBox="))
        #expect(art.svg.contains("Start"))
        #expect(PDFDocument(data: art.pdf)?.pageCount == 1)
    }

    @Test func overlongSourceIsRejected() async {
        await #expect(throws: MermaidError.tooLong) { try await renderer.render(String(repeating: "a", count: MermaidRenderer.maximumSourceLength + 1)) }
    }

    @Test func cancellationIsPreservedEvenForCachedArtwork() async throws {
        let renderer = MermaidRenderer()
        let source = Self.diagrams[0]
        _ = try await renderer.render(source)
        let task = Task { @MainActor in try await renderer.render(source) }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test func concurrentRequestsRenderDistinctDiagrams() async throws {
        let renderer = MermaidRenderer()
        async let first = renderer.render(Self.diagrams[0])
        async let second = renderer.render(Self.diagrams[1])
        let (a, b) = try await (first, second)
        #expect(a.page != nil && b.page != nil)
        #expect(a !== b)
    }

    /// Mermaid measures an empty text line with a zero-width space; WebKit's `getBBox` gives that
    /// 0×0, which Mermaid 12.3.0 reports as "svg element not in render tree" (see
    /// Documentation/KNOWN-UPSTREAM-ISSUES.md). The page script gives such a line one line's height.
    @Test(arguments: [
        "eventmodeling\n    tf 01 cmd ReserveTable\n    tf 02 evt Booking.TableReserved ->> 01 { \"table\": 7, \"guests\": 4 }",
        "sequenceDiagram\n    Alice->>Bob: first line<br/><br/>after an empty line",
    ]) func emptyMeasuredLinesRender(_ source: String) async throws {
        let renderer = MermaidRenderer()
        let artwork = try await renderer.render(source)
        #expect(artwork.page != nil && artwork.size.width > 40 && artwork.size.height > 20)
    }

    @Test func emptyMeasuredLineHasHeight() async throws {
        let renderer = MermaidRenderer()
        let one = try await renderer.render("sequenceDiagram\n    Alice->>Bob: first line<br/>second line")
        let gap = try await renderer.render("sequenceDiagram\n    Alice->>Bob: first line<br/><br/>second line")
        #expect(gap.size.height > one.size.height, "the empty line adds height")
    }

    @Test func wideDiagramKeepsItsNaturalSize() async throws {
        let nodes = (0..<30).map { "  N\($0)[Node \($0)] --> N\($0 + 1)[Node \($0 + 1)]" }.joined(separator: "\n")
        let art = try await renderer.render("graph LR\n" + nodes)
        #expect(art.size.width > 1500, "LR chain of 31 nodes is wider than the initial view")
        let box = try #require(art.page?.getBoxRect(.mediaBox))
        #expect(abs(box.width - art.size.width) < 2, "the PDF covers the whole diagram")
    }
}

/// Writes sample artwork for visual review when `SWIFT_MERMAID_SAMPLES` names a directory.
@MainActor @Suite struct MermaidSamples {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SWIFT_MERMAID_SAMPLES"] != nil))
    func writeSamples() async throws {
        let dir = URL(filePath: ProcessInfo.processInfo.environment["SWIFT_MERMAID_SAMPLES"]!)
        for (i, source) in MermaidRendering.diagrams.prefix(4).enumerated() {
            for dark in [false, true] {
                try await MermaidRenderer.shared.render(source, dark: dark).pdf.write(to: dir.appending(path: "mermaid-\(i)-\(dark ? "dark" : "light").pdf"))
            }
        }
    }
}
}
