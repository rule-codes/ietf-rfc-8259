import Foundation
import IETF_RFC_8259
import IETF_RFC_8259_Foundation_Integration
import Testing

extension IETF.RFC.`8259`.Value {
    @Suite struct `Foundation objects` {

        private static let numbersFoundationCaches = (Int64(-1)...12).map { NSNumber(value: $0) }

        init() { _ = Self.numbersFoundationCaches }

        private static func shown(_ object: Any) -> String {
            switch object {
            case let number as NSNumber:
                return unsafe "\(number is NSDecimalNumber) \(String(cString: number.objCType)) \(number.stringValue)"

            case let string as String:
                return "\(string.unicodeScalars.map(\.value))"

            case let array as [Any]:
                return "[" + array.map { shown($0) }.joined(separator: ",") + "]"

            case let dictionary as [String: Any]:
                return "{" + dictionary.keys.sorted().map { "\($0):\(shown(dictionary[$0]!))" }.joined(separator: ",") + "}"

            default:
                return "\(object is NSNull)"
            }
        }

        private static func expectAgreement(_ data: Data) throws {
            guard let object = IETF.RFC.`8259`.Value(utf8: data)?.foundation else { return }
            let expected = try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)
            #expect(shown(object) == shown(expected))
        }

        @Test(arguments: [
            "0", "-0", "-0.0", "1", "1.0", "1.5", "0.1", "1.10", "1e2", "1e22", "1e23", "1E400", "-1e400", "1e-400",
            "5e-324", "2.2250738585072011e-308", "1234567890123456", "12345678901234567", "0.12345678901234",
            "0.123456789012345", "9223372036854775807", "18446744073709551615", "01", "+1", ".5", "1.", "1e", "-",
            "0x10", "NaN",
        ])
        func `a number given is the one Foundation reads`(_ number: String) throws {
            try Self.expectAgreement(Data("[\(number)]".utf8))
            try Self.expectAgreement(Data(number.utf8))
        }

        @Test(arguments: [
            "", " ", "{}", "[]", "\"x\"", "1", "null", "true", "[true,false,null]", "[1,]", "{\"a\":1,}", "[1 2]",
            "[1]x", "[1] \n", "[tru]", "{a:1}", "['a']", "//c\n[1]", "[1]\0", "\u{FEFF}[1]", "\u{0B}[1]",
            #"["\ud800"]"#, #"["\ud83d\ude00"]"#, #"["\udc00\ud800"]"#, #"["\u0000"]"#, #"["\x"]"#, #"["\/"]"#,
            "[\"a\tb\"]", "[\"\u{7F}\"]", "[\"é\u{301}\"]", #"{"a":{"b":[1,{"c":"d"}]}}"#,
        ])
        func `a text given is read as Foundation reads it`(_ text: String) throws {
            try Self.expectAgreement(Data(text.utf8))
        }

        @Test(arguments: ["{\"a\":1,\"a\":2}", "{\"é\":1,\"e\u{301}\":2}", "[12345678901234567]"])
        func `a text where Foundation chooses gives no objects`(_ text: String) throws {
            let value = try #require(IETF.RFC.`8259`.Value(utf8: Data(text.utf8)))
            #expect(value.foundation == nil)
        }

        @Test(arguments: [[0xFF], [0xC0, 0x80], [0xED, 0xA0, 0x80]] as [[UInt8]])
        func `octets that are no UTF-8 are no value`(_ octets: [UInt8]) {
            #expect(IETF.RFC.`8259`.Value(utf8: Data([0x5B, 0x22] + octets + [0x22, 0x5D])) == nil)
        }

        @Test func `a fragment is read`() throws {
            let value = try #require(IETF.RFC.`8259`.Value(utf8: Data("\"x\"".utf8)))
            #expect(value.foundation as? String == "x")
        }

        @Test(arguments: [
            "{}", "[]", "[[],{}]", "[1,[2,[3,[]]],{}]", #"{"a":[{"b":1,"c":[true,null]}],"d":{}}"#,
            #"["\n\u00e9\ud83d\ude00x"]"#, #"{"\u0061":"é"}"#, " [ 1 , \"two\" ] ",
        ])
        func `a container read straight from tokens is the one Foundation reads`(_ text: String) throws {
            let object = try #require(IETF.RFC.`8259`.Value.foundation(utf8: Data(text.utf8)))
            #expect(Self.shown(object) == Self.shown(try JSONSerialization.jsonObject(with: Data(text.utf8))))
        }

