// SPDX-License-Identifier: Apache-2.0
import CoreGraphics
import Foundation
import ImageIO
@testable import Mermaid
import Testing

/// Option validation, diagnostics and keys that don't need WebKit.
@Suite struct RenderOptionsValidation {
    @Test func idPrefixValidation() {
        for valid in ["a", "diagram-3", "Doc_12-fig", String(repeating: "x", count: 64)] {
            #expect(MermaidRenderOptions.isValidIDPrefix(valid), "\(valid)")
        }
        for invalid in ["", "1abc", "-abc", "_abc", "a b", "a.b", "a#b", "ä", "a\u{0}", String(repeating: "x", count: 65)] {
            #expect(!MermaidRenderOptions.isValidIDPrefix(invalid), "\(invalid)")
        }
    }

    @Test func derivedPrefixIsStableAndDependsOnInput() throws {
        let options = MermaidRenderOptions()
        let a = try options.resolvedIDPrefix(for: Data("graph LR\nA-->B".utf8))
        #expect(try options.resolvedIDPrefix(for: Data("graph LR\nA-->B".utf8)) == a)
        #expect(a.hasPrefix("mermaid-") && a.count == 24 && MermaidRenderOptions.isValidIDPrefix(a))
        #expect(try options.resolvedIDPrefix(for: Data("graph LR\nA-->C".utf8)) != a)
        #expect(try MermaidRenderOptions(theme: .dark).resolvedIDPrefix(for: Data("graph LR\nA-->B".utf8)) != a)
        #expect(try MermaidRenderOptions(idPrefix: "fig-1").resolvedIDPrefix(for: Data()) == "fig-1")
        #expect(throws: MermaidError.self) { try MermaidRenderOptions(idPrefix: "1fig").resolvedIDPrefix(for: Data()) }
    }

    @Test func cacheKeysAreByteExactAndIncludeEveryOption() throws {
        let composed = "graph LR\n  A[\u{E9}]", decomposed = "graph LR\n  A[e\u{301}]"
        #expect(composed == decomposed, "Swift string equality ignores normalization")
        let options = MermaidRenderOptions()
        #expect(try MermaidRenderer.key(composed, options) != MermaidRenderer.key(decomposed, options))
        #expect(try MermaidRenderer.key(composed, options) == MermaidRenderer.key(composed, options))
        let variants = [
            MermaidRenderOptions(),
            MermaidRenderOptions(theme: .dark),
            MermaidRenderOptions(theme: .custom(MermaidThemeVariables(primaryColor: "#123456"))),
            MermaidRenderOptions(theme: .custom(MermaidThemeVariables(primaryColor: "#654321"))),
            MermaidRenderOptions(idPrefix: "fig"),
            MermaidRenderOptions(lockTheme: false),
            MermaidRenderOptions(htmlLabels: false),
        ]
        let keys = try variants.map { try MermaidRenderer.key(composed, $0) }
        #expect(Set(keys).count == variants.count)
        #expect(Set(variants.map { MermaidRenderer.contentKey(for: composed, options: $0) }).count == variants.count)
    }

    @Test func contentKeyIsAStableDigest() {
        let key = MermaidRenderer.contentKey(for: "graph LR\nA-->B")
        #expect(key.count == 64 && key.allSatisfy { $0.isHexDigit && !$0.isUppercase })
        #expect(key == MermaidRenderer.contentKey(for: "graph LR\nA-->B", options: MermaidRenderOptions()))
        #expect(key != MermaidRenderer.contentKey(for: "graph LR\nA-->C"))
    }

