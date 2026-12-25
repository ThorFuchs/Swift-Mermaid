// SPDX-License-Identifier: Apache-2.0
import CoreGraphics
import CryptoKit
import DiagramKitWeb
import Foundation

/// Renders Mermaid source into vector PDF and SVG artwork.
///
/// Use ``shared`` for a renderer shared by ``MermaidView`` and other callers,
/// or create an instance when you need a separate host and cache. Each instance
/// owns an offscreen WebKit view and serializes its rendering operations. Its
/// APIs are isolated to the main actor.
///
/// Keep one long-lived renderer for the life of the app, or of a document
/// window, instead of creating one per diagram: starting WebKit and evaluating
/// Mermaid is much slower than rendering a diagram. Call ``prewarm()`` early to
/// move that startup cost ahead of the first diagram, and ``reset()`` to release
/// memory when the app is under memory pressure.
///
/// Rendering is deterministic. The same source and ``MermaidRenderOptions``
/// produce byte-identical SVG for a given ``engineVersion`` on the same
/// operating system; WebKit's text measurement can differ between OS versions.
///
/// The renderer caches successful results and parse errors by the exact UTF-8
/// bytes of the source and all options. The cache can evict entries at any
/// time. Mermaid uses its strict security mode; see <doc:SecurityAndLimits> for
/// safeguards and limitations.
///
/// ```swift
/// let artwork = try await MermaidRenderer.shared.render("graph LR\n  A --> B")
/// let pdf = artwork.pdf
/// ```
@MainActor public final class MermaidRenderer {
    /// The renderer used by `MermaidView`.
    public static let shared = MermaidRenderer()
    /// The version of Mermaid bundled in this package.
    public nonisolated static let mermaidVersion = "12.3.0"
    /// An opaque identifier of the rendering engine, stored in ``Artwork/engineVersion``.
    ///
    /// It changes whenever the bundled Mermaid or this package's rendering
    /// changes in a way that can alter output. Discard persisted artwork whose
    /// engine version differs from this value.
    public nonisolated static let engineVersion = "mermaid-\(mermaidVersion)+swift-mermaid.\(ArtworkKey.currentRevision)"
    /// The maximum source length, measured in Swift characters.
    ///
    /// Mermaid also applies its own text and edge limits; a source within this
    /// limit isn't guaranteed to render successfully.
    public nonisolated static let maximumSourceLength = 50_000
    /// The system font stack used when a theme doesn't name a font.
    nonisolated static let fontFamily = #"-apple-system, "Helvetica Neue", Helvetica, Arial, sans-serif"#

    /// Where artwork is looked up before drawing and saved after.
    ///
    /// Replace it before rendering starts to share one memory or disk store
    /// across renderers and app launches. Requests answered from the renderer's
    /// own in-memory cache don't consult the store, and ``reset()`` doesn't empty it.
    public var store: any ArtworkStore

    /// The offscreen page that runs Mermaid; one per renderer.
    private let host: WebRenderHost
    /// Successful renders and parse errors, keyed by source bytes and options.
    private let cache = ArtworkCache()

    /// Creates a renderer with its own WebKit host and in-memory cache.
    ///
    /// Each renderer starts its own WebKit view on first use. Prefer
    /// ``shared`` or one long-lived instance. Renderers share artwork only if
    /// they share a store.
    /// - Parameter store: Storage for rendered artwork; a new in-memory store by default.
    public init(store: any ArtworkStore = MemoryArtworkStore()) {
        self.store = store
        let page = Bundle.module.url(forResource: "render", withExtension: "html")!
        host = WebRenderHost(page: page, readAccess: page.deletingLastPathComponent())
    }

    // MARK: Cache

    /// Returns a cached result without starting a render.
    ///
    /// Cache entries are keyed by exact source and options and can be evicted.
    /// A cached failure is a parse error; transient engine failures aren't cached.
    /// Only the renderer's in-memory cache is consulted, not the ``store``.
    /// - Parameters:
    ///   - source: The exact Mermaid source to look up.
    ///   - dark: Whether to look up the dark theme.
    /// - Returns: The cached success or failure, or `nil` when no entry exists.
    public func cached(_ source: String, dark: Bool = false) -> Result<Artwork, any Error>? {
        cached(source, options: MermaidRenderOptions(theme: dark ? .dark : .default))
    }

