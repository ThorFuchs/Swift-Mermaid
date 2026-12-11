import CryptoKit
import Foundation
@testable import Mermaid
import Testing

/// The bundled files are exactly the ones recorded in Upstream.json, at the version the code names.
@Suite struct Upstream {
    static let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    // The checkout path is unavailable inside an iOS or visionOS simulator app.
    #if os(macOS)
    @Test func bundledFilesMatchTheManifest() throws {
        let manifest = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: Self.root.appending(path: "Upstream.json"))) as? [String: Any])
        #expect(manifest["version"] as? String == MermaidRenderer.mermaidVersion)
        let files = try #require(manifest["files"] as? [String: String])
        let dir = Self.root.appending(path: "Sources/Mermaid/Resources/mermaid")
        var onDisk: Set<String> = []
        for case let path as String in FileManager.default.enumerator(atPath: dir.path)! {
            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: dir.appending(path: path).path, isDirectory: &isDirectory), !isDirectory.boolValue { onDisk.insert(path) }
        }
        #expect(onDisk == Set(files.keys))
        for (path, sha) in files {
            let digest = SHA256.hash(data: try Data(contentsOf: dir.appending(path: path))).map { String(format: "%02x", $0) }.joined()
            #expect(digest == sha, "\(path)")
        }
    }

    /// The licence inventory covers the bundled build and every component has its licence text.
    @Test func thirdPartyNoticesMatchTheBundle() throws {
        let licenses = Self.root.appending(path: "Licenses")
        let inventory = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: licenses.appending(path: "third-party.json"))) as? [String: Any])
        let upstream = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: Self.root.appending(path: "Upstream.json"))) as? [String: Any])
        let lock = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: Self.root.appending(path: "Scripts/upstream/package-lock.json"))) as? [String: Any])
        let locked = try #require((lock["packages"] as? [String: Any])?["node_modules/mermaid"] as? [String: Any])
        let source = try #require(inventory["generatedFrom"] as? [String: Any])
        #expect(source["version"] as? String == MermaidRenderer.mermaidVersion)
        #expect(source["npmIntegrity"] as? String == upstream["npmIntegrity"] as? String)
        #expect(locked["integrity"] as? String == upstream["npmIntegrity"] as? String)
        #expect(locked["version"] as? String == MermaidRenderer.mermaidVersion)

        let components = try #require(inventory["components"] as? [[String: Any]])
        let notices = try String(contentsOf: licenses.appending(path: "THIRD-PARTY.md"), encoding: .utf8)
        var names: Set<String> = []
        for component in components {
            let name = try #require(component["name"] as? String)
            let version = try #require(component["version"] as? String)
            names.insert(name)
            #expect(notices.contains("\n## \(name) \(version)\n"), "\(name) \(version) has a section")
            #expect((component["files"] as? [String])?.isEmpty == false, "\(name) has a licence text")
            #expect((component["license"] as? String)?.isEmpty == false)
            #expect((component["integrity"] as? String)?.hasPrefix("sha512-") == true)
        }
        for required in ["mermaid", "@mermaid-js/parser", "dompurify", "katex", "cytoscape", "d3", "d3-selection",
                         "dagre-d3-es", "dayjs", "lodash-es", "khroma", "roughjs", "langium", "chevrotain", "marked", "elkjs"] {
            #expect(names.contains(required), "\(required) is listed")
        }
    }

    /// The WebKit host is the shared file recorded in the engine package contract.
    @Test func sharedHostMatchesTheContract() throws {
        let contract = try String(contentsOf: Self.root.appending(path: "Documentation/ENGINE-PACKAGE-CONTRACT.md"), encoding: .utf8)
        let pattern = try NSRegularExpression(pattern: "`WebRenderHost.swift` SHA-256: `([0-9a-f]{64})`")
        let match = try #require(pattern.firstMatch(in: contract, range: NSRange(contract.startIndex..., in: contract)))
        let recorded = String(contract[Range(match.range(at: 1), in: contract)!])
        let host = try Data(contentsOf: Self.root.appending(path: "Sources/Mermaid/WebRenderHost.swift"))
        let digest = SHA256.hash(data: host).map { String(format: "%02x", $0) }.joined()
        #expect(digest == recorded, "WebRenderHost.swift differs from the shared host; change it in every engine package and update the contract")
    }
    #endif
}
