# Changelog

## 0.5.1 (2026-12-28)

- The notebook look hatches areas in dark themes too. Before, any light label kept every area plain.
- Areas side by side, such as the slices of a pie, are all hatched or all plain.
  Before, light slices stayed plain among hatched ones. Needs Swift-DiagramKit 0.3.6.

## 0.5.0 (2026-12-26)

- `MermaidRenderOptions.look = .notebook` draws diagrams of every type as in a notebook: wavering lines
  and hatched areas on the same layout, with text in the system's handwriting
  font, Noteworthy, unless a custom theme names another font. The lines come from
  rough.js in Swift-DiagramKit (`WebNotebook`). The default, `.normal`, draws
  as before.
- Gantt and other charts that fill the page are always laid out 1200 points wide.
  Before, they grew wider after a wide diagram was drawn by the same renderer.
  The output revision is 4, so stored artwork is drawn again.

## 0.4.3 (2026-12-22)

### Added

- The example catalogue grows from 96 to 120 diagrams. After its three tiers a
  type can list variations, entries without a `tier` key; 24 of them cover
  further syntax and looks of the Mermaid documentation, all original.

### Fixed

- Labels in the SVG no longer lose their last letters when the reader's font is
  wider than the one they were measured with, for example without SF Pro. The
  HTML labels' `foreignObject` elements now have `overflow="visible"`, so a wide
  label reaches slightly past its box. The output revision is 3, so stored
  artwork is drawn again.

## 0.4.2 (2026-12-19)