    @Test func themeVariablesAreValidatedAndMapped() throws {
        var style = MermaidThemeVariables(darkMode: true, primaryColor: "#123456", lineColor: "rgb(1, 2, 3)")
        style.fontFamily = #""Iowan Old Style", Georgia, serif"#
        style.fontSize = 14.5
        style.additional = ["pie1": "hsl(10, 50%, 50%)", "primaryColor": "#ffffff"]
        let engine = try style.engineVariables(defaultFontFamily: "sans-serif")
        #expect(engine["primaryColor"] as? String == "#123456", "named properties take precedence")
        #expect(engine["pie1"] as? String == "hsl(10, 50%, 50%)")
        #expect(engine["fontSize"] as? String == "14.5px")
        #expect(engine["background"] as? String == "transparent")
        #expect(engine["darkMode"] as? Bool == true)
        #expect(engine["fontFamily"] as? String == #""Iowan Old Style", Georgia, serif"#)
        #expect(MermaidThemeVariables.cssPixels(16) == "16px")

        for bad in [MermaidThemeVariables(primaryColor: "red; } svg { display: none"),
                    MermaidThemeVariables(lineColor: "url(<x>)"),
                    MermaidThemeVariables(fontFamily: "Georgia; color: red"),
                    MermaidThemeVariables(fontSize: -1),
                    MermaidThemeVariables(additional: ["bad name": "#fff"]),
                    MermaidThemeVariables(additional: ["pie1": "{}"])] {
            #expect(throws: MermaidError.self) { try bad.engineVariables(defaultFontFamily: "sans-serif") }
        }
        #expect(MermaidTheme.custom(style).digest != MermaidTheme.custom(MermaidThemeVariables()).digest)
        #expect(MermaidTheme.custom(style).digest == MermaidTheme.custom(style).digest)
    }

    @Test func diagnosticsDescribeTheirPosition() throws {
        let literal: MermaidDiagnostic = "Unexpected token"
        #expect(literal == MermaidDiagnostic(message: "Unexpected token"))
        #expect(literal.description == "Unexpected token")
        #expect(MermaidDiagnostic(message: "Bad", line: 3, column: 7).description == "Line 3, column 7: Bad")
        #expect(MermaidDiagnostic(message: "Bad", line: 3).description == "Line 3: Bad")
        #expect(MermaidError.parse("x") == .parse(MermaidDiagnostic(message: "x")))
        let decoded = MermaidRenderer.diagnostic(["message": "m", "line": 4.0, "column": 2.0, "diagramType": "sequence"])
        #expect(decoded == MermaidDiagnostic(message: "m", line: 4, column: 2, diagramType: "sequence"))
        #expect(MermaidRenderer.diagnostic(["line": -1.0, "column": Double.nan]).line == nil)
        let data = try JSONEncoder().encode(decoded)
        #expect(try JSONDecoder().decode(MermaidDiagnostic.self, from: data) == decoded)
    }
}

extension WebKitTestSuite {
@MainActor @Suite(.serialized) struct RenderOptionsRendering {
    nonisolated static let flowchart = "flowchart LR\n  A[Start] --> B{Ok?}\n  B -->|yes| C[Done]\n  B -->|no| A"
    nonisolated static let classes = "classDiagram\n  class Library {\n    +String id\n    +open()\n  }\n  Library <|-- Corpus"
    nonisolated static let sequence = "sequenceDiagram\n  participant U as User\n  U->>A: Question\n  A-->>U: Answer\n  Note over U,A: Done"

