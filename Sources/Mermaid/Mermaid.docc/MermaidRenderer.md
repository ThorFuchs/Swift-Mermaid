# ``MermaidRenderer``

## Topics

### Creating a renderer

- ``shared``
- ``init(store:)``

### Managing the renderer's lifecycle

- ``prewarm()``
- ``reset()``

### Rendering

- ``render(_:options:)``
- ``render(_:dark:)``
- ``render(_:theme:)``
- ``render(batch:)``
- ``Request``
- ``render(batch:options:)``
- ``detectType(_:)``

### Caching and persisting results

- ``store``
- ``artworkKey(_:options:)``
- ``cached(_:options:)``
- ``cached(_:dark:)``
- ``cached(_:theme:)``

### Inspecting the bundled engine

- ``mermaidVersion``
- ``engineVersion``
- ``maximumSourceLength``

### Deprecated

- ``contentKey(for:options:)``
