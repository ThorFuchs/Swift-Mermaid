# ``Mermaid``

Render Mermaid diagrams in SwiftUI or export them as vector PDF and SVG artwork.

## Overview

Swift-Mermaid bundles Mermaid and uses an offscreen WebKit renderer. Display a
diagram with ``MermaidView`` or use ``MermaidRenderer`` to obtain ``Artwork``
for export. Mermaid source is passed without a Markdown code fence.

```swift
import Mermaid

MermaidView("""
graph LR
    Start --> Finish
""")
```

The package supports macOS 14, iOS 17, and visionOS 1 or later. It requires
Swift 6.4 tools, SwiftUI, and WebKit. It doesn't support Linux or tvOS.

## Topics

### Guides

- <doc:GettingStarted>
- <doc:DisplayingDiagrams>
- <doc:RenderingAndExport>
- <doc:StylingAndDeterminism>
- <doc:ErrorsAndCaching>
- <doc:SecurityAndLimits>

### Mermaid syntax

- <doc:DiagramSyntax>
- <doc:FlowchartSyntax>
- <doc:SequenceSyntax>
- <doc:ClassSyntax>
- <doc:StateSyntax>
- <doc:EntityRelationshipSyntax>
- <doc:GanttSyntax>
- <doc:PieSyntax>
- <doc:MindmapSyntax>

### More diagram types

- <doc:JourneySyntax>
- <doc:QuadrantSyntax>
- <doc:RequirementSyntax>
- <doc:GitGraphSyntax>
- <doc:C4Syntax>
- <doc:TimelineSyntax>
- <doc:SankeySyntax>
- <doc:XYChartSyntax>
- <doc:BlockSyntax>
- <doc:PacketSyntax>
- <doc:KanbanSyntax>
- <doc:ArchitectureSyntax>
- <doc:RadarSyntax>
- <doc:TreemapSyntax>
- <doc:VennSyntax>
- <doc:SwimlaneSyntax>
- <doc:EventModelingSyntax>
- <doc:IshikawaSyntax>
- <doc:WardleySyntax>
- <doc:CynefinSyntax>
- <doc:TreeViewSyntax>
- <doc:AgentFlowSyntax>
- <doc:RailroadSyntax>
- <doc:UseCaseSyntax>

### Display and rendering

- ``MermaidView``
- ``SwiftUICore/View/mermaidRenderer(_:)``
- ``MermaidRenderer``
- ``MermaidRenderOptions``
- ``MermaidTheme``
- ``MermaidThemeVariables``
- ``Artwork``

### Persisting artwork

- ``ArtworkKey``
- ``ArtworkStore``
- ``MemoryArtworkStore``

### Errors and diagnostics

- ``MermaidError``
- ``MermaidDiagnostic``
- ``MermaidDiagramType``
