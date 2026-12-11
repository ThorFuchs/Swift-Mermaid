// SPDX-License-Identifier: Apache-2.0
import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// A rendered diagram as vector PDF and SVG, with its natural dimensions.
///
/// Obtain artwork from ``MermaidRenderer/render(_:options:)``. The PDF has a
/// transparent background; choose a background appropriate to the selected
/// theme when displaying, exporting, or printing it. ``MermaidView`` draws the
/// same PDF, scaling it down when the available width is smaller.
///
/// Artwork is immutable after creation and can be passed between tasks. It's
/// `Codable`, so an app can persist it, for example keyed by
/// ``MermaidRenderer/contentKey(for:options:)``. Compare ``engineVersion`` with
/// ``MermaidRenderer/engineVersion`` to discard artwork from an older engine.
public final class Artwork: @unchecked Sendable, Codable {
    /// A single-page vector PDF with a transparent background.
    public let pdf: Data
    /// SVG markup produced by Mermaid for the same render as ``pdf``.
    ///
    /// The SVG is generated in strict mode but isn't a general-purpose sanitized
    /// HTML fragment. Apply appropriate policies before embedding it elsewhere.
    /// Fonts and some SVG features depend on the destination renderer.
    public let svg: String
    /// The diagram's natural size in points.
    public let size: CGSize
    /// The baseline in points from the top of the artwork.
    ///
    /// For a Mermaid diagram, the baseline is the bottom of the artwork and
    /// equals ``size``'s height. ``MermaidView`` doesn't define custom baseline
    /// alignment with adjacent SwiftUI text.
    public let baseline: CGFloat
    /// The ``MermaidRenderer/engineVersion`` that produced this artwork.
    public let engineVersion: String
    /// Immutable after creation; only read for drawing.
    let page: CGPDFPage?

    /// Creates artwork from one render; the baseline is the bottom edge.
    init(pdf: Data, svg: String, size: CGSize, engineVersion: String) {
        self.pdf = pdf
        self.svg = svg
        self.size = size
        self.baseline = size.height
        self.engineVersion = engineVersion
        page = Self.firstPage(pdf)
    }

    /// The first page of `pdf`, or `nil` if the data isn't a readable PDF.
    private static func firstPage(_ pdf: Data) -> CGPDFPage? {
        CGDataProvider(data: pdf as CFData).flatMap(CGPDFDocument.init)?.page(at: 1)
    }

    /// The persisted fields; the parsed page is recreated when decoding.
    private enum CodingKeys: String, CodingKey { case pdf, svg, size, engineVersion }

    /// Decodes artwork that was encoded with ``encode(to:)``.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` if a value is missing, the size isn't
    ///   positive and finite, or the PDF has no page.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pdf = try container.decode(Data.self, forKey: .pdf)
        svg = try container.decode(String.self, forKey: .svg)
        size = try container.decode(CGSize.self, forKey: .size)
        engineVersion = try container.decode(String.self, forKey: .engineVersion)
        baseline = size.height
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
            throw DecodingError.dataCorruptedError(forKey: .size, in: container, debugDescription: "Artwork size must be positive and finite")
        }
        page = Self.firstPage(pdf)
        guard page != nil else {
            throw DecodingError.dataCorruptedError(forKey: .pdf, in: container, debugDescription: "Artwork PDF has no page")
        }
    }

    /// Encodes the PDF, SVG, size and engine version.
    ///
    /// - Parameter encoder: The encoder to write to.
    /// - Throws: An error from the encoder.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(pdf, forKey: .pdf)
        try container.encode(svg, forKey: .svg)
        try container.encode(size, forKey: .size)
        try container.encode(engineVersion, forKey: .engineVersion)
    }

    /// Rasterizes the PDF into a PNG image with a transparent background.
    ///
    /// The image is in the sRGB color space and is `ceil(size × scale)` pixels
    /// wide and high. Its resolution metadata is `72 × scale` pixels per inch,
    /// so apps that honor it (such as Preview, Pages and Word) place the image
    /// at ``size`` in points.
    /// - Parameter scale: Pixels per point, for example `2` for Retina
    ///   displays. Must be positive; the image may be at most 16,384 pixels on
    ///   each side.
    /// - Returns: PNG data, or `nil` if the scale is invalid, the image would
    ///   be too large, or the PDF can't be drawn.
    public func png(scale: CGFloat = 2) -> Data? {
        guard scale.isFinite, scale > 0, let page = Self.firstPage(pdf) else { return nil }
        let box = page.getBoxRect(.mediaBox)
        let width = (box.width * scale).rounded(.up), height = (box.height * scale).rounded(.up)
        guard width >= 1, height >= 1, width <= 16_384, height <= 16_384,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: Int(width), height: Int(height), bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.clear(CGRect(x: 0, y: 0, width: width, height: height))
        context.interpolationQuality = .high
        context.setShouldAntialias(true)
        // PDF and bitmap contexts share a bottom-left origin; keep the top edge aligned.
        context.translateBy(x: 0, y: height - box.height * scale)
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -box.minX, y: -box.minY)
        context.drawPDFPage(page)
        guard let image = context.makeImage() else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
        let dpi = 72 * scale
        let properties: [CFString: Any] = [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}