    /// Returns a cached result for a specific Mermaid theme, if available.
    /// - Parameters:
    ///   - source: The exact Mermaid source to look up.
    ///   - theme: The Mermaid theme used for the render.
    /// - Returns: The cached success or failure, or `nil` when no entry exists.
    public func cached(_ source: String, theme: MermaidTheme) -> Result<Artwork, any Error>? {
        cached(source, options: MermaidRenderOptions(theme: theme))
    }

    /// Returns a cached result for specific render options, if available.
    ///
    /// Only the renderer's in-memory cache is consulted, not the ``store``.
    /// - Parameters:
    ///   - source: The exact Mermaid source to look up.
    ///   - options: The options used for the render.
    /// - Returns: The cached success or failure, or `nil` when no entry exists.
    public func cached(_ source: String, options: MermaidRenderOptions) -> Result<Artwork, any Error>? {
        guard let key = try? Self.key(source, options) else { return nil }
        return cache.value(key)
    }

    /// Returns the persistent key for the artwork of `source` rendered with `options`.
    ///
    /// The renderer uses this key with its ``store``. Equal keys mean
    /// byte-identical SVG on the same operating system.
    /// - Parameters:
    ///   - source: The exact Mermaid source.
    ///   - options: The render options.
    /// - Returns: The artwork's key; its ``ArtworkKey/digest`` suits a file name.
    /// - Throws: ``MermaidError/invalidOptions(_:)`` if the ID prefix is invalid.
    public nonisolated static func artworkKey(_ source: String, options: MermaidRenderOptions = MermaidRenderOptions()) throws -> ArtworkKey {
        try ArtworkKey(source: source, options: options)
    }

