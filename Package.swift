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
        .package(url: "https://github.com/ThorFuchs/Swift-DiagramKit.git", from: "0.1.0"),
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