/// Draws an `Artwork` at its natural size, scaled down uniformly when narrower space is offered.
struct ArtworkCanvas: View {
    /// The artwork to draw.
    let artwork: Artwork
    /// Whether the canvas may grow beyond the artwork's natural width.
    var allowsUpscaling = false

    /// Fit the PDF inside the offered canvas, even if a parent forces its size.
    static func drawingRect(page: CGRect, canvas: CGSize) -> CGRect {
        guard page.width > 0, page.height > 0, canvas.width > 0, canvas.height > 0 else { return .zero }
        let scale = min(canvas.width / page.width, canvas.height / page.height)
        let size = CGSize(width: page.width * scale, height: page.height * scale)
        return CGRect(x: (canvas.width - size.width) / 2, y: (canvas.height - size.height) / 2,
                      width: size.width, height: size.height)
    }

    var body: some View {
        Canvas { context, size in
            guard let page = artwork.page else { return }
            let box = page.getBoxRect(.mediaBox)
            guard box.width > 0, box.height > 0 else { return }
            let rect = Self.drawingRect(page: box, canvas: size)
            guard !rect.isEmpty else { return }
            context.withCGContext { cg in
                cg.translateBy(x: rect.minX, y: rect.maxY)
                cg.scaleBy(x: rect.width / box.width, y: -rect.height / box.height)
                cg.translateBy(x: -box.minX, y: -box.minY)
                cg.drawPDFPage(page)
            }
        }
        .aspectRatio(artwork.size, contentMode: .fit)
        .frame(maxWidth: allowsUpscaling ? .infinity : artwork.size.width)
    }
}

/// A small bounded cache shared by a renderer's views.
final class ArtworkCache: @unchecked Sendable {
    /// The exact source bytes and a textual form of every render option.
    final class Key: NSObject {
        let source: Data
        let options: String
        init(source: Data, options: String) {
            self.source = source
            self.options = options
        }
        override var hash: Int {
            var hasher = Hasher()
            hasher.combine(source)
            hasher.combine(options)
            return hasher.finalize()
        }
        override func isEqual(_ object: Any?) -> Bool {
            guard let other = object as? Key else { return false }
            return source == other.source && options == other.options
        }
    }

    private final class Box { let value: Result<Artwork, any Error>; init(_ v: Result<Artwork, any Error>) { value = v } }
    private let cache: NSCache<Key, Box> = { let c = NSCache<Key, Box>(); c.countLimit = 4_000; return c }()

    /// Returns the cached result for `key`, if it hasn't been evicted.
    func value(_ key: Key) -> Result<Artwork, any Error>? { cache.object(forKey: key)?.value }
    /// Caches a successful render or a parse error.
    func store(_ key: Key, _ value: Result<Artwork, any Error>) { cache.setObject(Box(value), forKey: key) }
    /// Drops every entry, for example under memory pressure.
    func removeAll() { cache.removeAllObjects() }
}

extension Color {
    /// `#rrggbb` (or `#rrggbbaa`) for passing a resolved SwiftUI color to the page.
    /// `Color.Resolved` stores linear components, so convert through sRGB first.
    static func cssHex(_ resolved: Color.Resolved) -> String {
        let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
        let comps = resolved.cgColor.converted(to: srgb, intent: .defaultIntent, options: nil)?.components ?? [0, 0, 0, 1]
        func c(_ v: CGFloat) -> String { String(format: "%02x", Int((max(0, min(1, v)) * 255).rounded())) }
        let alpha = comps.count > 3 ? comps[3] : 1
        return "#" + c(comps[0]) + c(comps[1]) + c(comps[2]) + (alpha < 1 ? c(alpha) : "")
    }
}