- The package depends on
  [Swift-DiagramKit](https://github.com/ThorFuchs/Swift-DiagramKit) 0.2 or
  later and links its `DiagramKitWeb` product, the shared browser layer of the
  engine portfolio. Rendering and the public API are unchanged.

## 0.4.1 (2026-12-14)

### Added

- An example catalogue in `Examples/Catalog`: 96 original examples, a simple,
  an advanced and a showcase example for each of the 32 diagram types of the
  bundled Mermaid, listed in `catalog.json`. Tests check the manifest and
  render every example on macOS. Swift-Diagram-Gallery copies the catalogue at
  build time.
- [Known upstream issues](Documentation/KNOWN-UPSTREAM-ISSUES.md): bugs in the
  bundled Mermaid 12.3.0 that affect rendering, with reproductions and
  workarounds.

### Changed

- The README and the styling guide say that the gallery and catalogue sources
  style themselves and need `lockTheme: false` or `.themeLocked(false)`.

### Fixed

- On Apple platforms, text with an empty line no longer fails with "svg
  element not in render tree": event modeling frames with inline data
  (`{ ... }`) and sequence messages or other measured labels with two `<br/>`
  in a row. Mermaid 12.3.0 measures an empty line as a zero-width space, which
  WebKit measures as 0×0; the page script now gives such a line one line's
  height. See [known upstream issues](Documentation/KNOWN-UPSTREAM-ISSUES.md).

## 0.4.0 (2026-12-13)

### Breaking changes

- The package now requires macOS 15, iOS 18 and visionOS 2 or later, the
  platform floor shared by every package in the engine portfolio.

## 0.3.0 (2026-12-11)

Aligns Swift-Mermaid with Swift-KaTeX under a shared
[engine package contract](Documentation/ENGINE-PACKAGE-CONTRACT.md).

### Breaking changes

- `Artwork.png(scale:)` now throws instead of returning an optional:
  `MermaidError.invalidOptions` for a scale that isn't finite and positive or
  an image over `Artwork.maximumPixelCount` (64,000,000 pixels), and
  `MermaidError.engine` if drawing or encoding fails. Write `try artwork.png(scale: 2)`.
- `render(batch: [])` with an empty array literal is ambiguous now that a
  `Request` overload exists; write `[MermaidRenderer.Request]()`.

### Added

- `ArtworkStore`, `MemoryArtworkStore` and `ArtworkKey`, with
  `MermaidRenderer(store:)`, the settable `store` and
  `MermaidRenderer.artworkKey(_:options:)`. The renderer asks the store before
  drawing and saves what it draws, so artwork can be shared across renderers
  and persisted across launches.
- `MermaidRenderer.Request` and `render(batch:)` for requests with their own
  options. `render(batch:options:)` remains as a shorthand.
- `MermaidDiagnostic.utf16Offset`. Columns now count UTF-16 code units, so
  positions are exact for characters outside the Basic Multilingual Plane and
  for CRLF line ends.
- `Artwork.init(pdf:svg:size:engineVersion:)` and `Artwork.maximumPixelCount`.
- `.mermaidRenderer(_:)` sets the renderer for every `MermaidView` in a view
  hierarchy.
- `Documentation/ENGINE-PACKAGE-CONTRACT.md`, shared with Swift-KaTeX, and a
  test that keeps `WebRenderHost.swift` identical to the shared host.

### Changed

- A render that times out is tried once more on a fresh page before it fails.
- `MermaidRenderer.contentKey(for:options:)` is deprecated; use
  `artworkKey(_:options:)` and its `digest`.
- Output is unchanged: `engineVersion` stays `mermaid-12.3.0+swift-mermaid.2`.

## 0.2.0 (2026-12-11)

### Breaking changes

- `MermaidError.parse` now carries a `MermaidDiagnostic` instead of a `String`.
  Read the text from `diagnostic.message` (or `diagnostic.description`, which
  adds the position). `MermaidDiagnostic` is `ExpressibleByStringLiteral`, so
  `MermaidError.parse("…")` literals still compile.
- `MermaidError` has a new case, `invalidOptions(String)`, and `MermaidTheme` a
  new case, `custom(MermaidThemeVariables)`. Exhaustive `switch` statements over
  either enum need a new branch.
- Theme settings in diagram source are ignored by default: `lockTheme` is `true`,
  so front matter and `%%{init}%%` directives can no longer change `theme`,
  `themeVariables`, `themeCSS`, `fontFamily`, `darkMode` or `look`. Pass
  `MermaidRenderOptions(lockTheme: false)` or use `MermaidView.themeLocked(false)`
  to restore the previous behavior.
- SVG IDs changed. The root ID was `swift-mermaid-<counter>`; it is now the
  caller's `idPrefix`, or `mermaid-<16 hex digits>` derived from the input, and
  every other ID is `<prefix>-<n>` in document order.

### Added

- Deterministic output: identical source and options produce byte-identical SVG.
  Mermaid's page-global counters and random values no longer leak into the output.
- `MermaidRenderOptions` with `theme`, `idPrefix` (1–64 of `[A-Za-z0-9_-]`,
  starting with a letter), `lockTheme` and `htmlLabels`, and
  `MermaidRenderer.render(_:options:)` and `cached(_:options:)`.
- `MermaidTheme.custom(MermaidThemeVariables)` for app-defined colors and fonts
  on Mermaid's `base` theme. The theme is part of the cache key.
- `htmlLabels: false` renders labels as SVG text for consumers without
  `foreignObject` support (usvg/Typst, EPUB readers); the source can't turn HTML
  labels back on. Event modeling diagrams still use HTML labels.
- `MermaidDiagnostic` with `message`, 1-based `line` and `column` mapped back to
  the original source (including front matter, directives and comments), and
  `diagramType`.
- `MermaidRenderer.detectType(_:)` and `MermaidDiagramType`.
- `MermaidRenderer.prewarm()` and `reset()`.
- `MermaidRenderer.render(batch:options:)`.
- `Artwork` is `Codable` (PDF, SVG, size, engine version) and has
  `engineVersion` and `png(scale:)`; `MermaidRenderer.engineVersion` and
  `contentKey(for:options:)` support persistent caches.
- `MermaidView.themeLocked(_:)` and `htmlLabels(_:)`.
- `Licenses/THIRD-PARTY.md` and `Licenses/third-party.json`: every component
  bundled in `mermaid.min.js` (76 including Mermaid) with its version and
  licence text, generated by `Scripts/update-upstream.sh` from an npm lockfile
  and the package's source map.
- A release-build benchmark (`SWIFT_MERMAID_BENCHMARK=1`) that CI runs.

### Changed

- The in-memory cache is keyed by the source's UTF-8 bytes and all options.
- `Scripts/update-upstream.sh` pins Mermaid in `Scripts/upstream/package-lock.json`
  and installs it with `npm ci`; `--notices` regenerates only the notices.
- The gallery opts out of the theme lock because its examples style themselves.
- `script/build_and_run.sh` moved to `Scripts/build-and-run-gallery.sh`.
- Continue bundling Mermaid 12.3.0.

### Project

- Adopt the Contributor Covenant 2.1 as the Code of Conduct.
- Add `CITATION.cff`, `CODEOWNERS`, `.editorconfig`, a feature request form, a
  pull request checklist, a Swift Package Index manifest for hosted
  documentation, README badges, and a Linux CI job for scripts and manifests.
- Point the README's related projects to the public companion packages.

## 0.1.5 (2026-11-18)

- Improve the layout, colors, and legibility of selected gallery diagrams and refresh their screenshots.
- Allow the gallery snapshot tool to regenerate selected diagrams by ID.
- Continue bundling Mermaid 12.3.0.

## 0.1.4 (2026-11-18)

- Expand the example gallery and DocC syntax guides to cover 32 Mermaid diagram types, including experimental and beta types.
- Add a test documenting that the external ZenUML plugin is not bundled.
- Continue bundling Mermaid 12.3.0.

## 0.1.3 (2026-11-18)

- Add DocC syntax guides for flowcharts, sequence, class, state, entity relationship, Gantt, pie, and mindmap diagrams, with links to Mermaid 12.3.0's complete documentation.
- Render the guides' Mermaid examples in the macOS test suite and type-check the Swift introduction example during DocC validation.
- Clarify the relationship between Swift-Mermaid and the separate Pele renderer. Mermaid remains at version 12.3.0.

## 0.1.2 (2026-11-18)

- Add a macOS SwiftUI gallery app with eight bundled, editable Mermaid examples and a shared renderer.
- Add a visual README gallery and a tool to regenerate its images from the example views.
- Test every bundled gallery example in CI. Mermaid remains at version 12.3.0.

## 0.1.1 (2026-11-18)

- Bound WebKit operations and queue waits, recover after timeouts, and preserve task cancellation.
- Prevent stale SwiftUI rendering results after source or appearance changes.
- Add public repository documentation, CI, and renderer regression tests.
- Allow more time for Mermaid rendering on slower systems and cover strict security and shared Swift-MD diagram examples.
- Update bundled Mermaid to 12.3.0 (npm `sha512-4113TdXeLAsMruJ79OpFL5O8+LTFXhQqZ260rF3tgUmiNAtRm4Uume04I+65PRN6yZ69J4f8rVYWW8zRk65UYw==`), including its DOMPurify update.
- Add a DocC catalog, complete public API documentation, and automated documentation checks.
- Add binding input, injectable renderers, built-in themes, opt-in upscaling, render callbacks, and SVG artwork while retaining the existing API.

## 0.1.0 (2026-11-16)

- First version: `MermaidRenderer` renders to vector PDF artwork in one shared offscreen WKWebView; `MermaidView` shows it in SwiftUI with light and dark, scale-to-fit, Show/Copy Source and VoiceOver.
- Bundles mermaid 12.2.0 (npm `sha512-w7nr/SFrLO7BaVTs3dQTvYSV6nYSBj0Yy9DjBhsIJtAcHqRzXSq4Pg32ujHZ/AdWsAMNEvvhbm5dt9E2tOiHzw==`).