    static func ids(_ svg: String) -> [String] {
        let regex = try! NSRegularExpression(pattern: #"\sid="([^"]+)""#)
        return regex.matches(in: svg, range: NSRange(svg.startIndex..., in: svg)).map { String(svg[Range($0.range(at: 1), in: svg)!]) }
    }

    @Test(arguments: [flowchart, classes, sequence])
    func identicalInputGivesByteIdenticalSVG(_ source: String) async throws {
        let options = MermaidRenderOptions(idPrefix: "fig")
        let first = try await MermaidRenderer().render(source, options: options)
        // A second renderer first renders other diagrams, advancing Mermaid's page-global counters.
        let other = MermaidRenderer()
        _ = try await other.render(Self.classes, options: MermaidRenderOptions(idPrefix: "warmup"))
        _ = try await other.render(Self.sequence, options: MermaidRenderOptions(idPrefix: "warmup2"))
        let second = try await other.render(source, options: options)
        #expect(Data(first.svg.utf8) == Data(second.svg.utf8))
        #expect(first.size == second.size)
        // Without an explicit prefix the derived prefix is deterministic too.
        let derivedA = try await MermaidRenderer().render(source)
        let derivedB = try await other.render(source)
        #expect(derivedA.svg == derivedB.svg)
    }

    @Test(arguments: [flowchart, classes, sequence])
    func distinctPrefixesNeverShareIDs(_ source: String) async throws {
        let renderer = MermaidRenderer()
        let a = try await renderer.render(source, options: MermaidRenderOptions(idPrefix: "first"))
        let b = try await renderer.render(source, options: MermaidRenderOptions(idPrefix: "second"))
        let aIDs = Self.ids(a.svg), bIDs = Self.ids(b.svg)
        #expect(!aIDs.isEmpty)
        #expect(Set(aIDs).isDisjoint(with: bIDs), "both diagrams can be inlined in one HTML page")
        #expect(aIDs.allSatisfy { $0 == "first" || $0.hasPrefix("first-") })
        #expect(bIDs.allSatisfy { $0 == "second" || $0.hasPrefix("second-") })
        #expect(a.svg.hasPrefix(#"<svg id="first""#) || a.svg.contains(#" id="first""#))
        // Every internal reference points at an ID in the same SVG.
        let refs = try NSRegularExpression(pattern: ##"url\(["']?#([^)"']+)["']?\)|href="#([^"]+)""##)
        let ids = Set(aIDs)
        for match in refs.matches(in: a.svg, range: NSRange(a.svg.startIndex..., in: a.svg)) {
            let range = match.range(at: 1).location != NSNotFound ? match.range(at: 1) : match.range(at: 2)
            let target = String(a.svg[Range(range, in: a.svg)!])
            #expect(ids.contains(target), "dangling reference to \(target)")
        }
    }

    @Test func invalidPrefixIsRejectedAndNotCached() async throws {
        let renderer = MermaidRenderer()
        let options = MermaidRenderOptions(idPrefix: "not valid")
        await #expect(throws: MermaidError.invalidOptions("Invalid ID prefix \"not valid\": use 1 to 64 ASCII letters, digits, - or _, starting with a letter")) {
            try await renderer.render(Self.flowchart, options: options)
        }
        #expect(renderer.cached(Self.flowchart, options: options) == nil)
    }

    @Test func customThemeColorsApplyAndSourceCannotOverrideThem() async throws {
        let renderer = MermaidRenderer()
        let style = MermaidThemeVariables(fontFamily: "Georgia, serif", fontSize: 13, primaryColor: "#123456", primaryBorderColor: "#abcdef")
        let source = """
        %%{init: {"theme": "forest", "themeVariables": {"primaryColor": "#00ff00"}, "fontFamily": "Courier"}}%%
        flowchart LR
          A[Hello] --> B[World]
        """
        let locked = try await renderer.render(source, options: MermaidRenderOptions(theme: .custom(style)))
        #expect(locked.svg.contains("#123456"))
        #expect(locked.svg.contains("#abcdef"))
        #expect(locked.svg.contains("Georgia"))
        #expect(locked.svg.contains("font-size:13px"))
        #expect(!locked.svg.contains("#00ff00") && !locked.svg.contains("#cde498"), "forest and the directive's color are ignored")

        let unlocked = try await renderer.render(source, options: MermaidRenderOptions(theme: .custom(style), lockTheme: false))
        #expect(unlocked.svg.contains("#cde498"), "the source's forest theme applies when unlocked")
        #expect(unlocked.svg != locked.svg)

        // Front matter is locked out as well, also for built-in themes.
        let frontMatter = "---\nconfig:\n  theme: forest\n---\nflowchart LR\n  A[Hello] --> B[World]"
        let plain = try await renderer.render("flowchart LR\n  A[Hello] --> B[World]", options: MermaidRenderOptions(theme: .dark, idPrefix: "p"))
        let ignored = try await renderer.render(frontMatter, options: MermaidRenderOptions(theme: .dark, idPrefix: "p"))
        #expect(ignored.svg == plain.svg)
    }

    @Test func customThemesHaveSeparateCacheEntries() async throws {
        let renderer = MermaidRenderer()
        let red = MermaidRenderOptions(theme: .custom(MermaidThemeVariables(primaryColor: "#aa0000")))
        let blue = MermaidRenderOptions(theme: .custom(MermaidThemeVariables(primaryColor: "#0000aa")))
        let a = try await renderer.render(Self.flowchart, options: red)
        let b = try await renderer.render(Self.flowchart, options: blue)
        #expect(a !== b && a.svg.contains("#aa0000") && b.svg.contains("#0000aa"))
        #expect(try renderer.cached(Self.flowchart, options: red)?.get() === a)
        #expect(try await renderer.render(Self.flowchart, options: blue) === b)
    }

    @Test func unparsableThemeColorIsInvalidOptions() async throws {
        let renderer = MermaidRenderer()
        let options = MermaidRenderOptions(theme: .custom(MermaidThemeVariables(primaryColor: "notacolor")))
        do {
            _ = try await renderer.render(Self.flowchart, options: options)
            Issue.record("expected invalid options")
        } catch MermaidError.invalidOptions(let message) {
            #expect(message.contains("notacolor"))
        }
        #expect(renderer.cached(Self.flowchart, options: options) == nil)
        // The renderer is still usable afterwards.
        _ = try await renderer.render(Self.flowchart)
    }

    @Test func parseErrorsCarryPositionsInTheOriginalSource() async throws {
        let renderer = MermaidRenderer()
        let cases: [(String, Int, Int, String)] = [
            ("sequenceDiagram\n  A->>B: hi\n  foo bar baz", 3, 3, "sequence"),
            ("---\ntitle: Example\n---\n%% comment\nsequenceDiagram\n  A->>B: hi\n  foo bar baz", 7, 3, "sequence"),
            ("%%{init: {\"theme\": \"dark\"}}%%\nsequenceDiagram\n  A->>B: hi\n  foo bar baz", 4, 3, "sequence"),
            ("---\ntitle: x\n---\npie\n \"A\": x", 5, 7, "pie"),
        ]
        for (source, line, column, type) in cases {
            do {
                _ = try await renderer.render(source)
                Issue.record("expected a parse error for \(source)")
            } catch MermaidError.parse(let diagnostic) {
                #expect(diagnostic.line == line, "\(source)")
                #expect(diagnostic.column == column, "\(source)")
                #expect(diagnostic.diagramType == type)
                #expect(!diagnostic.message.isEmpty)
            }
        }
        await #expect(throws: MermaidError.self) { try await renderer.render("zenuml\n  A->B: x") }
    }

    @Test func detectTypeWithoutRendering() async throws {
        let renderer = MermaidRenderer()
        #expect(try await renderer.detectType("flowchart LR\n  A --> B") == MermaidDiagramType(identifier: "flowchart-v2", isSupported: true))
        #expect(try await renderer.detectType("---\ntitle: T\n---\n%% note\nsequenceDiagram\n  A->>B: x") == MermaidDiagramType(identifier: "sequence", isSupported: true))
        #expect(try await renderer.detectType("pie\n  \"A\": 1")?.identifier == "pie")
        #expect(try await renderer.detectType("zenuml\n  A->B: x") == MermaidDiagramType(identifier: "zenuml", isSupported: false))
        #expect(try await renderer.detectType("  \n%% only a comment\n") == nil)
        #expect(renderer.cached("flowchart LR\n  A --> B") == nil, "detection doesn't render")
        await #expect(throws: MermaidError.tooLong) {
            try await renderer.detectType(String(repeating: "a", count: MermaidRenderer.maximumSourceLength + 1))
        }
    }

