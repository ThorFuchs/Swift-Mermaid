// SPDX-License-Identifier: Apache-2.0
import SwiftUI

extension EnvironmentValues {
    /// The renderer for ``MermaidView``s that don't name one in their initializer.
    @Entry var mermaidRenderer: MermaidRenderer? = nil
}

extension View {
    /// Uses a renderer for Mermaid views in this view hierarchy.
    ///
    /// The renderer owns its own WebKit host and cache. A ``MermaidView`` uses
    /// this renderer unless its initializer names a renderer other than
    /// ``MermaidRenderer/shared``. Without this modifier, views use the shared renderer.
    ///
    /// - Parameter renderer: The renderer to use for descendant Mermaid views.
    /// - Returns: A view whose Mermaid views render with `renderer`.
    public func mermaidRenderer(_ renderer: MermaidRenderer) -> some View {
        environment(\.mermaidRenderer, renderer)
    }
}
