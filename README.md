# Swift-Mermaid

[![Release](https://img.shields.io/github/v/release/ThorFuchs/Swift-Mermaid)](https://github.com/ThorFuchs/Swift-Mermaid/releases/latest)
[![CI](https://github.com/ThorFuchs/Swift-Mermaid/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/ThorFuchs/Swift-Mermaid/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

[Mermaid](https://mermaid.js.org) diagrams for SwiftUI, rendered by bundled
Mermaid 12.3.0 into **vector PDF and SVG artwork**. Rendering uses a local,
offscreen WebKit view; the SwiftUI view draws the resulting PDF natively.

## Gallery

These examples are rendered with `MermaidView`. Explore them interactively in
the [macOS gallery app](Examples/MermaidGallery/README.md), or open the source
for any diagram below.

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
    .package(url: "https://github.com/ThorFuchs/Swift-Mermaid.git", from: "0.1.5"),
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
parse errors by source and appearance. You can also create a separate
`MermaidRenderer` with its own host and cache. Renderer APIs are main-actor
isolated. `render` throws `MermaidError` for invalid input or engine failures,
and `CancellationError` if the task is cancelled.

By default, `MermaidView` follows the light or dark appearance and scales down
to fit without scaling beyond the natural size. It offers **Show Source** and **Copy Source**
in its context menu. VoiceOver reads the diagram source. A rejected diagram
shows its source and a reason. The gallery exercises 32 diagram types with the bundled Mermaid version;
individual features and other syntax are not exhaustively tested. Some diagram
types are experimental or beta in Mermaid. External plugins such as ZenUML are
not bundled.
SVG export is Mermaid output, not a general-purpose sanitized HTML fragment;
apply appropriate policies before embedding it in another context.
Artwork has a transparent background. Dark-theme artwork is intended for a
dark background; light lines and text can be difficult to see on a white PDF
viewer or printed page. Choose the light theme when exporting for white paper.

## Requirements

- Swift 6.4 tools and Xcode 27.2 or newer.
- macOS 14, iOS 17 or visionOS 1. Runtime tests have been run on macOS and the iOS simulator; the visionOS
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

## HTML compilation and native artwork

[Swift-MD](https://github.com/ThorFuchs/Swift-MD) provides an opt-in adapter for `mermaid` code fences.
Its Pele renderer runs through JavaScriptCore on Apple platforms or an explicitly configured local Node process on Linux, and emits validated SVG into HTML;
Swift-Mermaid uses Mermaid 12.3.0 in WebKit and produces PDF artwork. Eight
basic diagram examples are exercised by both projects, but their supported
syntax, rendering and error behavior can differ. Swift-MD disables links and
images, fixes its Gantt clock and limits source to 16,384 UTF-8 bytes; see its
[adapter documentation](https://github.com/ThorFuchs/Swift-MD/blob/main/Adapters/SwiftMDBlocks/README.md)
for its current security and resource limits.

## Documentation

In Xcode, select **Product > Build Documentation** to browse the DocC API
reference and guides. To validate and build a documentation archive locally,
run `Scripts/build-docc.sh`; the archive is written to `.build/Mermaid.doccarchive`.
The catalog includes syntax guides for the diagram types in the gallery,
with links to the complete documentation for the bundled Mermaid version.

## Development and releases

See [CONTRIBUTING.md](CONTRIBUTING.md), [testing](Documentation/TESTING.md),
[RELEASING.md](RELEASING.md), and [CHANGELOG.md](CHANGELOG.md). To update the
bundled engine, run `Scripts/update-upstream.sh <exact-version>` and follow the
release checklist. The script verifies npm's integrity and reports the upstream
publication date; the maintainer checks the two-week waiting period manually.

## License

Swift-Mermaid is licensed under [Apache-2.0](LICENSE). The bundled Mermaid is
MIT-licensed; see [Licenses/Mermaid-LICENSE](Licenses/Mermaid-LICENSE) and
[NOTICE](NOTICE). The bundled JavaScript retains upstream third-party license
notices.

## Related projects

Independent public libraries in the Swift document and publishing ecosystem. The links describe related capabilities, not mandatory package dependencies.

| Project | Focus |
| --- | --- |
| [Swift-GFM](https://github.com/ThorFuchs/Swift-GFM) | GFM parsing, typed Markdown ASTs, source positions and rendering. |
| [Swift-MD](https://github.com/ThorFuchs/Swift-MD) | Markdown-to-HTML compilation and document export adapters. |
| [Swift-MD-Adapters](https://github.com/ThorFuchs/Swift-MD-Adapters) | Generated SwiftPM distribution of SwiftMD adapters. |
| [Swift-HTML](https://github.com/ThorFuchs/Swift-HTML) | HTML parsing, querying and DOM transformation. |
| [Swift-Highlight](https://github.com/ThorFuchs/Swift-Highlight) | Source-code tokenization, HTML and native text highlighting. |
| [Swift-KaTeX](https://github.com/ThorFuchs/Swift-KaTeX) | TeX formula rendering and SwiftUI vector PDF artwork. |
| [Swift-Math-Engine](https://github.com/ThorFuchs/Swift-Math-Engine) | Native mathematical notation, layout and export engine (in development). |
| [Swift-Typst](https://github.com/ThorFuchs/Swift-Typst) | Embedded Typst compilation and PDF generation. |
| [SwiftUI-SpeechWaveform](https://github.com/ThorFuchs/SwiftUI-SpeechWaveform) | Native SwiftUI waveform for read-aloud and audio playback. |