    @Test func prewarmAndReset() async throws {
        let renderer = MermaidRenderer()
        await renderer.prewarm()
        await renderer.prewarm()
        let first = try await renderer.render(Self.flowchart)
        #expect(renderer.cached(Self.flowchart) != nil)
        renderer.reset()
        #expect(renderer.cached(Self.flowchart) == nil)
        let second = try await renderer.render(Self.flowchart)
        #expect(first !== second && first.svg == second.svg, "a reset renderer starts a new page with identical output")
    }

    @Test func resetDuringARenderLetsItFinish() async throws {
        let renderer = MermaidRenderer()
        async let artwork = renderer.render(Self.sequence)
        await Task.yield()
        renderer.reset()
        #expect(try await artwork.size.width > 0)
        _ = try await renderer.render(Self.flowchart)
    }

    @Test func svgTextLabelsWhenHTMLLabelsAreOff() async throws {
        let renderer = MermaidRenderer()
        let source = "%%{init: {\"htmlLabels\": true, \"flowchart\": {\"htmlLabels\": true}}}%%\n" + Self.flowchart
        let html = try await renderer.render(Self.flowchart)
        let text = try await renderer.render(source, options: MermaidRenderOptions(htmlLabels: false))
        #expect(html.svg.contains("<foreignObject"))
        #expect(!text.svg.contains("<foreignObject"), "the source can't turn HTML labels back on")
        #expect(text.svg.contains("Start") && text.svg.contains("Done"))
        for source in [Self.classes, "stateDiagram-v2\n  [*] --> Idle\n  Idle --> Busy: go", "journey\n  title Day\n  section Work\n    Write: 5: Me"] {
            let artwork = try await renderer.render(source, options: MermaidRenderOptions(htmlLabels: false))
            #expect(!artwork.svg.contains("<foreignObject"), "\(source)")
        }
    }

