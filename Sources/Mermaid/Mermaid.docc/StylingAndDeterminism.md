# Styling, IDs and reproducible output

Give diagrams an app-defined style, embed several SVGs in one page, and reuse
rendered artwork.

## Render with options

``MermaidRenderOptions`` collects everything that affects a render: the
``MermaidTheme``, the SVG ID prefix, whether the source may change the theme,
and whether labels may use HTML. Pass the options to
``MermaidRenderer/render(_:options:)``. The shorter `render(_:dark:)` and
`render(_:theme:)` methods use default options with the given theme.

```swift
import Foundation
import Mermaid

@MainActor
func renderFigure(_ source: String, number: Int) async throws -> Artwork {
    var style = MermaidThemeVariables()
    style.primaryColor = "#e8f0fe"
    style.primaryBorderColor = "#1f6feb"
    style.primaryTextColor = "#1b1f24"
    style.lineColor = "#57606a"
    style.fontFamily = "Georgia, serif"
    style.fontSize = 14

    var options = MermaidRenderOptions(theme: .custom(style))
    options.idPrefix = "figure-\(number)"
    options.htmlLabels = false
    return try await MermaidRenderer.shared.render(source, options: options)
}
```

## Use the app's style

``MermaidTheme/custom(_:)`` uses Mermaid's `base` theme with the colors and
fonts in ``MermaidThemeVariables``. Mermaid derives the colors you leave unset.
For a dark page, set ``MermaidThemeVariables/darkMode`` and dark colors, or use
the built-in ``MermaidTheme/dark`` theme as a preset.

By default, ``MermaidRenderOptions/lockTheme`` is `true`: Mermaid ignores
`theme`, `themeVariables`, `themeCSS`, `fontFamily`, `darkMode` and `look` in
the diagram's front matter and `%%{init}%%` directives, so every diagram in a
document has the app's style. Other settings in the source, such as layout
options, still apply. Set `lockTheme` to `false`, or use
``MermaidView/themeLocked(_:)``, for diagrams that should style themselves.

Set ``MermaidRenderOptions/look`` to `.notebook` to draw every diagram type
with wavering lines and hatched areas on the same layout, in the system's
handwriting font, Noteworthy, unless a custom theme names another font. Areas
stay plain where hatching would harm reading, such as under text that is
as light or as dark as the paper:

```swift
var options = MermaidRenderOptions()
options.look = .notebook
```

The diagrams of the gallery app and the example catalogue in the package
repository (`Examples/MermaidGallery` and `Examples/Catalog`) style themselves
with `%%{init}%%` directives, front matter, `classDef` and theme CSS. With the
theme locked they render, but without their colors and fonts:

```swift
let options = MermaidRenderOptions(theme: .default, lockTheme: false)
let artwork = try await MermaidRenderer.shared.render(source, options: options)

// In SwiftUI
MermaidView(source).themeLocked(false)
```

## Embed several SVGs in one page

Each SVG contains IDs, and its stylesheet is scoped to the root ID. The root
element's ID is the prefix, and every other ID has the form `<prefix>-<n>`.
When diagrams are inlined into the same HTML page, give each a distinct
``MermaidRenderOptions/idPrefix``. If you leave it `nil`, the renderer derives a
prefix from a digest of the source and options, so different diagrams get
different prefixes. IDs don't matter when the SVG is used as an `<img>` source.

## Publish SVG for other systems

Labels are measured with the fonts of the system that renders, and the SVG
names fonts without embedding them. The default stack starts with the system
font, so a reader on another system sees a substitute. A wider substitute makes
a label reach slightly past its box, but no letter is cut off as long as the
label stays inside the drawing. For an exact fit, set
``MermaidThemeVariables/fontFamily`` to a font that you also deliver with the
page. The PDF embeds its fonts and isn't affected.

## Rely on reproducible output

Rendering is deterministic: the same source and options produce byte-identical
SVG with the same ``MermaidRenderer/engineVersion`` on the same operating
system. WebKit's text measurement can change with the operating system, which
can change layout. The PDF has the same geometry as the SVG, but its bytes can
contain metadata such as a creation date.

To persist artwork, give the renderer an ``ArtworkStore``. The renderer asks
the store before it draws and saves every new artwork to it.
``MermaidRenderer/artworkKey(_:options:)`` returns the ``ArtworkKey`` it uses:
its ``ArtworkKey/digest`` is a SHA-256 of the exact UTF-8 bytes of the source,
the options, the ID prefix, the Mermaid version and the renderer's output
revision, so it suits a file name and artwork from an older engine never
matches. A disk store encodes ``Artwork`` with any `Encoder`.
``MemoryArtworkStore`` is the default.

## Produce SVG for renderers without HTML

Mermaid normally draws labels as HTML inside SVG `foreignObject` elements.
Many SVG consumers, including usvg (used by Typst) and many EPUB readers,
don't support that. Set ``MermaidRenderOptions/htmlLabels`` to `false` to get
labels as SVG text; the source then can't turn HTML labels back on. Event
modeling diagrams always use HTML labels. The PDF and ``Artwork/png(scale:)``
work everywhere and don't depend on this option.

## Topics

### Options and styles

- ``MermaidRenderOptions``
- ``MermaidTheme``
- ``MermaidThemeVariables``