    /// Returns a stable key for persisting the artwork of `source` rendered with `options`.
    ///
    /// The key is a SHA-256 digest, as 64 lowercase hexadecimal digits, of
    /// ``engineVersion``, the options and the exact UTF-8 bytes of the source.
    /// Equal keys mean byte-identical SVG on the same operating system.
    /// - Parameters:
    ///   - source: The exact Mermaid source.
    ///   - options: The render options.
    /// - Returns: A key suitable for a file name or database column.
    @available(*, deprecated, message: "Use artworkKey(_:options:) and its digest, the key used with an ArtworkStore.")
    public nonisolated static func contentKey(for source: String, options: MermaidRenderOptions = MermaidRenderOptions()) -> String {
        var hasher = SHA256()
        for part in [engineVersion, options.digest, options.idPrefix ?? ""] {
            hasher.update(data: Data(part.utf8))
            hasher.update(data: Data([0]))
        }
        hasher.update(data: Data(source.utf8))
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    // MARK: Rendering

    /// Renders Mermaid source into vector PDF and SVG artwork.
    ///
    /// Requests to the same instance are serialized. A matching cached result
    /// may be returned without invoking WebKit. Waiting and individual WebKit
    /// operations have separate deadlines; cancellation of an operation already
    /// running in WebKit may not complete until that operation finishes or times out.
    /// - Parameters:
    ///   - source: Mermaid source without a Markdown code fence.
    ///   - dark: Use Mermaid's dark theme instead of its default light theme.
    /// - Returns: The generated artwork and its natural size.
    /// - Throws: `MermaidError` for invalid input or rendering failures, or
    ///   `CancellationError` when the task is cancelled.
    public func render(_ source: String, dark: Bool = false) async throws -> Artwork {
        try await render(source, options: MermaidRenderOptions(theme: dark ? .dark : .default))
    }

    /// Renders Mermaid source using a theme and otherwise default options.
    ///
    /// Artwork includes both vector PDF and SVG generated from the same render.
    /// See ``render(_:options:)`` for caching, cancellation and error behavior.
    /// - Parameters:
    ///   - source: Mermaid source without a Markdown code fence.
    ///   - theme: The Mermaid theme to use.
    /// - Returns: The generated artwork and its natural size.
    /// - Throws: ``MermaidError`` for invalid input or rendering failures, or
    ///   `CancellationError` when the task is cancelled.
    public func render(_ source: String, theme: MermaidTheme) async throws -> Artwork {
        try await render(source, options: MermaidRenderOptions(theme: theme))
    }

    /// Renders Mermaid source with explicit options.
    ///
    /// Results and parse errors are cached by the exact UTF-8 bytes of the
    /// source and all options. Identical input produces byte-identical SVG.
    /// Requests to the same instance are serialized. Cancellation of an
    /// operation already running in WebKit may not complete until that
    /// operation finishes or times out.
    /// - Parameters:
    ///   - source: Mermaid source without a Markdown code fence.
    ///   - options: The theme, ID prefix and other render options.
    /// - Returns: The generated artwork and its natural size.
    /// - Throws: ``MermaidError`` for invalid input, invalid options or
    ///   rendering failures, or `CancellationError` when the task is cancelled.
    public func render(_ source: String, options: MermaidRenderOptions) async throws -> Artwork {
        try Task.checkCancellation()
        let job = try Job(Request(source, options: options))
        return try await resolve([job])[0].get()
    }

    /// One diagram to render with ``render(batch:)``.
    public struct Request: Hashable, Sendable {
        /// Mermaid source without a Markdown code fence.
        public var source: String
        /// The render options.
        public var options: MermaidRenderOptions

        /// Creates a request.
        /// - Parameters:
        ///   - source: Mermaid source without a Markdown code fence.
        ///   - options: The render options.
        public init(_ source: String, options: MermaidRenderOptions = MermaidRenderOptions()) {
            self.source = source
            self.options = options
        }
    }

    /// Renders several diagrams in one turn of the renderer.
    ///
    /// The renderer is acquired once for the whole batch, so other requests
    /// wait until it finishes. Cached results and artwork in the ``store`` are
    /// returned without rendering. Results are in request order; one diagram's
    /// failure doesn't affect the others.
    /// - Parameter batch: The diagrams to render.
    /// - Returns: The artwork or error for each request, in order.
    /// - Throws: `CancellationError` only.
    public func render(batch: [Request]) async throws -> [Result<Artwork, MermaidError>] {
        try Task.checkCancellation()
        var results = [Result<Artwork, MermaidError>?](repeating: nil, count: batch.count)
        var jobs: [(index: Int, job: Job)] = []
        for (index, request) in batch.enumerated() {
            do { jobs.append((index, try Job(request))) } catch let error as MermaidError { results[index] = .failure(error) }
        }
        let resolved = try await resolve(jobs.map(\.job))
        for (entry, result) in zip(jobs, resolved) { results[entry.index] = result }
        return results.map { $0 ?? .failure(.engine("not rendered")) }
    }

    /// Renders several sources with the same options in one turn of the renderer.
    ///
    /// The same as ``render(batch:)`` with one ``Request`` per source. A fixed
    /// ``MermaidRenderOptions/idPrefix`` applies to every item; leave it `nil`
    /// to give each diagram its own prefix.
    /// - Parameters:
    ///   - sources: Mermaid sources without Markdown code fences.
    ///   - options: The render options for every source.
    /// - Returns: The artwork or error for each source, in order.
    /// - Throws: `CancellationError` only.
    public func render(batch sources: [String], options: MermaidRenderOptions = MermaidRenderOptions()) async throws -> [Result<Artwork, MermaidError>] {
        try await render(batch: sources.map { Request($0, options: options) })
    }

    /// Finds the diagram type declared by the source without rendering it.
    ///
    /// Use this to label a diagram, or to explain that its type isn't
    /// supported, before or instead of rendering it. Front matter, directives
    /// and comments are skipped. The result doesn't mean the source is valid.
    /// - Parameter source: Mermaid source without a Markdown code fence.
    /// - Returns: The detected type, or `nil` when the source declares no type.
    /// - Throws: ``MermaidError/tooLong``, ``MermaidError/engine(_:)``, or
    ///   `CancellationError` when the task is cancelled.
    public func detectType(_ source: String) async throws -> MermaidDiagramType? {
        try Task.checkCancellation()
        guard source.count <= Self.maximumSourceLength else { throw MermaidError.tooLong }
        do {
            let result = try await host.exclusive { view in
                try await self.host.call(view, "return window.detectMermaidType(source);", arguments: ["source": source], timeout: .seconds(10))
            }
            try Task.checkCancellation()
            guard let identifier = result["type"] as? String else { return nil }
            return MermaidDiagramType(identifier: identifier, isSupported: (result["supported"] as? Bool) ?? false)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try Task.checkCancellation()
            throw MermaidError.engine(String(describing: error))
        }
    }

    // MARK: Lifecycle

    /// Starts WebKit, loads the page and evaluates Mermaid ahead of the first diagram.
    ///
    /// Call this once, early, on a renderer you keep. It waits for any render
    /// in progress, renders a small internal diagram that isn't cached, and
    /// returns when the renderer is ready. Failures are ignored; a later render
    /// reports them. Calling it again on a ready renderer is cheap.
    public func prewarm() async {
        _ = try? await host.exclusive { view in
            try await self.host.call(view, "return await window.prewarmMermaid(fontFamily);",
                                     arguments: ["fontFamily": Self.fontFamily], timeout: .seconds(30))
        }
    }

    /// Empties the in-memory cache and releases the WebKit view to reduce memory use.
    ///
    /// Call it when the system reports memory pressure. A render in progress
    /// completes first; the view is released once the renderer is idle. The
    /// ``store`` isn't emptied. The next render starts WebKit again, so call
    /// ``prewarm()`` afterward if a diagram is expected soon.
    public func reset() {
        cache.removeAll()
        host.unload()
    }

    // MARK: Implementation

    /// A validated render request: the source, its options, the resolved ID prefix,
    /// the in-memory cache key and the persistent key. Creating one checks the
    /// source length and the prefix.
    struct Job {
        let source: String
        let options: MermaidRenderOptions
        let prefix: String
        let key: ArtworkCache.Key
        let artworkKey: ArtworkKey

        init(_ request: Request) throws {
            guard request.source.count <= MermaidRenderer.maximumSourceLength else { throw MermaidError.tooLong }
            let bytes = Data(request.source.utf8)
            source = request.source
            options = request.options
            prefix = try request.options.resolvedIDPrefix(for: bytes)
            key = ArtworkCache.Key(source: bytes, options: request.options.digest + "|id=" + prefix)
            artworkKey = try ArtworkKey(source: request.source, options: request.options)
        }
    }

    /// The cache key for `source` and `options`; throws for invalid input.
    nonisolated static func key(_ source: String, _ options: MermaidRenderOptions) throws -> ArtworkCache.Key {
        try Job(Request(source, options: options)).key
    }

    /// Answers each job from the in-memory cache, the store, or by drawing.
    ///
    /// Drawing happens in one exclusive session. Deterministic results are
    /// cached; engine failures and invalid options aren't. Throws only for cancellation.
    private func resolve(_ jobs: [Job]) async throws -> [Result<Artwork, MermaidError>] {
        var results = [Result<Artwork, MermaidError>?](repeating: nil, count: jobs.count)
        var missing: [Int] = []
        for (index, job) in jobs.enumerated() {
            if let hit = cache.value(job.key) {
                results[index] = Self.typed(hit)
            } else if let stored = await store.artwork(for: job.artworkKey) {
                cache.store(job.key, .success(stored))
                results[index] = .success(stored)
            } else {
                missing.append(index)
            }
            try Task.checkCancellation()
        }
        guard !missing.isEmpty else { return results.map { $0! } }
        var drawn: [(Int, Result<Artwork, any Error>)] = []
        do {
            try await host.exclusiveSession { view in
                for index in missing {
                    try Task.checkCancellation()
                    let job = jobs[index]
                    if let hit = self.cache.value(job.key) { drawn.append((index, hit)); continue }
                    let result = await self.draw(job, in: view)
                    try Task.checkCancellation()
                    switch result {
                    case .success, .failure(MermaidError.parse): self.cache.store(job.key, result)
                    default: break
                    }
                    drawn.append((index, result))
                }
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try Task.checkCancellation()
            // Waiting for or loading the page failed: a transient engine failure, not cached.
            let failure = MermaidError.engine(String(describing: error))
            for index in missing where !drawn.contains(where: { $0.0 == index }) { drawn.append((index, .failure(failure))) }
        }
        try Task.checkCancellation()
        for (index, result) in drawn {
            if case .success(let artwork) = result { await store.store(artwork, for: jobs[index].artworkKey) }
            results[index] = Self.typed(result)
        }
        return results.map { $0 ?? .failure(.engine("not rendered")) }
    }

    /// Narrows a result to `MermaidError`, wrapping any other error as an engine failure.
    private static func typed(_ result: Result<Artwork, any Error>) -> Result<Artwork, MermaidError> {
        result.mapError { $0 as? MermaidError ?? .engine(String(describing: $0)) }
    }

    /// Renders one job on the page; never throws except through the result.
    ///
    /// A timeout discards the page. A cold or suspended WebContent process
    /// recovers on a fresh page, so a timed-out job is tried once more.
    private func draw(_ job: Job, in view: @MainActor () async throws -> WebRenderHost.View) async -> Result<Artwork, any Error> {
        do {
            do {
                return .success(try await drawArtwork(job, in: try await view()))
            } catch WebRenderHost.Failure.timeout {
                try Task.checkCancellation()
                return .success(try await drawArtwork(job, in: try await view()))
            }
        } catch is CancellationError {
            return .failure(CancellationError())
        } catch let error as MermaidError {
            return .failure(error)
        } catch {
            return .failure(MermaidError.engine(String(describing: error)))
        }
    }

    /// Runs `renderMermaid` on the page and creates the PDF of the measured SVG.
    private func drawArtwork(_ job: Job, in view: WebRenderHost.View) async throws -> Artwork {
        let options = try engineOptions(job)
        if job.options.look == .notebook { try await loadNotebook(in: view) }
        let r = try await host.call(view, "return await window.renderMermaid(source, options);",
                                    arguments: ["source": job.source, "options": options], timeout: .seconds(30))
        if let message = r["optionsError"] as? String { throw MermaidError.invalidOptions(message) }
        if let error = r["error"] as? [String: Any] { throw MermaidError.parse(Self.diagnostic(error)) }
        guard let x = r["x"] as? Double, let y = r["y"] as? Double, let w = r["width"] as? Double, let h = r["height"] as? Double,
              let svg = r["svg"] as? String, !svg.isEmpty,
              x.isFinite, y.isFinite, w.isFinite, h.isFinite, w > 0, h > 0 else { throw MermaidError.engine("no measurable result") }
        let pdf = try await host.pdf(view, rect: CGRect(x: x, y: y, width: w, height: h))
        return Artwork(pdf: pdf, svg: svg, size: CGSize(width: w, height: h), engineVersion: Self.engineVersion)
    }

    /// Defines `rough` and `DiagramKitNotebook` in the page, unless it has them.
    private func loadNotebook(in view: WebRenderHost.View) async throws {
        let loaded = try await host.call(view, "return { ready: typeof DiagramKitNotebook === 'object' };", arguments: [:], timeout: .seconds(30))
        guard loaded["ready"] as? Bool != true else { return }
        let rough = try WebNotebook.script("rough.js"), notebook = try WebNotebook.script("notebook.js")
        // The scripts become the body of a function, where `var rough` alone would stay local.
        let body = rough + "\nglobalThis.rough = rough;\n" + notebook + "\nreturn { ready: true };"
        _ = try await host.call(view, body, arguments: [:], timeout: .seconds(30))
    }

    /// The options object passed to `renderMermaid` in `render.js`.
    private func engineOptions(_ job: Job) throws -> [String: Any] {
        let options = job.options
        let fontFamily = options.look == .notebook ? "\(WebNotebook.fontFamily), \(Self.fontFamily)" : Self.fontFamily
        var result: [String: Any] = [
            "id": job.prefix,
            "theme": options.theme.engineName,
            "fontFamily": fontFamily,
            "lockTheme": options.lockTheme,
        ]
        if case .custom(let variables) = options.theme {
            let engine = try variables.engineVariables(defaultFontFamily: fontFamily)
            result["themeVariables"] = engine
            result["fontFamily"] = engine["fontFamily"]
            if let darkMode = variables.darkMode { result["darkMode"] = darkMode }
        }
        if !options.htmlLabels { result["htmlLabels"] = false }
        if options.look == .notebook { result["notebook"] = true }
        return result
    }

    /// Converts the page's error object; positions must be finite and at least 1.
    nonisolated static func diagnostic(_ object: [String: Any]) -> MermaidDiagnostic {
        func integer(_ key: String) -> Int? {
            guard let value = object[key] as? Double, value.isFinite, value >= 1, value < Double(Int32.max) else { return nil }
            return Int(value)
        }
        let offset = (object["offset"] as? Double).flatMap { $0.isFinite && $0 >= 0 && $0 < Double(Int32.max) ? Int($0) : nil }
        return MermaidDiagnostic(message: (object["message"] as? String) ?? "Mermaid could not parse the diagram",
                                 line: integer("line"), column: integer("column"),
                                 diagramType: object["diagramType"] as? String, utf16Offset: offset)
    }
}