    @Test func batchRendersInOrderWithPerItemResults() async throws {
        let renderer = MermaidRenderer()
        let cachedFirst = try await renderer.render(Self.flowchart)
        let results = try await renderer.render(batch: [Self.flowchart, "graph TD\n  A -->", Self.sequence, String(repeating: "a", count: MermaidRenderer.maximumSourceLength + 1)])
        #expect(results.count == 4)
        #expect(try results[0].get() === cachedFirst)
        if case .failure(.parse(let diagnostic)) = results[1] { #expect(diagnostic.line != nil) } else { Issue.record("expected a parse error") }
        #expect(try results[2].get().svg.contains("Question"))
        #expect(try results[2].get() === renderer.cached(Self.sequence)?.get())
        if case .failure(.tooLong) = results[3] {} else { Issue.record("expected tooLong") }
        #expect(try await renderer.render(batch: []).isEmpty)
    }

    @Test func artworkRoundTripsThroughCodable() async throws {
        let artwork = try await MermaidRenderer.shared.render(Self.flowchart)
        #expect(artwork.engineVersion == MermaidRenderer.engineVersion)
        let data = try JSONEncoder().encode(artwork)
        let decoded = try JSONDecoder().decode(Artwork.self, from: data)
        #expect(decoded.pdf == artwork.pdf && decoded.svg == artwork.svg && decoded.size == artwork.size)
        #expect(decoded.baseline == artwork.baseline && decoded.engineVersion == artwork.engineVersion)
        #expect(decoded.page != nil)
        let plist = try PropertyListEncoder().encode(artwork)
        #expect(try PropertyListDecoder().decode(Artwork.self, from: plist).svg == artwork.svg)

        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["pdf"] = Data("not a pdf".utf8).base64EncodedString()
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(Artwork.self, from: JSONSerialization.data(withJSONObject: object)) }
    }

