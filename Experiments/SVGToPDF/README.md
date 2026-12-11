# Experiment: SVG to PDF without WebKit

**Status:** spike, not part of the package. Measured on 11 December 2026 in a
Linux container (Chromium via Playwright, Rust 1.97, Mermaid as bundled in
Swift-Mermaid 0.3.0). Nothing here has run on Apple platforms yet.

## Question

Can engine packages produce vector PDF from their SVG in Rust, without an
offscreen WebKit view? Mermaid is the hard case: by default it draws labels as
HTML inside `<foreignObject>`, which static SVG renderers don't support.

## Approach

1. Render each diagram of a corpus in Chromium (`harness.mjs`, `corpus.mjs`).
2. **Flatten** the SVG in the page (`flattenSVG()` in `harness.mjs`):
   - Replace every `foreignObject` with one `<text>` per line the browser laid
     out, at the measured baseline, with font, colour and decoration, and
     `<rect>`s for label backgrounds. Each text gets the browser's width as
     `textLength`, so a renderer with different font matching still fits the
     box.
   - Write every computed style as a presentation attribute and drop `<style>`,
     so the SVG no longer depends on a CSS engine.
   - Optionally (`VECTOR_SHADOWS=1`) replace CSS `drop-shadow()` filters with
     an offset, translucent copy of the shape, because PDF writers rasterize
     filters.
3. Convert with `Tool/` (usvg 0.47 + krilla 0.8 + krilla-svg 0.8) to PDF, and
   with resvg to PNG.
4. Rasterize the PDF with `pdftoppm` and compare it pixel by pixel with the
   Chromium screenshot of the original SVG (`compare.py`).

The 12 Swift-ECharts sample charts (`echarts-svgs.js`) go through steps 3–4
unchanged.

## Results

Difference = share of content pixels that differ by more than 64 in any
channel; a few percent is antialiasing and font hinting. Full tables are in
`Results/fidelity.txt`, timings in `Results/timings.csv`, and a visual
comparison in `Results/comparisons/overview.png`.

| Input | Difference to the Chromium original | Time |
| --- | --- | --- |
| Mermaid with `foreignObject`, straight to usvg | unusable: parse errors (`<br>`) or missing labels | – |
| Mermaid flattened, rendered in Chromium | 0.0–0.2 % (flattening is lossless) | 2–11 ms per diagram |
| Mermaid flattened, as PDF | 2.3–10.3 % | PDF median 0.8 ms |
| Swift-ECharts samples, as PDF | 0–9.4 % | below 1 ms |
| Mermaid with `htmlLabels: false` | 12–60 %, different layout | – |

- PDFs are vector: text is embedded, subset and searchable; no raster images
  with vector shadows. Median 8 KB, largest 50 KB.
- Without vector shadows, krilla rasterizes Mermaid's CSS drop shadows at
  `filter_scale` 4: up to 1.4 s and 167 KB for one flowchart.
- The tool uses 91 crates and no `-sys` crate (pure Rust); the stripped
  binary, including the resvg rasterizer, is 6.3 MB.
- `htmlLabels: false` is not a substitute: Mermaid lays the diagram out
  differently.

Pitfalls found while building the flattener, all handled in `flattenSVG()`:
read every computed style before removing classes (descendant selectors stop
matching); set the generated text's style inline (Mermaid's `<style>` beats
presentation attributes); start a line at its first visible character
(renderers drop leading spaces); collect text decoration from ancestors.

## Open questions before building it

1. **Fonts on Apple platforms.** Here usvg's `fontdb` read the Linux system
   fonts. On iOS and macOS, krilla needs font data from CoreText (font URL or
   tables); this is the main risk.
2. **WebKit instead of Chromium.** The flattener uses only standard APIs
   (`Range.getClientRects`, `getComputedStyle`, canvas font metrics) but has
   to be verified in `WKWebView`.
3. **Remaining filters.** The timeline uses `brightness(1.2)`, still
   rasterized (55 ms); it can be folded into the fill colour like the shadows.
4. **One Rust core.** Several Rust static libraries in one app can clash on
   Rust's standard library symbols; the SVG bridge should share one
   XCFramework with Swift-Typst, which already contains krilla.

## Reproduce

Requires Node with Playwright and Chromium, Rust, Poppler (`pdftoppm`), and
Python with Pillow and NumPy. From this directory:

```sh
cargo build --release --manifest-path Tool/Cargo.toml
node echarts-svgs.js ../../../Swift-ECharts echarts            # optional
VECTOR_SHADOWS=1 node harness.mjs ../../Sources/Mermaid/Resources/mermaid/mermaid.min.js out echarts
Tool/target/release/svgpdf-tool out rust 2 > timings.csv
for f in rust/*.pdf; do pdftoppm -r 144 -png -singlefile "$f" "${f%.pdf}.pdf"; done
python3 compare.py "$PWD" out rust
```

Set `PLAYWRIGHT_MODULE` to Playwright's `index.js` when it is installed
globally. Generated directories (`out`, `rust`, `echarts`, `Tool/target`) are
ignored.
