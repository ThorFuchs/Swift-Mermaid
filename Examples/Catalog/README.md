# Example catalogue

The official examples for Swift-Mermaid: every diagram type supported by the
bundled Mermaid 12.3.0, each shown at three levels of detail, plus 24 variations.
The catalogue is the single source of truth for examples of this package. The gallery app of
[Swift-Diagram-Engine](https://github.com/ThorFuchs/Swift-Diagram-Engine)
(`Apps/DiagramGallery`) copies this folder, so
a change here reaches the gallery with its next build.

All examples are original work with invented data, licensed like the rest of
the repository (Apache-2.0). Some showcase examples improve on the diagrams of
the [Mermaid Gallery app](../MermaidGallery/README.md).

## Tiers and variations

Every type starts with exactly one example per tier, in this order:

- **simple**: the smallest diagram that shows what the type is for, in the
  default theme. Copy it as a starting point.
- **advanced**: a realistic, medium-sized case using the type's important
  features, such as grouping, labels, notes or several series.
- **showcase**: a polished, custom-styled example. Most use Mermaid's `base`
  theme with `themeVariables`, `classDef` or `style` in the shared palette
  (indigo, teal, coral, amber, violet, sky); some show the built-in `forest`,
  `neutral` and `dark` themes.

After the tiers a type can list any number of **variations**: further forms of
the type that the upstream documentation shows, such as a
hand-drawn `flowchart` or a horizontal `xychart`. A variation has
no `tier` key, its file is named `<type>/variation-<slug>.mmd`, and its title names the form first.
The upstream documentation only served as a list of forms; diagrams and data are
our own.

## Rendering the examples

Advanced and showcase examples style themselves with `%%{init: ...}%%`
directives, `classDef`, `style` and theme CSS. Swift-Mermaid ignores theme
settings in the source by default, so render catalogue examples with the
theme unlocked:

```swift
let options = MermaidRenderOptions(theme: .default, lockTheme: false)
let artwork = try await MermaidRenderer.shared.render(source, options: options)

// or in SwiftUI
MermaidView(source).themeLocked(false)
```

An example marked `darkSafe` reads well when rendered with the `.dark` theme
on a dark background. Examples that set light colours of their own keep them
in dark mode; show those on a light background.

## Manifest

[`catalog.json`](catalog.json) lists the types from most common to most
exotic:

```json
{
  "schemaVersion": 1,
  "engine": "mermaid",
  "tiers": ["simple", "advanced", "showcase"],
  "types": [
    {
      "id": "flowchart",
      "title": "Flowchart",
      "symbol": "point.3.connected.trianglepath.dotted",
      "summary": "Steps and decisions connected by arrows.",
      "examples": [
        {
          "file": "flowchart/simple-morning-coffee.mmd",
          "tier": "simple",
          "title": "Morning coffee",
          "summary": "Five steps and one decision, in the default theme.",
          "features": ["decision", "edge labels", "loop back"],
          "darkSafe": true
        }
      ]
    }
  ]
}
```

- `id` is also the folder name; `symbol` is an SF Symbols 6 name.
- `file` is relative to this folder and named `<type>/<tier>-<slug>.mmd`,
  or `<type>/variation-<slug>.mmd` for an entry without a `tier`.
- `features` lists 2 to 6 syntax features the example demonstrates.
- `darkSafe` is described above.

## Adding or changing an example

1. Write the `.mmd` file in the type's folder. Use invented data, no real
   companies, brands or people, and nothing that loads from the network
   (no URLs, images or web fonts).
2. Add it to `catalog.json`, a variation after the tiers. Each type keeps exactly one example per tier.
3. Run `swift test --filter Catalog` on macOS. The tests check the manifest
   against the files and render every example (and dark-safe ones again with
   the dark theme) with the bundled Mermaid.

## Not included

ZenUML needs an external Mermaid plugin that this package doesn't bundle.
Mermaid's `info` diagram only prints the version and is left out.
