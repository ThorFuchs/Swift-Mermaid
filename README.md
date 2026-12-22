# Swift-Mermaid

[![Version](https://img.shields.io/github/v/tag/ThorFuchs/Swift-Mermaid?sort=semver&filter=%21bridge-%2A&label=version)](https://github.com/ThorFuchs/Swift-Mermaid/tags)
[![CI](https://github.com/ThorFuchs/Swift-Mermaid/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/ThorFuchs/Swift-Mermaid/actions/workflows/ci.yml)
[![Swift versions](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FThorFuchs%2FSwift-Mermaid%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/ThorFuchs/Swift-Mermaid)
[![Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FThorFuchs%2FSwift-Mermaid%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/ThorFuchs/Swift-Mermaid)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

[Mermaid](https://mermaid.js.org) diagrams for SwiftUI, rendered by bundled
Mermaid 12.3.0 into **vector PDF and SVG artwork**. Rendering uses a local,
offscreen WebKit view; the SwiftUI view draws the resulting PDF natively.

## Gallery

These examples are rendered with `MermaidView`. Explore them interactively in
the [macOS gallery app](Examples/MermaidGallery/README.md), or open the source
for any diagram below. The [example catalogue](Examples/Catalog/README.md) has
simple, advanced and showcase examples for all 32 diagram types, and 24
variations such as hand-drawn, horizontal and component diagrams.

The gallery and catalogue sources style themselves with `%%{init}%%`
directives, front matter, `classDef` and theme CSS. Swift-Mermaid ignores theme
settings in the source by default, so render them with the theme unlocked:
`MermaidRenderOptions(lockTheme: false)` or `MermaidView(source).themeLocked(false)`.

| | |
| :--- | :--- |
| ![A colorful flowchart from idea to impact](Documentation/Images/Gallery/flowchart.png) | ![A sequence diagram showing a collaboration](Documentation/Images/Gallery/sequence.png) |
| [Flowchart source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/flowchart.mmd) | [Sequence source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/sequence.mmd) |
| ![A class diagram showing stories and their parts](Documentation/Images/Gallery/class.png) | ![A state diagram of the creative process](Documentation/Images/Gallery/state.png) |
| [Class source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/class.mmd) | [State source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/state.mmd) |
| ![An entity relationship diagram of a world of stories](Documentation/Images/Gallery/er.png) | ![A Gantt chart of a creative project](Documentation/Images/Gallery/gantt.png) |
| [Entity relationship source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/er.mmd) | [Gantt source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/gantt.mmd) |
| ![A pastel pie chart showing time for creative activities](Documentation/Images/Gallery/pie.png) | ![A colorful mindmap of a creative life](Documentation/Images/Gallery/mindmap.png) |
| [Pie chart source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/pie.mmd) | [Mindmap source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/mindmap.mmd) |

<details>
<summary>Explore 24 more diagram types</summary>

| | |
| :--- | :--- |
| ![User journey diagram](Documentation/Images/Gallery/journey.png) | ![Quadrant chart diagram](Documentation/Images/Gallery/quadrant.png) |
| [User journey source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/journey.mmd) | [Quadrant chart source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/quadrant.mmd) |
| ![Requirement diagram](Documentation/Images/Gallery/requirement.png) | ![Git graph diagram](Documentation/Images/Gallery/gitgraph.png) |
| [Requirement diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/requirement.mmd) | [Git graph source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/gitgraph.mmd) |
| ![C4 diagram](Documentation/Images/Gallery/c4.png) | ![Timeline diagram](Documentation/Images/Gallery/timeline.png) |
| [C4 diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/c4.mmd) | [Timeline source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/timeline.mmd) |
| ![Sankey diagram](Documentation/Images/Gallery/sankey.png) | ![XY chart diagram](Documentation/Images/Gallery/xychart.png) |
| [Sankey diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/sankey.mmd) | [XY chart source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/xychart.mmd) |
| ![Block diagram](Documentation/Images/Gallery/block.png) | ![Packet diagram](Documentation/Images/Gallery/packet.png) |
| [Block diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/block.mmd) | [Packet diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/packet.mmd) |
| ![Kanban board diagram](Documentation/Images/Gallery/kanban.png) | ![Architecture diagram](Documentation/Images/Gallery/architecture.png) |
| [Kanban board source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/kanban.mmd) | [Architecture diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/architecture.mmd) |
| ![Radar chart diagram](Documentation/Images/Gallery/radar.png) | ![Treemap diagram](Documentation/Images/Gallery/treemap.png) |
| [Radar chart source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/radar.mmd) | [Treemap source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/treemap.mmd) |
| ![Venn diagram](Documentation/Images/Gallery/venn.png) | ![Swimlane diagram](Documentation/Images/Gallery/swimlane.png) |
| [Venn diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/venn.mmd) | [Swimlane diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/swimlane.mmd) |
| ![Event modeling diagram](Documentation/Images/Gallery/eventmodeling.png) | ![Ishikawa diagram](Documentation/Images/Gallery/ishikawa.png) |
| [Event modeling source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/eventmodeling.mmd) | [Ishikawa diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/ishikawa.mmd) |
| ![Wardley map diagram](Documentation/Images/Gallery/wardley.png) | ![Cynefin diagram](Documentation/Images/Gallery/cynefin.png) |
| [Wardley map source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/wardley.mmd) | [Cynefin diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/cynefin.mmd) |
| ![Tree view diagram](Documentation/Images/Gallery/treeview.png) | ![Agent flow diagram](Documentation/Images/Gallery/agentflow.png) |
| [Tree view source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/treeview.mmd) | [Agent flow source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/agentflow.mmd) |
| ![Railroad diagram](Documentation/Images/Gallery/railroad.png) | ![Use case diagram](Documentation/Images/Gallery/usecase.png) |
| [Railroad diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/railroad.mmd) | [Use case diagram source](Examples/MermaidGallery/Sources/GalleryContent/Diagrams/usecase.mmd) |

</details>

## Installation

Add `https://github.com/ThorFuchs/Swift-Mermaid.git` in Xcode and select the
`Mermaid` library, or add it to a Swift package:

```swift
dependencies: [
    .package(url: "https://github.com/ThorFuchs/Swift-Mermaid.git", from: "0.4.2"),
],
targets: [
    .target(name: "YourTarget", dependencies: [
        .product(name: "Mermaid", package: "Swift-Mermaid"),
    ]),
]
```

## Usage

```swift
import Mermaid

MermaidView("""
graph TD
  A[Start] --> B{Ok?}
  B -->|yes| C[Done]
""")

// In an async, main-actor context:
let artwork = try await MermaidRenderer.shared.render(source, dark: true)
artwork.pdf   // one-page vector PDF, for export or printing
artwork.svg   // SVG markup from the same render
artwork.size  // natural size in points
try artwork.png(scale: 2)  // transparent sRGB PNG that keeps the size in points
```

For an editor, pass either the current `String` or a binding. The view
updates as the source changes. You can also inject a renderer, select a
built-in theme, and allow the diagram to grow beyond its natural size:

```swift
import Mermaid
import SwiftUI

struct DiagramEditor: View {
    @State private var source = "graph LR\n  A --> B"
    @State private var renderer = MermaidRenderer()
    @State private var svg: String?

    var body: some View {
        VStack {
            TextField("Source", text: $source)
            MermaidView($source, renderer: renderer, theme: .forest)
                .resizable()
                .onRender { result in svg = try? result.get().svg }
                .frame(maxWidth: 600, maxHeight: 400)
        }
    }
}
```

A binding is read-only from the view's perspective. Use the same renderer for
multiple views to share its WebKit host and cache, or rely on the default shared
renderer. The built-in themes are `.default`, `.dark`, `.forest`, and
`.neutral`; omit `theme` to follow the SwiftUI color scheme.
`onRender` gives the app the artwork or error for its own export interface;
it is also called for cached results, but not for cancelled renders.

The shared renderer serializes requests and caches successful renders and
parse errors by the exact UTF-8 bytes of the source and all render options.
You can also create a separate `MermaidRenderer` with its own host and cache,
but keep it for the life of the app or document: starting WebKit costs far more
than rendering a diagram. Call `prewarm()` early to pay that cost before the
first diagram, and `reset()` under memory pressure. Renderer APIs are
main-actor isolated. `render` throws `MermaidError` for invalid input, invalid
options or engine failures, and `CancellationError` if the task is cancelled.
A parse error carries a `MermaidDiagnostic` with Mermaid's message and, when
Mermaid reports one, the line and column in your source; `detectType(_:)`
names a diagram's type, or an unsupported one such as `zenuml`, without
rendering it.

### Styling, IDs and reproducible output

Pass `MermaidRenderOptions` for full control:

```swift
var style = MermaidThemeVariables()
style.primaryColor = "#e8f0fe"
style.primaryBorderColor = "#1f6feb"
style.lineColor = "#57606a"
style.fontFamily = "Georgia, serif"

var options = MermaidRenderOptions(theme: .custom(style))
options.idPrefix = "figure-3"   // unique per diagram inlined in one HTML page
options.htmlLabels = false      // SVG text labels for usvg/Typst and EPUB readers
let artwork = try await MermaidRenderer.shared.render(source, options: options)
```

- **Deterministic output.** The same source and options produce byte-identical
  SVG for a given `MermaidRenderer.engineVersion` on the same OS. The root SVG
  ID is the prefix and every other ID is `<prefix>-<n>`; without a prefix, one
  is derived from a digest of the input.
- **App-defined style.** `MermaidTheme.custom(_:)` maps colors and fonts to
  Mermaid's `base` theme; `.dark` and the other built-in themes remain
  available as presets. `lockTheme` (default `true`) stops front matter and
  `%%{init}%%` directives from changing the theme, theme CSS or fonts.
  `MermaidView` follows the same default; use `.themeLocked(false)` for
  diagrams that style themselves.
- **Persistence.** `Artwork` is `Codable` and records its `engineVersion`.
  Pass an `ArtworkStore` to `MermaidRenderer(store:)` to share artwork across
  renderers and launches; `MermaidRenderer.artworkKey(_:options:)` returns the
  key, whose `digest` suits a file name.
- **Batches.** `render(batch:)` renders several `MermaidRenderer.Request`s in
  one turn of the renderer and returns a result per diagram.
- **Environment.** `.mermaidRenderer(_:)` on an ancestor view sets the renderer
  for every `MermaidView` below it.

By default, `MermaidView` follows the light or dark appearance and scales down
to fit without scaling beyond the natural size. It offers **Show Source** and **Copy Source**
in its context menu. VoiceOver reads the diagram source. A rejected diagram
shows its source and a reason. The gallery exercises 32 diagram types with the bundled Mermaid version;
individual features and other syntax are not exhaustively tested. Some diagram
types are experimental or beta in Mermaid. External plugins such as ZenUML are
not bundled. Bugs in the bundled Mermaid version that affect rendering, with
their workarounds, are listed in
[Known upstream issues](Documentation/KNOWN-UPSTREAM-ISSUES.md).
SVG export is Mermaid output, not a general-purpose sanitized HTML fragment;
apply appropriate policies before embedding it in another context.
Artwork has a transparent background. Dark-theme artwork is intended for a
dark background; light lines and text can be difficult to see on a white PDF
viewer or printed page. Choose the light theme when exporting for white paper.

## Performance

Release build on the GitHub Actions `xcode-27` macOS runner (Xcode 27.2), measured
by `SWIFT_MERMAID_BENCHMARK=1 swift test -c release --filter RenderBenchmark`
(CI run of 2026-12-10; absolute times vary with hardware and load):

| Step | Time |
| --- | --- |
| First render on a new renderer (WebKit start, page load, Mermaid evaluation, flowchart) | 2,275 ms |
| `prewarm()` on a new renderer | 664 ms |
| First render after `prewarm()` | 82 ms |
| Warm render, 8 common diagram types | mean 77 ms, max 113 ms (614 ms total) |
| `render(batch:)` of the same 8 diagrams, warm | 367 ms |
| 8 cache hits | < 1 ms |
| `png(scale: 2)` of a flowchart | 9 ms |

Keep one renderer and prewarm it; the start-up cost dominates everything else.

## Requirements

- Swift 6.4 tools and Xcode 27.2 or newer.
- macOS 15, iOS 18 or visionOS 2. Runtime tests have been run on macOS and the iOS simulator; the visionOS
  simulator build has been checked, but runtime tests are pending. Check CI
  for the current result.
- SwiftUI and WebKit are required; Linux and tvOS are not supported.

## Security and limits

Diagram text is passed as data, Mermaid uses strict security mode, and the
local page uses a restrictive content policy and blocks HTTP/HTTPS loads.
Sources are limited to 50,000 Swift characters. Queue and WebKit operations
have separate deadlines, rather than one end-to-end deadline. See the
[security model](Documentation/SECURITY-MODEL.md) for details and limitations;
report vulnerabilities using [SECURITY.md](SECURITY.md).

## Related projects

Swift-Mermaid is one engine of the Swift diagram family.
[Swift-Diagrams](https://github.com/ThorFuchs/Swift-Diagrams) puts it and the
other engines behind one API, and
[Swift-Diagram-Gallery](https://github.com/ThorFuchs/Swift-Diagram-Gallery)
shows them side by side. It and the other engines follow the same [engine
package contract](Documentation/ENGINE-PACKAGE-CONTRACT.md).

| Package | What it is |
| --- | --- |
| [Swift-Diagrams](https://github.com/ThorFuchs/Swift-Diagrams) | One API for every engine below: a registry that finds the engine by fence or file extension, shared request, artwork and error types, and the adapters. Apps that show more than one kind of diagram depend on this. |
| [Swift-PlantUML](https://github.com/ThorFuchs/Swift-PlantUML) | PlantUML diagrams, drawn by PlantUML's JavaScript build in JavaScriptCore with Graphviz from Swift-GraphViz. |
| [Swift-GraphViz](https://github.com/ThorFuchs/Swift-GraphViz) | DOT graphs with all eight Graphviz layout engines, from a Rust port of Graphviz linked into the app. |
| [Swift-Vega-Lite](https://github.com/ThorFuchs/Swift-Vega-Lite) | Vega-Lite charts from JSON, drawn in JavaScriptCore. |
| [Swift-ECharts](https://github.com/ThorFuchs/Swift-ECharts) | Apache ECharts charts from JSON, drawn in JavaScriptCore. |
| [Swift-AntV](https://github.com/ThorFuchs/Swift-AntV) | AntV G2 charts from JSON, drawn in JavaScriptCore. |
| [Swift-VectorKit](https://github.com/ThorFuchs/Swift-VectorKit) | SVG to vector PDF and PNG without WebKit; the shared rendering core of the engines. |
| [Swift-Diagram-Gallery](https://github.com/ThorFuchs/Swift-Diagram-Gallery) | A macOS demo app with every engine's examples side by side and a playground. |

Beyond diagrams:

| Package | Relationship |
| --- | --- |
| [Swift-KaTeX](https://github.com/ThorFuchs/Swift-KaTeX) | TeX mathematics for SwiftUI with the same design: bundled KaTeX in offscreen WebKit, producing vector PDF artwork. |
| [Swift-GFM](https://github.com/ThorFuchs/Swift-GFM) | GitHub Flavored Markdown parsing with typed ASTs and source positions; a host can find `mermaid` code fences there and render them here. |
| [Swift-MD](https://github.com/ThorFuchs/Swift-MD) | A Swift Markdown compiler with HTML and document export. |
| [Swift-Typst](https://github.com/ThorFuchs/Swift-Typst) | Embedded Typst for PDF generation. Typst draws SVG with usvg, so render diagrams for it with `htmlLabels: false`, or use PNG artwork. |
| [Swift-Highlight](https://github.com/ThorFuchs/Swift-Highlight) | Native syntax highlighting for the code blocks next to your diagrams. |

## Documentation

The DocC API reference and guides are published on the
[Swift Package Index](https://swiftpackageindex.com/ThorFuchs/Swift-Mermaid).
In Xcode, select **Product > Build Documentation** to browse them locally. To validate and build a documentation archive locally,
run `Scripts/build-docc.sh`; the archive is written to `.build/Mermaid.doccarchive`.
The catalog includes syntax guides for the diagram types in the gallery,
with links to the complete documentation for the bundled Mermaid version.

## Contributing and support

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before
opening a pull request, ask questions and report bugs in
[GitHub Issues](https://github.com/ThorFuchs/Swift-Mermaid/issues) as described
in [SUPPORT.md](SUPPORT.md), and report vulnerabilities privately as described
in [SECURITY.md](SECURITY.md). Everyone taking part follows the
[Code of Conduct](CODE_OF_CONDUCT.md).

## Development and releases

See [CONTRIBUTING.md](CONTRIBUTING.md), [testing](Documentation/TESTING.md),
[RELEASING.md](RELEASING.md), and [CHANGELOG.md](CHANGELOG.md). To update the
bundled engine, run `Scripts/update-upstream.sh <exact-version>` and follow the
release checklist. The script pins Mermaid in an npm lockfile
(`Scripts/upstream`), verifies npm's integrity, regenerates the licence
inventory and reports the upstream publication date; the maintainer checks the
two-week waiting period manually.

## License

Swift-Mermaid is licensed under [Apache-2.0](LICENSE). The bundled Mermaid is
MIT-licensed; see [Licenses/Mermaid-LICENSE](Licenses/Mermaid-LICENSE) and
[NOTICE](NOTICE). `mermaid.min.js` also contains 75 third-party components,
among them DOMPurify, d3, dagre-d3-es, cytoscape, KaTeX, dayjs, lodash-es,
khroma, roughjs, Langium and elkjs. [Licenses/THIRD-PARTY.md](Licenses/THIRD-PARTY.md)
lists every one with its bundled version and licence text
([machine-readable](Licenses/third-party.json)). Apps that ship Swift-Mermaid
must reproduce these notices, for example in an acknowledgements screen.
