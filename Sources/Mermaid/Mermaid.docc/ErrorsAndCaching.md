# Errors, caching, and the renderer's lifecycle

Handle failures, locate parse errors, and keep a renderer warm and cached.

## Handle errors

``MermaidRenderer/render(_:options:)`` throws ``MermaidError`` when the source
is too long, Mermaid rejects it, the options are invalid, or the engine fails.
Cancellation is reported as `CancellationError`. A parse error carries a
``MermaidDiagnostic`` with Mermaid's message and, when Mermaid reports one, the
1-based line and column in the source you passed, including any front matter
and directives. Messages can change between Mermaid versions; don't treat them
as stable error codes.

```swift
import Mermaid

@MainActor
func renderDiagram(_ source: String) async {
    do {
        let artwork = try await MermaidRenderer.shared.render(source, options: MermaidRenderOptions())
        // Use artwork.pdf, artwork.svg or artwork.size here.
        _ = artwork
    } catch is CancellationError {
        // The caller no longer needs the result.
    } catch MermaidError.tooLong {
        // Ask for a shorter source.
    } catch MermaidError.parse(let diagnostic) {
        // Highlight diagnostic.line and diagnostic.column, if present,
        // and present diagnostic.message.
        _ = diagnostic
    } catch MermaidError.invalidOptions(let reason) {
        // Fix the ID prefix or theme variables.
        _ = reason
    } catch {
        // Handle an engine or other unexpected failure.
    }
}
```

``MermaidRenderer/detectType(_:)`` reports the diagram type that a source
declares without rendering it. Its ``MermaidDiagramType/isSupported`` is
`false` for a type the bundled Mermaid can't render, such as `zenuml`, so an
app can label the block instead of showing a generic parse error.

An already running WebKit operation may take until it finishes or its deadline
before cancellation is observed. Waiting for the renderer is also bounded; see
<doc:SecurityAndLimits>.

## Use the cache

Each renderer caches successful artwork and parse errors, keyed by the exact
UTF-8 bytes of the source and every render option. Two strings that Swift
considers equal but that differ in Unicode normalization are separate entries.
The cache may evict entries; engine failures and invalid options aren't cached.
``MermaidRenderer/cached(_:options:)`` inspects it without starting work;
`nil` means no entry is currently available. Calling `render` directly is
usually sufficient because it checks the cache first.

``MermaidRenderer/render(batch:)`` renders several ``MermaidRenderer/Request``s
while holding the renderer once and returns a result for each, so one invalid
diagram doesn't fail the others. Before drawing, the renderer also asks its
``MermaidRenderer/store``; for artwork that should survive a relaunch, see
<doc:StylingAndDeterminism>. A render that times out is tried once more on a
fresh page before it fails with ``MermaidError/engine(_:)``.

## Keep one renderer

``MermaidRenderer/shared`` is used by ``MermaidView`` by default. A view can
also accept an explicit renderer. Each renderer owns a WebKit view and a cache;
requests to one renderer are serialized, while distinct instances don't share
a cache or queue. Starting WebKit and evaluating Mermaid takes much longer than
rendering a diagram, so keep one long-lived renderer, such as the shared one,
rather than creating one per diagram or per view.

Call ``MermaidRenderer/prewarm()`` early, for example when a document opens,
to move the startup cost ahead of the first diagram. When the system reports
memory pressure, call ``MermaidRenderer/reset()``: it empties the cache and
releases the WebKit view once the renderer is idle. The next render starts
WebKit again.
