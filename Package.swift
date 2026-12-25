// swift-tools-version: 6.4
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

let package = Package(
    name: "Swift-Mermaid",
    platforms: [.macOS(.v15), .iOS(.v18), .visionOS(.v2)],
    products: [
        .library(name: "Mermaid", targets: ["Mermaid"]),
    ],
    dependencies: [
        // TODO: the first Swift-DiagramKit release with WebNotebook, before this is merged.
        .package(url: "https://github.com/ThorFuchs/Swift-DiagramKit.git", branch: "claude/project-thread-skdj3g"),
    ],
    targets: [
        .target(
            name: "Mermaid",
            dependencies: [.product(name: "DiagramKitWeb", package: "Swift-DiagramKit")],
            resources: [.copy("Resources/render.html"), .copy("Resources/render.js"), .copy("Resources/mermaid")]
        ),
        .testTarget(name: "MermaidTests", dependencies: ["Mermaid"]),
    ],
    swiftLanguageModes: [.v6]
)