        @Test(arguments: [
            "", "1", "\"x\"", "[1,]", "{\"a\":1,}", "[1 2]", "[1]x", "[1][1]", "[}", "{]", "[", "]", "[[1]", "{\"a\"}",
            "{\"a\":}", "{1:2}", "[:]", "[,1]", "{\"a\":1,\"a\":2}", "{\"é\":1,\"e\u{301}\":2}", "[12345678901234567]",
            "[1e400]", #"["\ud800"]"#, #"["\udc00\ud800"]"#, "\u{FEFF}[1]", "[\"a\tb\"]", "[01]",
        ])
        func `a text where Foundation chooses or refuses gives no container`(_ text: String) {
            #expect(IETF.RFC.`8259`.Value.foundation(utf8: Data(text.utf8)) == nil)
        }

        @Test func `null and booleans are the objects Foundation makes`() throws {
            let value: IETF.RFC.`8259`.Value = [nil, true, false]
            let objects = try #require(value.foundation as? [Any])
            #expect(objects.count == 3)
            #expect(objects[0] is NSNull)
            #expect(objects[1] as? NSNumber == NSNumber(value: true))
            #expect(objects[2] as? NSNumber == NSNumber(value: false))
        }

        @Test func `an integer past Int64 is the number Foundation reads`() throws {
            let number = IETF.RFC.`8259`.Number(UInt64(9_999_999_999_999_999))
            #expect(number.foundation == NSNumber(value: 9_999_999_999_999_999))
            let parsed = IETF.RFC.`8259`.Number(unchecked: .unsigned(7), original: number.original)
            #expect(parsed.foundation == NSNumber(value: 7))
        }

        @Test func `nesting ends at the reader's limit`() {
            let text = { (depth: Int) in Data((String(repeating: "[", count: depth) + String(repeating: "]", count: depth)).utf8) }
            #expect(IETF.RFC.`8259`.Value.foundation(utf8: text(512)) != nil)
            #expect(IETF.RFC.`8259`.Value.foundation(utf8: text(513)) == nil)
        }

        private static let examples = [
            #"{"Image":{"Width":800,"Height":600,"Title":"View from 15th Floor","IDs":[116,943,234,38793]}}"#,
            #"[{"precision":"zip","Latitude":37.7668,"City":"SAN FRANCISCO"}]"#,
            #"["é€😀"]"#, "[]", "{}",
        ]

        private static let encodings: [String.Encoding] = [
            .utf8, .utf16BigEndian, .utf16LittleEndian, .utf32BigEndian, .utf32LittleEndian,
        ]

        private static func mark(_ encoding: String.Encoding) -> Data {
            "\u{FEFF}".data(using: encoding)!
        }

        @Test(arguments: examples)
        func `a text in another encoding is read as Foundation reads it`(_ text: String) throws {
            for encoding in Self.encodings {
                let plain = try #require(text.data(using: encoding))
                let marked = encoding == .utf8 ? plain : Self.mark(encoding) + plain
                for data in [plain, marked] {
                    let object = try #require(IETF.RFC.`8259`.Value.foundation(text: data))
                    #if canImport(Darwin)
                        do {
                            let expected = try JSONSerialization.jsonObject(with: data)
                            #expect(Self.shown(object) == Self.shown(expected))
                        } catch {}
                    #else
                        #expect(Self.shown(object) == Self.shown(try JSONSerialization.jsonObject(with: data)))
                    #endif
                    let value = try #require(IETF.RFC.`8259`.Value(text: data)?.foundation)
                    #expect(Self.shown(value) == Self.shown(object))
                }
            }
        }

        @Test(
            arguments: [
                [0x00, 0x5B, 0x00], [0x5B, 0x00, 0x5D], [0xFF, 0xFE, 0x5B, 0x00, 0x00, 0xD8, 0x5D, 0x00],
                [0x00, 0x00, 0x00, 0x5B, 0x00, 0x11, 0x00, 0x00], [0x00, 0x00, 0x00, 0x5B, 0x00],
            ] as [[UInt8]]
        )
        func `a broken text in another encoding gives nothing`(_ octets: [UInt8]) {
            #expect(IETF.RFC.`8259`.Value.foundation(text: Data(octets)) == nil)
            #expect(IETF.RFC.`8259`.Value(text: Data(octets)) == nil)
        }
    }
}
