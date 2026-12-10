# ``MermaidRenderer``

## Topics

### Creating a renderer

- ``shared``
- ``init()``

### Managing the renderer's lifecycle

- ``prewarm()``
- ``reset()``

### Rendering

- ``render(_:options:)``
- ``render(_:dark:)``
- ``render(_:theme:)``
- ``render(batch:options:)``
- ``detectType(_:)``

### Caching and persisting results

- ``cached(_:options:)``
- ``cached(_:dark:)``
- ``cached(_:theme:)``
- ``contentKey(for:options:)``

### Inspecting the bundled engine

- ``mermaidVersion``
- ``engineVersion``
- ``maximumSourceLength``
