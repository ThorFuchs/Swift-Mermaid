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

## Targets

| Engine | Why | Input | Expected class | Open questions |
| --- | --- | --- | --- | --- |
| **Vega-Lite** | The standard declarative grammar of graphics; complements ECharts; brings D3's scales, layouts and projections | JSON | JavaScriptCore (vl-convert renders without a browser) | Vega's SVG renderer without a DOM in JSContext; text measurement bridge; escaping of the SVG |
| **Penrose** (CMU) | Semantic diagrams for mathematics: Domain, Substance and Style languages, layout by optimization | Text DSLs | WebKit (optimizer is Rust compiled to Wasm) | Does `toSVG` need a DOM? Wasm in WKWebView and in JSContext; fixed seed for deterministic layouts; the Rust optimizer as a native candidate later |
| **Graphviz** (DOT) | Graph layout standard, performance | DOT | Native Rust (graphviz-pure) | Conformance against Graphviz C, `unsafe` audit, determinism of force-directed layouts |
| **AntV G2 / G6** | Second chart grammar; graph visualization | JS options | WebKit (AntV's SVG renderer needs a DOM) | Data-only input subset |

## Watch list

- Bluefish and GoFish (MIT): relational diagramming; code input today.
- Cope and Drag (Brown): constraint specs for formal-methods diagrams; niche.
- Mermaid in Rust (mmdr, merman): fast, but parity and theming risk.
- d2-rs: Rust port of D2; D2 itself isn't a target for now.
- D3: reached through Vega-Lite, not packaged on its own.
