// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "ietf-rfc-8259",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "RFC 8259", targets: ["RFC 8259"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/standard-library-extensions",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/parser",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/lexer",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/binary",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/array",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/ascii",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/text",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/buffer", branch: "main"),
        .package(url: "https://github.com/rule-codes/buffer-linear", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/storage",
            branch: "main",
            traits: ["Generational", "Memory"]
        ),
        .package(
            url: "https://github.com/rule-codes/memory-allocation",
            branch: "main",
            traits: ["MemorySmall", "MemoryAllocatorArena", "MemoryInline"]
        ),
    ],
    targets: [
        .target(
            name: "RFC 8259",
            dependencies: [
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(
                    name: "Standard Library Extensions",
                    package: "standard-library-extensions"
                ),
                .product(name: "Parser", package: "parser"),
                .product(name: "Lexer", package: "lexer"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Array", package: "array"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Text", package: "text"),
                .product(name: "Array Small Primitive", package: "array"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Linear", package: "buffer-linear"),
                .product(name: "Buffer Linear Primitive", package: "buffer-linear"),
                .product(name: "Index", package: "index"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Memory Allocator", package: "memory-allocation"),
                .product(name: "Memory Small", package: "memory-allocation"),
            ]
        ),
        .testTarget(
            name: "RFC 8259 Tests",
            dependencies: [
                .target(name: "RFC 8259")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
