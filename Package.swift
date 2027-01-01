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
        .library(name: "IETF RFC 8259", targets: ["IETF RFC 8259"]),
        .library(
            name: "IETF RFC 8259 Foundation Integration",
            targets: ["IETF RFC 8259 Foundation Integration"]
        ),
        .library(name: "IETF RFC 8259 YAML", targets: ["IETF RFC 8259 YAML"]),
    ],
    traits: [
        .trait(
            name: "YAML",
            description: "IETF RFC 8259 YAML: a YAML document read as a JSON value"
        )
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9923", branch: "main"),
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
            branch: "main",
            traits: ["Parser"]
        ),
        .package(
            url: "https://github.com/rule-codes/text",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/bit", branch: "main", traits: ["Vector"]),
        .package(url: "https://github.com/rule-codes/yaml", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "IETF RFC 8259",
            dependencies: [
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Lexer", package: "lexer"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Array", package: "array"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "ASCII Grammar", package: "ascii"),
                .product(name: "Text", package: "text"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Bit Vector", package: "bit"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "IETF RFC 8259 Foundation Integration",
            dependencies: [
                .target(name: "IETF RFC 8259"),
                .product(name: "IETF RFC 9923", package: "ietf-rfc-9923"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Lexer", package: "lexer"),
            ]
        ),
        .target(
            name: "IETF RFC 8259 YAML",
            dependencies: [
                .target(name: "IETF RFC 8259"),
                .product(name: "YAML", package: "yaml", condition: .when(traits: ["YAML"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8259 Foundation Integration Tests",
            dependencies: [
                .target(name: "IETF RFC 8259"),
                .target(name: "IETF RFC 8259 Foundation Integration"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Lexer", package: "lexer"),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8259 YAML Tests",
            dependencies: [
                .target(name: "IETF RFC 8259 YAML"),
                .product(name: "Byte", package: "byte"),
                .product(name: "YAML", package: "yaml", condition: .when(traits: ["YAML"])),
            ]
        ),
        .testTarget(
            name: "IETF RFC 8259 Tests",
            dependencies: [
                .target(name: "IETF RFC 8259"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Lexer", package: "lexer"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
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
