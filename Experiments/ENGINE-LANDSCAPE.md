# Engine landscape and targets

**Status:** working document on the `experiment/svg-to-pdf` branch, 11 December
2026. It records the architecture direction and the engine targets agreed so
far; the binding rules live in
[`Documentation/ENGINE-PACKAGE-CONTRACT.md`](../Documentation/ENGINE-PACKAGE-CONTRACT.md)
once they are adopted there.

## Architecture direction

| Runtime class | Use it when | Packages |
| --- | --- | --- |
| **WebKit** | A JavaScript/TypeScript engine needs a DOM | Swift-Mermaid |
| **JavaScriptCore** | A JavaScript engine runs without a DOM | Swift-KaTeX, Swift-ECharts |
| **Native Rust** | A Rust original, or a stable, performance-critical standard | Swift-Typst; planned: SVG to PDF, Graphviz |
| **Swift** | Swift can do it natively | – |
| *WASI* | Kept as a future option only; not needed by the current portfolio | – |

Strategy:

- **Rust** for what is stable and performance-critical: Rust originals
  (Typst) and mature standards (DOT layout via graphviz-pure, SVG to PDF via
  usvg + krilla). All Rust code should share one XCFramework.
- **The original engine** (JavaScript/TypeScript) for fast-moving engines,
  updated by script: Mermaid, KaTeX, ECharts, and the targets below.
- **Data, not code, as input.** A document supplies a description language or
  JSON, never JavaScript. Engines whose only input is a code API (D3,
  Observable Plot, Bluefish, TanStack Charts) aren't packaged.
- **One PDF path:** engines produce SVG; Rust turns it into vector PDF
  (see [`SVGToPDF`](SVGToPDF/README.md)). WebKit only lays out, it no longer
  draws PDFs.

## Roster (closed)

The portfolio is limited to these engines plus the shared Rust core. New
engines need a strong reason and must pass the data-not-code rule.

| Engine | Domain | Input | Class | Status |
| --- | --- | --- | --- | --- |
| **Mermaid** | Flowcharts, sequence, class and other diagrams | Text DSL | WebKit | Released (Swift-Mermaid) |
| **KaTeX** | TeX mathematics; `mhchem` chemistry as a cheap addition | TeX | JavaScriptCore | Released (Swift-KaTeX) |
| **Typst** | Documents and typesetting | Typst markup | Native Rust | Released (Swift-Typst) |
| **ECharts** | Charts | JSON | JavaScriptCore (SVG), Rust core (PDF) | Released (Swift-ECharts) |
| **Vega-Lite** | Grammar of graphics, maps; D3 underneath | JSON | JavaScriptCore | Target |
| **AntV G2 / G6** | Second chart grammar; graph visualization | JSON options | WebKit | Target |
| **Penrose** (CMU) | Semantic mathematical diagrams | Domain, Substance and Style DSLs | WebKit | Target |
| **PlantUML** | UML, C4, wireframes; enterprise standard | Text DSL | JavaScriptCore or WebKit (TeaVM build), layout by the Rust Graphviz | Target |
| **Graphviz** (DOT) | Graph layout standard | DOT | Native Rust (graphviz-pure) | Target; also a service for PlantUML |
| **SVG to PDF core** | Vector PDF and PNG for every engine | SVG | Native Rust (usvg + krilla, resvg) | Backbone; spike in [`SVGToPDF`](SVGToPDF/README.md) |

Open questions per target:

| Target | Open questions |
| --- | --- |
| Vega-Lite | Vega's SVG renderer without a DOM in JSContext; text measurement bridge; escaping of the SVG |
| AntV G2 / G6 | A data-only input subset; DOM requirement of the SVG renderer |
| Penrose | Does `toSVG` need a DOM? Wasm in WKWebView and in JSContext; fixed seed for deterministic layouts; the Rust optimizer as a native candidate later |
| PlantUML | DOM requirement of the TeaVM build; wiring Graphviz layout to the Rust core; choice of the MIT-licensed variant |
| Graphviz | Conformance against Graphviz C, `unsafe` audit, determinism of force-directed layouts |
| SVG to PDF core | Fonts from CoreText on Apple platforms; the flattener in WKWebView; one XCFramework shared with Swift-Typst |

## Not in the roster

- Small engines, possible later inside existing packages: Pikchr (pikru) and
  svgbob in the Rust core, WaveDrom, nomnoml.
- Plotly, ABC notation (abcjs), Excalidraw, SMILES depiction: reviewed, not
  needed now.
- Bluefish and GoFish (MIT): relational diagramming; code input today.
- Cope and Drag (Brown), Gosling, netlistsvg: domain niches.
- Mermaid in Rust (mmdr, merman): fast, but parity and theming risk.
- D2 and d2-rs; Structurizr, DBML, BPMN.
- D3: reached through Vega-Lite, not packaged on its own.
