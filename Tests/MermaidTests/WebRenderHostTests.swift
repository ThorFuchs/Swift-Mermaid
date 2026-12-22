// SPDX-License-Identifier: Apache-2.0
import CoreGraphics
import Foundation
@testable import Mermaid
import Testing
import WebKit

extension WebKitTestSuite {
@MainActor @Suite(.serialized) struct WebRenderHostTests {
    @Test func sourceDirectivesCannotDisableStrictSecurity() async throws {
        let page = try #require(Bundle.module.url(forResource: "render", withExtension: "html"))
        let host = WebRenderHost(page: page, readAccess: page.deletingLastPathComponent())
        let source = """
        %%{init: {"securityLevel": "loose"}}%%
        flowchart LR
          A[Click] --> B[Target]
          click A "https://example.com" "tooltip"
        """
        let result = try await host.exclusive { view in
            let options: [String: Any] = ["id": "security", "theme": "default", "fontFamily": MermaidRenderer.fontFamily, "lockTheme": true]
            let rendered = try await host.call(view, "return await window.renderMermaid(source, options);", arguments: ["source": source, "options": options], timeout: .seconds(30))
            #expect(rendered["error"] == nil)
            return try await host.call(view, "return { level: mermaid.mermaidAPI.getConfig().securityLevel, links: document.querySelectorAll('#box a[href]').length, handlers: document.querySelectorAll('#box [onclick]').length };", arguments: [:], timeout: .seconds(10))
        }
        #expect(result["level"] as? String == "strict")
        #expect(result["links"] as? Int == 0)
        #expect(result["handlers"] as? Int == 0)
    }

    /// Shows the SVG with a font wider than the measured one, as a reader without SF Pro may, and
    /// hit-tests the last letter of every label: a clipped letter isn't there to be hit.
    @Test func labelsStayCompleteInAWiderFont() async throws {
        let page = try #require(Bundle.module.url(forResource: "render", withExtension: "html"))
        let host = WebRenderHost(page: page, readAccess: page.deletingLastPathComponent())
        let source = """
        flowchart LR
            A[Grind the beans] --> B{Water boiling?}
            B -->|Not yet| A
            B -->|Yes| C[Enjoy the coffee]
        """
        let probe = """
        const labels = Array.from(document.querySelectorAll('#box foreignObject')).filter(box => box.textContent.trim());
        for (const label of labels) {
          for (const element of label.querySelectorAll('*')) { element.style.setProperty('font-family', 'Verdana', 'important'); }
        }
        const clipped = [];
        let wider = 0;
        for (const label of labels) {
          const range = document.createRange();
          range.selectNodeContents(document.createTreeWalker(label, NodeFilter.SHOW_TEXT).nextNode());
          const text = range.getBoundingClientRect();
          if (text.right > label.getBoundingClientRect().right + 2) { wider += 1; }
          if (!label.contains(document.elementFromPoint(text.right - 1, text.top + text.height / 2))) { clipped.push(label.textContent); }
        }
        return { labels: labels.length, wider: wider, clipped: clipped.join(', ') };
        """
        let result = try await host.exclusive { view in
            let options: [String: Any] = ["id": "labels", "theme": "default", "fontFamily": MermaidRenderer.fontFamily, "lockTheme": true]
            let rendered = try await host.call(view, "return await window.renderMermaid(source, options);", arguments: ["source": source, "options": options], timeout: .seconds(30))
            #expect(rendered["error"] == nil)
            let svg = try #require(rendered["svg"] as? String)
            #expect(svg.components(separatedBy: "<foreignObject").count == svg.components(separatedBy: "overflow=\"visible\"").count)
            return try await host.call(view, probe, arguments: [:], timeout: .seconds(10))
        }
        #expect(result["labels"] as? Int == 5)
        #expect((result["wider"] as? Int ?? 0) > 0, "the substitute font must be wider for this test to mean anything")
        #expect(result["clipped"] as? String == "")
    }

    @Test func javascriptTimeoutReleasesTheHost() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let page = directory.appending(path: "index.html")
        try Data("<!doctype html><title>test</title>".utf8).write(to: page)
        let host = WebRenderHost(page: page, readAccess: directory)
        do {
            _ = try await host.exclusive { view in
                try await host.call(view, "await new Promise(() => {}); return {};", arguments: [:], timeout: .milliseconds(100))
            }
            Issue.record("a never-resolving JavaScript promise should time out")
        } catch WebRenderHost.Failure.timeout {
            // A subsequent request must get a fresh, usable page.
        }
        let result = try await host.exclusive { view in
            try await host.call(view, "return { ok: true };", arguments: [:], timeout: .seconds(10))
        }
        #expect(result["ok"] as? Bool == true)
    }

    @Test func deadlineBoundsAnUnfinishedOperation() async throws {
        let host = WebRenderHost(page: URL(filePath: "/unused"), readAccess: URL(filePath: "/"))
        var timedOut = false
        do {
            let _: Data = try await host.withDeadline(.milliseconds(100), onTimeout: { timedOut = true }) {
                try await Task.sleep(for: .seconds(30))
                return Data()
            }
            Issue.record("unfinished operation should time out")
        } catch WebRenderHost.Failure.timeout {}
        #expect(timedOut)
        let value = try await host.withDeadline(.seconds(2)) { Data([42]) }
        #expect(value == Data([42]))
    }

    @Test func pdfTimeoutReleasesAndReplacesThePage() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let page = directory.appending(path: "index.html")
        try Data("<!doctype html><title>test</title>".utf8).write(to: page)
        let host = WebRenderHost(page: page, readAccess: directory)
        var oldView: WKWebView?
        do {
            _ = try await host.exclusive { view in
                oldView = view
                return try await host.pdf(view, rect: CGRect(x: 0, y: 0, width: 10, height: 10), timeout: .milliseconds(100)) { _, _ in
                    try await Task.sleep(for: .seconds(30))
                    return Data()
                }
            }
            Issue.record("unfinished PDF operation should time out")
        } catch WebRenderHost.Failure.timeout {}
        try await host.exclusive { view in
            #expect(view !== oldView)
            let result = try await host.call(view, "return { ok: true };", arguments: [:], timeout: .seconds(10))
            #expect(result["ok"] as? Bool == true)
        }
    }

    @Test func queuedRequestsTimeOutOrCancelWithoutBlockingOthers() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let page = directory.appending(path: "index.html")
        try Data("<!doctype html><title>test</title>".utf8).write(to: page)
        let host = WebRenderHost(page: page, readAccess: directory)
        var holding = false
        let holder = Task { @MainActor in
            try await host.exclusive { _ in
                holding = true
                try await Task.sleep(for: .seconds(30))
            }
        }
        defer { holder.cancel() }
        let startupDeadline = ContinuousClock.now + .seconds(45)
        while !holding {
            guard ContinuousClock.now < startupDeadline else {
                Issue.record("host did not start")
                return
            }
            try Task.checkCancellation()
            try await Task.sleep(for: .milliseconds(10))
        }
        do {
            try await host.exclusive(queueTimeout: .milliseconds(100)) { _ in }
            Issue.record("queued request should time out")
        } catch WebRenderHost.Failure.timeout {}

        let cancelled = Task { @MainActor in try await host.exclusive { _ in } }
        await Task.yield()
        cancelled.cancel()
        await #expect(throws: CancellationError.self) { try await cancelled.value }
        holder.cancel()
        _ = try? await holder.value
        let result = try await host.exclusive { view in
            try await host.call(view, "return { ok: true };", arguments: [:], timeout: .seconds(10))
        }
        #expect(result["ok"] as? Bool == true)
    }

}
}
