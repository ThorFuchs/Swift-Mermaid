# Engine landscape and roster

**Status:** 13 December 2026. The roster below is closed: new engines need a
strong reason and must pass the data-not-code rule. The binding rules for every
package are in [ENGINE-PACKAGE-CONTRACT.md](ENGINE-PACKAGE-CONTRACT.md). This
document started on the `experiment/svg-to-pdf` branch (11 December), where the
SVG-to-PDF experiment that led to Swift-VectorKit also lives.

## Strategy

- **Rust** for what is stable and performance-critical: Rust originals (Typst)
  and mature standards (DOT layout with graphviz-pure, SVG to PDF with usvg and
  krilla). Each Rust bridge is a prelinked XCFramework that exports only its C
  API, so several share an app without a combined framework.
- **The original engine** (JavaScript or TypeScript) for fast-moving engines,
  updated by script and adopted two weeks after release.
- **Data, not code.** A document supplies a description language or JSON,
  never JavaScript.
- **One PDF path.** Engines produce SVG; Swift-VectorKit turns it into vector
  PDF and PNG. WebKit draws PDF only where VectorKit isn't available (visionOS)
  or the engine's output needs a browser (Mermaid and KaTeX, for now).
- **One platform floor:** macOS 15 and iOS 18, and visionOS 2 where supported.

## Roster

| Engine | Package | Input | Host | PDF | State |
| --- | --- | --- | --- | --- | --- |
| Mermaid | Swift-Mermaid | Text DSL | WebKit | WebKit | Released 0.3.0 |
| KaTeX | Swift-KaTeX | TeX | JavaScriptCore, WebKit for artwork | WebKit | Released 0.6.0 |
| Typst | Swift-Typst | Typst markup | Native Rust | Typst | Released 1.2.0 |
| ECharts | Swift-ECharts | JSON | JavaScriptCore | VectorKit | Released 0.1.0; VectorKit PDF on main |
| Vega-Lite | Swift-Vega-Lite | JSON | JavaScriptCore | VectorKit | Built; release pending |
| Graphviz (DOT) | Swift-GraphViz | DOT | Native Rust (graphviz-pure) | VectorKit | Built; bridge release pending |
| PlantUML | Swift-PlantUML | Text DSL | JavaScriptCore with a DOM prelude; Graphviz from Swift-GraphViz | VectorKit | Built; waits for Swift-GraphViz 0.1.0 |
| AntV G2 (G6 next) | Swift-AntV | JSON | JavaScriptCore with a DOM prelude | VectorKit | G2 built; G6 next |
| SVG to PDF core | Swift-VectorKit | SVG | Native Rust (usvg, krilla, resvg) | – | Released 0.1.0 |
| Penrose | Swift-Penrose | Domain, Substance, Style DSLs | – | – | Parked: slow upstream, needs WebKit and runtime WebAssembly |

## Open work

| Package | Next step |
| --- | --- |
| Swift-Mermaid, Swift-KaTeX | Move the PDF to VectorKit: flatten the laid-out page with VectorKit's `SVGFlattener` in WebKit, draw with VectorKit (spike first) |
| Swift-AntV | G6 on the same runtime (spike first) |
| Swift-PlantUML | A bundled standard-library subset (C4) with its licences, if needed |
| All | visionOS for the Rust bridges, once Rust ships a standard library for it |

## Not in the roster

- Small engines, possible later inside existing packages: Pikchr (pikru) and
  svgbob in Rust, WaveDrom, nomnoml.
- Infographic and GPT-Vis from AntV: 0.x or fast-moving; Infographic loads
  icons and fonts from the network.
- Plotly, ABC notation (abcjs), Excalidraw, SMILES depiction: reviewed, not
  needed now.
- Bluefish and GoFish: relational diagramming with code input.
- Cope and Drag, Gosling, netlistsvg: domain niches.
- Mermaid in Rust (mmdr, merman): fast, but parity and theming risk.
- D2 and d2-rs; Structurizr, DBML, BPMN.
- D3: reached through Vega-Lite, not packaged on its own.
