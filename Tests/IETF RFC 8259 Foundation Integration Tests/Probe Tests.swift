import Foundation
import IETF_RFC_8259
import IETF_RFC_8259_Foundation_Integration
import Testing

struct Random: RandomNumberGenerator {
    var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }

    mutating func number(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.upperBound - range.lowerBound + 1))
    }

    mutating func chance(_ percent: Int) -> Bool { number(1...100) <= percent }

    mutating func pick<Choices: RandomAccessCollection>(_ choices: Choices) -> Choices.Element {
        choices[choices.index(choices.startIndex, offsetBy: number(0...(choices.count - 1)))]
    }
}

enum First {

enum Document {
    static var causes: [(name: String, without: (Data) -> Data)] {
        [("a document that is null", withoutNull)]
    }

    static func withoutNull(_ data: Data) -> Data {
        let object = try? JSONSerialization.jsonObject(with: data, options: .allowFragments)
        return object is NSNull ? Data("0".utf8) : data
    }

    static func shown(_ data: Data) -> String {
        let text = String(decoding: data.prefix(400), as: UTF8.self).debugDescription
        let octets = data.prefix(200).map { String($0) }.joined(separator: " ")
        return text + " " + octets
    }

    static func make(_ random: inout Random) -> Data {
        var text = value(&random, depth: 0)
        if random.chance(8) { text = random.pick(["\u{FEFF}", " ", "\n", "\t", "\r\n"]) + text }
        if random.chance(8) { text += random.pick([" ", "\n", "x", ",", "]", "}", "\0"]) }
        if random.chance(6) {
            let encoding: String.Encoding = random.pick([.utf16, .utf16LittleEndian, .utf16BigEndian, .utf32])
            return text.data(using: encoding) ?? Data(text.utf8)
        }
        var octets = Array(text.utf8)
        if random.chance(20), !octets.isEmpty {
            let index = random.number(0...(octets.count - 1))
            switch random.number(0...3) {
            case 0: octets.remove(at: index)
            case 1: octets.insert(random.pick(Array("{}[],:\"\\0123456789eE+-. tn".utf8)), at: index)
            case 2: octets[index] = random.pick([0, 1, 0x1F, 0x7F, 0x80, 0xC0, 0xED, 0xFF] as [UInt8])
            default: octets.removeSubrange(index...)
            }
        }
        return Data(octets)
    }

    static func value(_ random: inout Random, depth: Int) -> String {
        switch random.number(0...(depth > 3 ? 3 : 5)) {
        case 0: return random.pick(["null", "true", "false"])
        case 1: return number(&random)
        case 2, 3: return string(&random)
        case 4:
            let items = (0..<random.number(0...4)).map { _ in value(&random, depth: depth + 1) }
            return "[" + joined(items, &random) + "]"
        default:
            let members = (0..<random.number(0...4)).map { _ in
                key(&random) + ":" + value(&random, depth: depth + 1)
            }
            return "{" + joined(members, &random) + "}"
        }
    }

    static func joined(_ items: [String], _ random: inout Random) -> String {
        let text = items.joined(separator: random.pick([",", ", ", ",\n  "]))
        return !items.isEmpty && random.chance(4) ? text + "," : text
    }

