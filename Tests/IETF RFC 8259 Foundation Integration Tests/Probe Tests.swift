import Foundation
import Testing

@Suite struct Probe {
    private static let program = #"""
        import Foundation

        func read(_ octets: [UInt8]) -> String {
            do {
                var object = try JSONSerialization.jsonObject(with: Data(octets), options: .fragmentsAllowed)
                var depth = 1
                while let inner = (object as? NSArray)?.firstObject as? NSArray {
                    object = inner
                    depth += 1
                }
                return "read depth \(depth): \(String(describing: object).prefix(60).debugDescription)"
            } catch {
                let error = error as NSError
                return "E \(error.userInfo[NSDebugDescriptionErrorKey] ?? "")"
            }
        }

        func show(_ name: String, _ octets: [UInt8]) { print("PROBE \(name) => \(read(octets))") }

        for depth in [512, 513, 1025] {
            show("depth \(depth)", [UInt8]((String(repeating: "[", count: depth) + String(repeating: "]", count: depth)).utf8))
        }
        for number in [
            "1e-307", "1e-308", "1e-323", "1e-324", "1e-325", "1e-400", "170782040992e-3153", "0e-400", "0e308", "0e309", "0e400",
            "0e2147483647", "0e2147483648", "0e12345678901234567", "0e-12345678901234567", "0.0e400", "-0e400", "1e308", "1e309",
            "-1e309", "-1e400", "4e-320", "0.00000e999999", "12345678901234567e-400", "123456789012345678901e-400",
        ] {
            show("[\(number)]", [UInt8]("[\(number)]".utf8))
            show(number, [UInt8](number.utf8))
        }
        let q = UInt8(ascii: "\"")
        let b = UInt8(ascii: "\\")
        let strings: [[UInt8]] = [
            [0xFF], [0xA9], [0xC3], [0x41, 0xA9, 0x41], [0xED, 0xA0, 0x80], [0xC0, 0x80], [0xFF, b, 0x78], [0xFF, b, 0x6E],
            [0xFF, b, 0x75, 0x31, 0x32], [0xFF, b, 0x75, 0x64, 0x38, 0x30, 0x30], [b, 0x6E, 0xFF, b, 0x78], [0xFF, b, 0xC3],
            [0xC3, 0xA9, 0xFF, b, 0xC3], [0xFF, 0x01], [b, 0x78, 0xFF],
        ]
        for string in strings {
            show("value \(string)", [UInt8(ascii: "["), q] + string + [q, UInt8(ascii: "]")])
            show("name \(string)", [UInt8(ascii: "{"), q] + string + [q, UInt8(ascii: ":"), 0x31, UInt8(ascii: "}")])
        }
        """#

    @Test func probe() throws {
        let directory = FileManager.default.temporaryDirectory
        let source = directory.appendingPathComponent("probe.swift")
        try Self.program.write(to: source, atomically: true, encoding: .utf8)
        var shown: [String] = []
        for target in ["10.13", "14.0", "15.0", "26.0", "27.0"] {
            let binary = directory.appendingPathComponent("probe-\(target)").path
            _ = try Self.run("/usr/bin/xcrun", ["swiftc", "-target", "arm64-apple-macos\(target)", source.path, "-o", binary])
            shown += try Self.run(binary, []).split(separator: "\n").map { "\(target) \($0)" }
        }
        let lines = shown.map { String($0.split(separator: " ", maxSplits: 1)[1]) }
        var table: [String: [String]] = [:]
        for line in shown {
            let parts = line.split(separator: " ", maxSplits: 1)
            table[String(parts[1]), default: []].append(String(parts[0]))
        }
        var seen: Set<String> = []
        let grouped = lines.filter { seen.insert($0).inserted }.map { "\($0) [\(table[$0]!.joined(separator: " "))]" }
        Issue.record("\(grouped.joined(separator: "\n"))")
    }

    private static func run(_ path: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }
}