    @Test func pngIsTransparentSRGBWithResolutionForItsSize() async throws {
        let artwork = try await MermaidRenderer.shared.render(Self.flowchart)
        let png = try #require(artwork.png(scale: 2))
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]))
        let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        let width = try #require(properties[kCGImagePropertyPixelWidth] as? Int)
        let height = try #require(properties[kCGImagePropertyPixelHeight] as? Int)
        #expect(width == Int((artwork.size.width * 2).rounded(.up)))
        #expect(height == Int((artwork.size.height * 2).rounded(.up)))
        let dpi = try #require(properties[kCGImagePropertyDPIWidth] as? Double)
        #expect(abs(dpi - 144) < 0.5, "72 × scale keeps the size in points")
        #expect(properties[kCGImagePropertyHasAlpha] as? Bool == true)
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let profile = properties[kCGImagePropertyProfileName] as? String
        #expect(image.colorSpace?.name == CGColorSpace.sRGB || profile?.contains("sRGB") == true,
                "color space \(String(describing: image.colorSpace)), profile \(String(describing: profile))")
        // The top-left corner is outside the diagram's shapes and stays transparent.
        let context = try #require(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                             space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: -CGFloat(height) + 1, width: CGFloat(width), height: CGFloat(height)))
        #expect(context.data!.load(fromByteOffset: 3, as: UInt8.self) == 0)
        #expect(artwork.png(scale: 0) == nil && artwork.png(scale: .infinity) == nil && artwork.png(scale: 10_000) == nil)
        let one = try #require(artwork.png(scale: 1))
        #expect(one.count < png.count)
    }
}

/// Prints cold and warm render times when `SWIFT_MERMAID_BENCHMARK` is set.
@MainActor @Suite(.serialized) struct RenderBenchmark {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SWIFT_MERMAID_BENCHMARK"] != nil))
    func measureColdAndWarmRendering() async throws {
        let clock = ContinuousClock()
        let sources = MermaidRendering.diagrams
        var lines: [String] = []
        func milliseconds(_ duration: Duration) -> String {
            String(format: "%.0f ms", Double(duration.components.seconds) * 1000 + Double(duration.components.attoseconds) / 1e15)
        }

        let cold = MermaidRenderer()
        let start = clock.now
        _ = try await cold.render(sources[0])
        lines.append("cold first render (page load + Mermaid evaluation + flowchart): \(milliseconds(start.duration(to: clock.now)))")

        let prewarmed = MermaidRenderer()
        let prewarmStart = clock.now
        await prewarmed.prewarm()
        lines.append("prewarm(): \(milliseconds(prewarmStart.duration(to: clock.now)))")
        let afterPrewarm = clock.now
        _ = try await prewarmed.render(sources[0])
        lines.append("first render after prewarm: \(milliseconds(afterPrewarm.duration(to: clock.now)))")

        var individual: [Duration] = []
        for (index, source) in sources.enumerated() {
            let t = clock.now
            _ = try await prewarmed.render(source, options: MermaidRenderOptions(idPrefix: "bench-\(index)"))
            individual.append(t.duration(to: clock.now))
        }
        let total = individual.reduce(Duration.zero, +)
        lines.append("warm renders of \(sources.count) diagram types: total \(milliseconds(total)), mean \(milliseconds(total / sources.count)), max \(milliseconds(individual.max()!))")

        let batchStart = clock.now
        let results = try await prewarmed.render(batch: sources, options: MermaidRenderOptions(theme: .dark))
        #expect(results.allSatisfy { (try? $0.get()) != nil })
        lines.append("warm batch of \(sources.count) diagrams: \(milliseconds(batchStart.duration(to: clock.now)))")

        let hitStart = clock.now
        for source in sources { _ = try await prewarmed.render(source, options: MermaidRenderOptions(theme: .dark)) }
        lines.append("\(sources.count) cache hits: \(milliseconds(hitStart.duration(to: clock.now)))")

        let artwork = try await prewarmed.render(sources[0])
        let pngStart = clock.now
        _ = artwork.png(scale: 2)
        lines.append("png(scale: 2) of a flowchart: \(milliseconds(pngStart.duration(to: clock.now)))")
        print("SWIFT_MERMAID_BENCHMARK\n" + lines.joined(separator: "\n"))
    }
}
}