    // A key never holds the decomposed é: Foundation finds it under the composed one in some processes only,
    // also in JAYSON 3.3.0 alone, so no two runs could be compared.
    static func key(_ random: inout Random) -> String {
        let key =
            random.chance(70)
            ? random.pick([#""a""#, #""b""#, #""c""#, #""url""#, #""a.b""#, #""é""#, #""é.a""#, #""""#, #""id""#])
            : string(&random)
        return key.replacingOccurrences(of: "e\u{301}", with: "é")
    }

    static func string(_ random: inout Random) -> String {
        var text = "\""
        for _ in 0..<random.number(0...8) {
            text += random.pick([
                "a", "B", " ", "7", ".", "/", "é", "e\u{301}", "😀", "\u{2028}", "\u{7F}", #"\n"#, #"\""#, #"\\"#, #"\/"#,
                #"\u0000"#, #"\u00e9"#, #"\ud83d\ude00"#, "http://example.com/", "true",
            ])
        }
        if random.chance(2) { text += random.pick([#"\ud800"#, #"\udc00"#, #"\x"#, "\t", "\n"]) }
        return text + "\""
    }

    static func number(_ random: inout Random) -> String {
        if random.chance(30) {
            return random.pick([
                "0", "-0", "1", "-1", "0.0", "-0.0", "1.0", "0.1", "1e2", "1E+2", "1e22", "1e23", "1e400", "1e-400",
                "5e-324", "127", "128", "255", "256", "32768", "65536", "2147483648", "4294967296",
                "9007199254740993", "9223372036854775807", "9223372036854775808", "18446744073709551615",
                "18446744073709551616", "-9223372036854775808", "01", "+1", ".5", "1.", "NaN", "Infinity",
            ])
        }
        var text = random.chance(30) ? "-" : ""
        text += String(random.number(0...9))
        if !text.hasSuffix("0") {
            for _ in 0..<random.number(0...19) { text += String(random.number(0...9)) }
        }
        if random.chance(30) {
            text += "."
            for _ in 0..<random.number(1...19) { text += String(random.number(0...9)) }
        }
        if random.chance(20) {
            text += random.pick(["e", "E"]) + random.pick(["", "+", "-"]) + String(random.number(0...320))
        }
        return text
    }
}
}
enum Second {

struct Document {
    var data: Data
    let options: UInt

    init(_ random: inout Random) {
        var writer = Writer(random: random)
        var text = writer.document()
        random = writer.random
        if random.chance(35) {
            for _ in 0..<random.pick([1, 1, 1, 2, 3]) { text = Self.broken(text, &random) }
        }
        let encoding: String.Encoding = random.chance(9)
            ? random.pick([.utf16, .utf16LittleEndian, .utf16BigEndian, .utf32, .utf32LittleEndian, .utf32BigEndian, .isoLatin1])
            : .utf8
        data = text.data(using: encoding) ?? Data(text.utf8)
        if random.chance(2) { data = Data([0xEF, 0xBB, 0xBF]) + data }
        if random.chance(2), !data.isEmpty {
            data[data.startIndex + random.number(0...(data.count - 1))] = UInt8(random.pick([0x80, 0xC0, 0xED, 0xFF, 0x00]))
        }
        options = random.chance(78) ? 0 : UInt(random.number(1...31))
    }

    var withoutMarksInside: Document {
        var document = self
        let head = Array(data.prefix(4)) + [1, 1, 1, 1]
        let (encoding, width): (String.Encoding, Int) =
            switch (head[0], head[1], head[2], head[3]) {
            case (0, 0, _, _) where head[2] == 0 || head[2] == 0xFE: (.utf32BigEndian, 4)
            case (_, _, 0, 0) where head[1] == 0 || head[1] == 0xFE: (.utf32LittleEndian, 4)
            case (0, _, _, _), (0xFE, 0xFF, _, _): (.utf16BigEndian, 2)
            case (_, 0, _, _), (0xFF, 0xFE, _, _): (.utf16LittleEndian, 2)
            default: (.utf8, 1)
            }
        guard let mark = "\u{FEFF}".data(using: encoding), let letter = "x".data(using: encoding) else { return document }
        var from = 1
        while from < document.data.count,
            let found = document.data.range(of: mark, in: (document.data.startIndex + from)..<document.data.endIndex)
        {
            let offset = found.lowerBound - document.data.startIndex
            if offset.isMultiple(of: width) {
                document.data.replaceSubrange(found, with: letter)
                from = offset + letter.count
            } else {
                from = offset + 1
            }
        }
        return document
    }

    var shown: String {
        "options \(options), \(data.count) bytes: " + String(decoding: data, as: UTF8.self).debugDescription
    }

    static let pieces = [
        ",", ":", "[", "]", "{", "}", "\"", "\\", "/", "//", "/*", "'", ".", "-", "+", "e", "0", "1", "x", "tru", "null", "NaN", "Infinity", " ", "\n", "\t",
        "\u{0B}", "\u{0}", "\u{A0}", "\u{FEFF}", "é", "\u{1F600}", "\\u", "\\ud800", ",]", ",}", "a:",
    ]

    static func broken(_ text: String, _ random: inout Random) -> String {
        var scalars = Array(text.unicodeScalars)
        let place = random.number(0...scalars.count)
        switch random.number(0...4) {
        case 0, 1: scalars.insert(contentsOf: Array(random.pick(pieces).unicodeScalars), at: place)
        case 2: scalars.removeSubrange(place..<min(scalars.count, place + random.number(1...4)))
        case 3: scalars.removeSubrange(place...)
        default:
            let end = min(scalars.count, place + random.number(1...12))
            let moved = Array(scalars[place..<end])
            scalars.insert(contentsOf: moved, at: random.number(0...scalars.count))
        }
        var broken = String.UnicodeScalarView()
        broken.append(contentsOf: scalars)
        return String(broken)
    }
}
struct Writer {
    var random: Random

    mutating func document() -> String {
        if random.chance(2) {
            let depth = random.pick([2, 30, 128, 129, 511, 512, 513, 600])
            let object = random.chance(30)
            let open = object ? "{\"a\":" : "["
            let inner = object ? "1" : ""
            return String(repeating: open, count: depth) + inner + String(repeating: object ? "}" : "]", count: depth)
        }
        let top: String
        switch random.number(0...19) {
        case 0...8: top = object(depth: 0)
        case 9...17: top = array(depth: 0)
        default: top = value(depth: 4)
        }
        return space() + top + space()
    }

    private mutating func space() -> String {
        random.chance(75) ? "" : random.pick([" ", "  ", "\n", "\t", "\r\n", " \n "])
    }

    private mutating func object(depth: Int) -> String {
        var names: [String] = []
        let members = (0..<random.number(0...5)).map { _ in
            let name = !names.isEmpty && random.chance(8) ? random.pick(names) : string()
            names.append(name)
            return space() + name + space() + ":" + space() + value(depth: depth + 1) + space()
        }
        return "{" + members.joined(separator: ",") + "}"
    }

    private mutating func array(depth: Int) -> String {
        let count = random.chance(2) ? random.number(20...60) : random.number(0...5)
        return "[" + (0..<count).map { _ in space() + value(depth: depth + 1) + space() }.joined(separator: ",") + "]"
    }

    private mutating func value(depth: Int) -> String {
        switch random.number(0...(depth > 3 ? 13 : 19)) {
        case 0: return "null"
        case 1: return random.pick(["true", "false"])
        case 2...7: return number()
        case 8...13: return string()
        case 14...16: return array(depth: depth)
        default: return object(depth: depth)
        }
    }

    private mutating func digits(_ count: Int) -> String {
        String((0..<count).map { _ in Character(Unicode.Scalar(UInt8(48 + random.number(0...9)))) })
    }

    private mutating func number() -> String {
        if random.chance(30) {
            return random.pick([
                "0", "-0", "-0.0", "0.0", "1", "-1", "0.1", "1.0", "1.10", "1e2", "1E+2", "1e-2", "1e22", "1e23", "1e308", "1e309", "-1e400", "1e-400", "5e-324",
                "2.2250738585072011e-308", "127", "128", "255", "256", "32767", "32768", "65536", "2147483647", "2147483648", "4294967296", "9007199254740993",
                "9223372036854775807", "9223372036854775808", "-9223372036854775808", "-9223372036854775809", "18446744073709551615", "18446744073709551616",
                "3.14159265358979323846", "0.1234567890123456", "1234567890123456", "12345678901234567",
            ])
        }
        var text = random.chance(30) ? "-" : ""
        let length = random.pick([1, 1, 2, 3, 5, 8, 10, 15, 16, 17, 19, 20, 25, 40])
        text += String(Character(Unicode.Scalar(UInt8(49 + random.number(0...8))))) + digits(length - 1)
        if random.chance(30) { text += "." + digits(random.pick([1, 2, 3, 8, 15, 17, 30])) }
        if random.chance(15) { text += random.pick(["e", "E"]) + random.pick(["", "+", "-"]) + digits(random.pick([1, 1, 2, 3])) }
        return text
    }

    private mutating func string() -> String {
        let pieces = [
            "a", "b", "key", "1", "true", "yes", "Y", "t", "null", " ", "é", "e\u{301}", "日本", "\u{1F600}", "%20", "http://a.b/c?d=e#f", "\\\"", "\\\\", "\\/", "\\b", "\\f", "\\n",
            "\\r", "\\t", "\\u0041", "\\u00e9", "\\u2028", "\\u0000", "\\uFFFF", "\\ud83d\\ude00", "\u{7F}", "\u{2029}", "\u{FEFF}", "3.5", "-7", "1e3",
        ]
        var text = (0..<random.number(0...4)).map { _ in random.pick(pieces) }.joined()
        if random.chance(1) { text += random.pick(["\\ud800", "\\udc00", "\\udc00\\ud800", "\\x41", "\\u12", "\t", "\u{1}"]) }
        if random.chance(1) { text = String(repeating: "long ", count: random.number(20...300)) }
        return "\"" + text + "\""
    }
}
}

@Suite struct Probe {
    static func shown(_ object: Any) -> String {
        switch object {
        case let number as NSNumber: return unsafe "\(number is NSDecimalNumber ? "D" : "N")\(String(cString: number.objCType)) \(number.stringValue)"
        case let string as NSString: return "\(((string.copy() as AnyObject) === string) ? "" : "m")\((string as String).unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: "."))"
        case let array as NSArray: return "[" + array.map { shown($0) }.joined(separator: ",") + "]"
        case let members as NSDictionary:
            let names = members.allKeys.compactMap { $0 as? String }
            return "{" + names.map { shown($0) + ":" + shown(members[$0]!) }.sorted().joined(separator: ",") + "}"
        default: return "null"
        }
    }

    static func outcome(_ read: () throws -> Any) -> String {
        do { return shown(try read()) } catch {
            let error = error as NSError
            return "E \(error.userInfo[NSDebugDescriptionErrorKey] ?? "") \(error.userInfo["NSJSONSerializationErrorIndex"] ?? "-")"
        }
    }

    static func apple(_ octets: [UInt8], _ options: JSONSerialization.ReadingOptions = .fragmentsAllowed) -> String {
        outcome { try JSONSerialization.jsonObject(with: Data(octets), options: options) }
    }

    static func here(_ octets: [UInt8], _ options: JSONSerialization.ReadingOptions = .fragmentsAllowed) -> String {
        outcome { try IETF.RFC.`8259`.Value.foundation(text: Data(octets), options: options) }
    }

    static func ranges(_ values: [Int]) -> String {
        var parts: [(Int, Int)] = []
        for value in values {
            if let last = parts.last, last.1 == value - 1 { parts[parts.count - 1].1 = value } else { parts.append((value, value)) }
        }
        return parts.map { $0.0 == $0.1 ? String($0.0, radix: 16) : "\(String($0.0, radix: 16))-\(String($0.1, radix: 16))" }.joined(separator: " ")
    }

    static func kind(_ text: String) -> String {
        let shown = apple([UInt8](text.utf8))
        if shown.hasPrefix("E Number wound") { return "NaN" }
        if shown.hasPrefix("E") { return shown }
        if shown.hasSuffix(" 0") || shown.hasSuffix(" -0") || shown.hasSuffix("inf") { return shown }
        return String(shown.prefix(2))
    }

    static let quote = UInt8(ascii: "\"")
    static func string(_ octets: [UInt8]) -> String { apple([quote] + octets + [quote]) }

    static func numbers(_ lines: inout [String]) {
        for mantissa in ["0", "1", "-1", "9", "123", "170782040992", "12345678901234567", "123456789012345678", "0.1", "0.000001", "-1.5", "0.0"] {
            for sign in ["", "-"] {
                var runs: [(kind: String, from: Int, to: Int)] = []
                for exponent in Array(0...3_300) + Array(stride(from: 3_301, to: 11_000, by: 97)) {
                    let kind = kind("\(mantissa)e\(sign)\(exponent)")
                    if runs.last?.kind == kind { runs[runs.count - 1].to = exponent } else { runs.append((kind, exponent, exponent)) }
                }
                lines.append("N \(mantissa)e\(sign) " + (runs.count > 14 ? "\(runs.count) runs " : "") + runs.prefix(14).map { "\($0.from)-\($0.to):\($0.kind)" }.joined(separator: " "))
            }
        }
        for exponent in ["00", "0005", "00005", "0000000005", "00000000000000005", "0000000000000000000000005", "+0005", "-0005", "-0000000005", "-00000000000000005",
            "32767", "32768", "65535", "65536", "65541", "99999", "100000", "2147483647", "2147483648", "4294967296", "4294967301", "9223372036854775807", "18446744073709551616", "18446744073709551621",
            "-32768", "-65531", "-65536", "-99999", "-2147483648", "-2147483649", "-4294967291", "-4294967296", "-9223372036854775808", "-18446744073709551611", "-18446744073709551616"] {
            lines.append("X e\(exponent) " + ["0", "1", "-1", "12345678901234567"].map { "\($0):\(apple([UInt8]("\($0)e\(exponent)".utf8)).replacingOccurrences(of: "E Number wound up as NaN around line 1, column 0. 0", with: "NaN"))" }.joined(separator: " | "))
        }
    }

    static func octets(_ lines: inout [String]) {
        var single: [String: [Int]] = [:]
        for octet in 0x80...0xFF { single[string([UInt8(octet)]), default: []].append(octet) }
        for (shown, octets) in single.sorted(by: { $0.key < $1.key }) { lines.append("B1 \(ranges(octets)) => \(shown)") }
        let accepted = (0x80...0xFF).filter { !string([UInt8($0)]).hasPrefix("E") }
        for (before, after) in [(1, 0), (0, 1), (1, 1), (7, 7), (15, 0), (16, 0), (31, 31), (200, 200), (5000, 0)] {
            let found = (0x80...0xFF).filter {
                !string([UInt8](repeating: 0x41, count: before) + [UInt8($0)] + [UInt8](repeating: 0x41, count: after)).hasPrefix("E")
            }
            if found != accepted { lines.append("B1 with \(before) before, \(after) after: \(ranges(found))") }
        }
        var pairs: [String: [Int]] = [:]
        for lead in 0x80...0xFF {
            var seconds: [String: [Int]] = [:]
            for second in 0x20...0xFF where second != 0x22 && second != 0x5C {
                let octets = [UInt8(lead), UInt8(second)]
                let shown = string(octets)
                if shown.hasPrefix("E") || String(bytes: octets, encoding: .utf8) != nil { continue }
                let form = shown.replacingOccurrences(of: String(second, radix: 16), with: "2nd")
                seconds[form.count > 30 ? "long" : (second < 0x80 && form.hasSuffix("2nd") ? "fffd.2nd" : form), default: []].append(second)
            }
            pairs[seconds.sorted { $0.key < $1.key }.map { "\($0.key) for \(ranges($0.value))" }.joined(separator: "; "), default: []].append(lead)
        }
        for (shown, leads) in pairs.sorted(by: { $0.value[0] < $1.value[0] }).prefix(30) { lines.append("B2 \(ranges(leads)) => \(shown.prefix(400))") }
        let kinds: [UInt8] = [0x41, 0x80, 0x8F, 0x90, 0x9F, 0xA0, 0xA9, 0xBF, 0xC0, 0xC1, 0xC3, 0xE0, 0xE2, 0xED, 0xEF, 0xF0, 0xF1, 0xF4, 0xF5, 0xF8, 0xFC, 0xFE, 0xFF]
        for length in [3, 4] {
            var count = 0
            var forms: [String: (Int, [UInt8])] = [:]
            var total = 1
            for _ in 0..<length { total *= kinds.count }
            for number in 0..<total {
                var rest = number
                var octets: [UInt8] = []
                for _ in 0..<length { octets.append(kinds[rest % kinds.count]); rest /= kinds.count }
                if String(bytes: octets, encoding: .utf8) != nil { continue }
                let shown = string(octets)
                if shown.hasPrefix("E") { continue }
                count += 1
                let form = octets.map { $0 < 0x80 ? "a" : $0 < 0xC0 ? "c" : String($0, radix: 16) }.joined(separator: " ") + " => "
                    + shown.split(separator: ".").map { $0 == "fffd" || $0 == "41" ? String($0) : "x" }.joined(separator: ".")
                forms[form, default: (0, octets)].0 += 1
            }
            lines.append("B\(length) \(count) accepted, \(forms.count) forms")
            for (form, found) in forms.sorted(by: { $0.key < $1.key }).prefix(45) { lines.append("  \(form) \(found.0) e.g. \(found.1.map { String($0, radix: 16) })") }
        }
    }

    static func errors(_ lines: inout [String]) {
        #if canImport(Darwin)
            for text in ["[1,,]", "", "[1", "\"\\x\""] {
                do { _ = try JSONSerialization.jsonObject(with: Data(text.utf8), options: .fragmentsAllowed) } catch {
                    let error = error as NSError
                    lines.append("R \(text) \(type(of: error)) \(type(of: error.userInfo as NSDictionary)): \(error)")
                    let index = error.userInfo["NSJSONSerializationErrorIndex"]
                    let debug = error.userInfo[NSDebugDescriptionErrorKey]!
                    let literal = NSMutableDictionary()
                    literal[NSDebugDescriptionErrorKey] = debug
                    if let index { literal["NSJSONSerializationErrorIndex"] = index }
                    let turned = NSMutableDictionary()
                    if let index { turned["NSJSONSerializationErrorIndex"] = index }
                    turned[NSDebugDescriptionErrorKey] = debug
                    for (name, dictionary) in [("mutable", literal as NSDictionary), ("turned", turned), ("copied", literal.copy() as! NSDictionary), ("turned copied", turned.copy() as! NSDictionary)] {
                        let made = CFErrorCreate(nil, NSCocoaErrorDomain as CFString, error.code, dictionary as CFDictionary)! as any Error as NSError
                        lines.append("R  \(name) \(type(of: made)) \("\(made)" == "\(error)") ")
                    }
                    let swift = NSError(domain: error.domain, code: error.code, userInfo: literal as? [String: Any])
                    lines.append("R  swift \("\(swift)" == "\(error)") \(swift)")
                }
            }
        #endif
    }

    static func texts(_ slice: Int) -> [String: (Int, String)] {
        var found: [String: (Int, String)] = [:]
        func compare(_ data: Data, _ options: JSONSerialization.ReadingOptions, _ name: String) {
            let octets = [UInt8](data)
            let apple = apple(octets, options)
            let here = here(octets, options)
            guard apple != here else { return }
            func form(_ text: String) -> String {
                text.hasPrefix("E ") ? String(text.prefix(45)).filter { !$0.isNumber } : "read"
            }
            let example = "\(name) options \(options.rawValue) \(octets.count) \(octets.count > 60 ? String(decoding: octets.prefix(90), as: UTF8.self).debugDescription : octets.map { String($0, radix: 16) }.joined(separator: " ")) \(String(decoding: octets.prefix(60), as: UTF8.self).debugDescription) | apple \(apple.prefix(150)) | here \(here.prefix(150))"
            let key = form(apple) + " / " + form(here)
            if let old = found[key] { found[key] = (old.0 + 1, old.1.count <= example.count ? old.1 : example) } else { found[key] = (1, example) }
        }
        for number in stride(from: slice, to: 15_000, by: 4) {
            var random = Random(seed: 1 &* 0x2545_F491_4F6C_DD1D &+ UInt64(number))
            random = Random(seed: random.next())
            var other = random
            compare(First.Document.make(&random), .fragmentsAllowed, "first \(number)")
            let document = Second.Document(&other)
            compare(document.data, JSONSerialization.ReadingOptions(rawValue: document.options & 7), "second \(number)")
        }
        return found
    }

    static func nesting(_ lines: inout [String]) {
        for text in [String(repeating: "[", count: 514) + String(repeating: "]", count: 514), String(repeating: "[", count: 514), String(repeating: "{\"a\":", count: 513) + "[", String(repeating: "[", count: 513) + " x"] {
            lines.append("D \(apple([UInt8](text.utf8)).prefix(120)) | \(here([UInt8](text.utf8)).prefix(120))")
        }
    }

    // Each part is a test of its own, so the parts run side by side; it prints when it ends, on a stack that 513 containers fit in.
    static func deep<Result: Sendable>(_ part: @escaping @Sendable () -> Result) async -> Result {
        await withCheckedContinuation { (done: CheckedContinuation<Result, Never>) in
            let thread = Thread { done.resume(returning: part()) }
            thread.stackSize = 256 << 20
            thread.start()
        }
    }

    static func show(_ lines: [String]) {
        FileHandle.standardError.write(Data((lines.joined(separator: "\n") + "\n").utf8))
        Issue.record("The probe is red on purpose")
    }

    static func run(_ part: @escaping @Sendable (inout [String]) -> Void) async {
        show(await deep { var lines: [String] = []; part(&lines); return lines })
    }

    @Test func partErrors() async { await Self.run { Self.errors(&$0) } }
    @Test func partNesting() async { await Self.run { Self.nesting(&$0) } }
    @Test func partNumbers() async { await Self.run { Self.numbers(&$0) } }
    @Test func partOctets() async { await Self.run { Self.octets(&$0) } }
    @Test func partTexts() async {
        let found = await withTaskGroup(of: [String: (Int, String)].self) { group in
            for slice in 0..<4 { group.addTask { await Self.deep { Self.texts(slice) } } }
            return await group.reduce(into: [:]) { all, part in
                all.merge(part) { ($0.0 + $1.0, $0.1.count <= $1.1.count ? $0.1 : $1.1) }
            }
        }
        Self.show(found.sorted { $0.value.0 > $1.value.0 }.prefix(40).map { "T \($0.value.0) x \($0.key)\n      \($0.value.1)" })
    }
}
