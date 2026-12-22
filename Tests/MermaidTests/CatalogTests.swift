// SPDX-License-Identifier: Apache-2.0
// The catalogue is in the source checkout, not in simulator test bundles, and
// rendering all of it would not fit the iOS simulator job's time limit.
#if os(macOS)
import Foundation
@testable import Mermaid
import Testing

extension WebKitTestSuite {
/// The example catalogue in `Examples/Catalog` is well formed and every example renders.
@Suite struct Catalog {
    static let root = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Examples/Catalog")
    static let tiers = ["simple", "advanced", "showcase"]

    struct Example {
        let type: String
        let file: String
        let tier: String?
        let darkSafe: Bool
    }

    /// Reads the manifest and checks its schema; returns the listed examples.
    static func examples() throws -> [Example] {
        let data = try Data(contentsOf: root.appending(path: "catalog.json"))
        let manifest = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(manifest["schemaVersion"] as? Int == 1)
        #expect(manifest["engine"] as? String == "mermaid")
        #expect(manifest["tiers"] as? [String] == tiers)
        let types = try #require(manifest["types"] as? [[String: Any]])
        var ids: Set<String> = []
        var result: [Example] = []
        for type in types {
            let id = try #require(type["id"] as? String)
            #expect(ids.insert(id).inserted, "type \(id) is listed once")
            for key in ["title", "symbol", "summary"] {
                #expect((type[key] as? String)?.isEmpty == false, "\(id) has a \(key)")
            }
            let examples = try #require(type["examples"] as? [[String: Any]], "\(id) has examples")
            #expect(examples.prefix(tiers.count).compactMap { $0["tier"] as? String } == tiers, "\(id) has one example per tier, in order")
            #expect(examples.dropFirst(tiers.count).allSatisfy { $0["tier"] == nil }, "\(id) lists its variations after the tiers")
            for example in examples {
                let file = try #require(example["file"] as? String)
                let tier = example["tier"] as? String
                #expect(file.hasPrefix("\(id)/\(tier ?? "variation")-") && file.hasSuffix(".mmd"), "\(file) is named <type>/<tier>-<slug>.mmd")
                #expect((example["title"] as? String)?.isEmpty == false, "\(file) has a title")
                #expect((example["summary"] as? String)?.isEmpty == false, "\(file) has a summary")
                let features = example["features"] as? [String] ?? []
                #expect((2...6).contains(features.count), "\(file) lists 2 to 6 features")
                let darkSafe = try #require(example["darkSafe"] as? Bool, "\(file) has darkSafe")
                result.append(Example(type: id, file: file, tier: tier, darkSafe: darkSafe))
            }
        }
        return result
    }

    @Test func manifestListsEveryFile() throws {
        let listed = Set(try Self.examples().map(\.file))
        var onDisk: Set<String> = []
        let enumerator = try #require(FileManager.default.enumerator(atPath: Self.root.path))
        for case let path as String in enumerator where path.hasSuffix(".mmd") { onDisk.insert(path) }
        #expect(!listed.isEmpty)
        #expect(onDisk == listed, "files on disk and in catalog.json differ: \(onDisk.symmetricDifference(listed).sorted())")
    }

    /// Every type in the manifest is a type the bundled Mermaid detects.
    @MainActor @Test func typesAreSupported() async throws {
        var seen: Set<String> = []
        for example in try Self.examples() {
            guard seen.insert(example.type).inserted else { continue }
            let source = try String(contentsOf: Self.root.appending(path: example.file), encoding: .utf8)
            let detected = try await MermaidRenderer.shared.detectType(source)
            #expect(detected?.isSupported == true, "\(example.file) is a supported diagram type")
        }
    }

    /// Renders every example as its own styling intends (the theme unlocked), and
    /// the dark-safe ones again with the dark theme.
    @MainActor @Test func everyExampleRenders() async throws {
        let renderer = MermaidRenderer()
        for example in try Self.examples() {
            let source = try String(contentsOf: Self.root.appending(path: example.file), encoding: .utf8)
            var themes: [MermaidTheme] = [.default]
            if example.darkSafe { themes.append(.dark) }
            for theme in themes {
                do {
                    let artwork = try await renderer.render(source, options: MermaidRenderOptions(theme: theme, lockTheme: false))
                    #expect(artwork.page != nil, "\(example.file) produced a PDF page")
                    #expect(!artwork.pdf.isEmpty, "\(example.file) produced PDF data")
                    #expect(artwork.svg.contains("<svg"), "\(example.file) produced SVG")
                    #expect(artwork.size.width > 0 && artwork.size.height > 0, "\(example.file) has a size")
                } catch {
                    Issue.record("\(example.file) failed to render with \(theme): \(error)")
                }
            }
        }
    }
}
}
#endif
