import Foundation
import IETF_RFC_8259
import IETF_RFC_8259_Foundation_Integration
import Testing

extension IETF.RFC.`8259`.Value {
    @Suite struct `Foundation reading` {

        private static func shown(_ object: Any) -> String {
            switch object {
            case let array as NSMutableArray:
                return "mutable [" + array.map { shown($0) }.joined(separator: ",") + "]"

            case let dictionary as NSMutableDictionary:
                return "mutable " + members(dictionary as? [String: Any] ?? [:])

            case let string as NSString:
                let mutable = (string.copy() as AnyObject) === string ? "" : "mutable "
                return "\(mutable)\(Swift.Array((string as String).utf8))"

            case let number as NSNumber:
                return unsafe "\(number is NSDecimalNumber) \(String(cString: number.objCType)) \(number.stringValue)"

            case let array as [Any]:
                return "[" + array.map { shown($0) }.joined(separator: ",") + "]"

            case let dictionary as [String: Any]:
                return members(dictionary)

            default:
                return "\(object is NSNull)"
            }
        }

        private static func members(_ members: [String: Any]) -> String {
            "{" + members.keys.sorted().map { "\($0):\(shown(members[$0]!))" }.joined(separator: ",") + "}"
        }

        private static func outcome(_ read: () throws -> Any) -> String {
            do throws(any Swift.Error) {
                return shown(try read())
            } catch {
                let error = error as NSError
                return "\(error.domain) \(error.code) \(error.userInfo[NSDebugDescriptionErrorKey] ?? "")"
                    + " \(error.userInfo["NSJSONSerializationErrorIndex"] ?? "-")"
            }
        }

        private static let options: [JSONSerialization.ReadingOptions] = [
            [], .fragmentsAllowed, .mutableContainers, [.mutableLeaves, .fragmentsAllowed],
        ]

        private static func disagreements(_ data: Data) -> [String] {
            options.compactMap { options in
                let expected = outcome { try JSONSerialization.jsonObject(with: data, options: options) }
                let given = outcome { try IETF.RFC.`8259`.Value.foundation(text: data, options: options) }
                return expected == given
                    ? nil : "\([UInt8](data)) \(options.rawValue): Foundation \(expected), here \(given)"
            }
        }

        @Test(arguments: [
            #"{"a":1,"a":2}"#, #"{"é":1,"é":2}"#, #"{"a":{"b":1,"b":[2]},"c":3}"#, #"{"a":1e400,"a":2}"#,
        ])
        func `a name given twice keeps what Foundation keeps`(_ text: String) {
            #expect(Self.disagreements(Data(text.utf8)) == [])
        }

        @Test(arguments: [
            "12345678901234567", "-9223372036854775808", "-9223372036854775809", "18446744073709551615",
            "18446744073709551616", "3.141592653589793238462643383279", "1.0000000000000000000000001e127",
            "1.0000000000000000000000001e128", "1.0000000000000000000000001E5", "123456789012345678E2",
            "-0.00000000000000000000000000000000000000000000000001", "1E400", "1.7976931348623159e308",
            "100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000",
        ])
        func `a number of 17 characters or more is the one Foundation reads`(_ number: String) {
            #expect(Self.disagreements(Data("[\(number)]".utf8)) == [])
            #expect(Self.disagreements(Data(number.utf8)) == [])
        }

        @Test(arguments: ["[1,]", #"{"a":1,}"#, "[[],]", "[1,,]", "[,]", "{,}", #"{"a":1,,}"#, "[1, ]"])
        func `a comma before the end is taken as Foundation takes it`(_ text: String) {
            #expect(Self.disagreements(Data(text.utf8)) == [])
        }

        @Test(arguments: [
            "", " ", "1", "\"x\"", "null", "true", "tru", "trux", "[tru]", "nul]", "[1 2]", "[1]x", "[1][1]", "[}",
            "{]", "[", "]", "[[1]", "{\"a\"}", "{\"a\":}", "{1:2}", "{a:1}", "[:]", "[,1]", "[01]", "[-]", "[1.]",
            "[1e]", "[1e+]", "[.5]", "[+1]", "-", "1.", "01", "[\"a\tb\"]", "[\"a", "[\"\\", #"["\x"]"#,
            #"["\u12"]"#, #"["\u12xz"]"#, #"["\ud800"]"#, #"["\ud800\n"]"#, #"["\ud800\u0041"]"#,
            #"["\udc00"]"#, "\u{FEFF}[1]", "\u{FEFF}", "\u{FEFF} ", "\u{FEFF}x", "\u{FEFF}[", "\u{FEFF}[1,,]", "\u{0B}[1]", "[1]\0", "NaN", "{\"a\" 1}",
        ])
        func `a refused text gives Foundation's error`(_ text: String) {
            #expect(Self.disagreements(Data(text.utf8)) == [])
        }

        @Test(arguments: [#"["é€😀"]"#, "[]", "{}", "1", #"{"a":1,"a":2}"#])
        func `a text in another encoding is read or refused as Foundation does`(_ text: String) throws {
            let encodings: [String.Encoding] = [
                .utf8, .utf16BigEndian, .utf16LittleEndian, .utf32BigEndian, .utf32LittleEndian,
            ]
            for encoding in encodings {
                let plain = try #require(text.data(using: encoding))
                let mark = try #require("\u{FEFF}".data(using: encoding))
                #expect(Self.disagreements(plain) == [])
                #expect(Self.disagreements(mark + plain) == [])
            }
        }

        @Test(
            arguments: [
                [0xFF, 0xFE], [0xFE, 0xFF], [0xFF, 0xFE, 0x31], [0xFF, 0xFE, 0x31, 0x00, 0x32], [0xFF, 0xFE, 0x00, 0xD8],
                [0x00, 0x00, 0xFE, 0xFF], [0x00, 0x00, 0xFE, 0xFF, 0x31], [0x00, 0x00, 0xFE, 0xFF, 0x00, 0x11, 0x00, 0x00],
                [0x00, 0x00, 0x00, 0x31], [0x31, 0x00, 0x00, 0x00], [0x5B, 0x00, 0x5D, 0x00], [0x5B, 0x00, 0x5D, 0x00, 0x00],
            ] as [[UInt8]]
        )
        func `a short or broken UTF-16 or UTF-32 text is taken as Foundation takes it`(_ octets: [UInt8]) {
            #expect(Self.disagreements(Data(octets)) == [])
        }

        @Test(arguments: [
            #"["\x"#, #"["\x""#, #""\x"#, #"["\x\"]"#, "[\"\\x\u{01}\"]", #"["\u12"#, #"{"a\x":1}"#, "-1e400",
            "[-1.8e308]", "[-12345678901234567e400]", "[-1234567890123456789e400]",
            "[1e0005]", "[1e00005]", "[1e-999]", "[1e-1000]", #"["\ud83dude00"]"#, #"["\ud83dude007"]"#, "{\"\\u\":-6}\n",
        ])
        func `an unterminated string or a number too small is taken as Foundation takes it`(_ text: String) {
            #expect(Self.disagreements(Data(text.utf8)) == [])
        }

        @Test(
            arguments: [
                [0xFF, 0x5C, 0x78], [0x5C, 0x78, 0xFF], [0xA9], [0x41, 0xA9], [0xC3], [0xC0, 0x80], [0xED, 0xA0, 0x80],
                [0xFF, 0x0A],
            ] as [[UInt8]]
        )
        func `a string that is no UTF-8 is taken as Foundation takes it`(_ octets: [UInt8]) {
            #expect(Self.disagreements(Data([0x5B, 0x22] + octets + [0x22, 0x5D])) == [])
        }

        @Test(arguments: [
            #"["a","a",""]"#, #"{"a":"a","b":"zz"}"#, #"["é","é","é\n","é\n"]"#, #"[{"k":"v"},{"k":"v"}]"#,
        ])
        func `a string is mutable where Foundation's is`(_ text: String) {
            #expect(Self.disagreements(Data(text.utf8)) == [])
        }

        private static func depth(_ read: () throws -> Any) -> String {
            do throws(any Swift.Error) {
                var object = try read()
                var depth = 1
                while let inner = (object as? NSArray)?.firstObject {
                    object = inner
                    depth += 1
                }
                return "read \(depth)"
            } catch {
                return outcome { throw error }
            }
        }

        @Test func `nesting ends where Foundation's ends`() {
            for depth in [512, 513, 514] {
                let data = Data((String(repeating: "[", count: depth) + String(repeating: "]", count: depth)).utf8)
                let expected = Self.depth { try JSONSerialization.jsonObject(with: data) }
                let given = Self.depth { try IETF.RFC.`8259`.Value.foundation(text: data, options: []) }
                #expect(given == expected)
            }
        }

        #if canImport(Darwin)
            @Test(arguments: ["[\"\u{FEFF}\"]", "[\"\u{FEFF}a\",\"a\"]", "[\"\",\"\u{FEFF}\"]"])
            func `a byte-order mark that starts a string is left out as Apple leaves it out`(_ text: String) {
                #expect(Self.disagreements(Data(text.utf8)) == [])
            }

            @Test(arguments: [
                #"["c95","c95"]"#, #"["c95","d7","c95"]"#, #"["c95",{"d7":1},"c95"]"#,
                #"["c95","\u00647","c95"]"#, #"["c95","","c95"]"#, #"["c95","d8","c95"]"#,
                #"["c95","d7","c95","c95"]"#, #"[{"c95":1},"c95"]"#,
                #"["m29",{"":1},"m29"]"#, #"["é","x\n","é"]"#, #"["é",{"x\u0041":"é"}]"#,
                #"["abcdefg","\nabcdefg\n","abcdefg"]"#, #"["abc","abc\ud83d\ude00","abc"]"#,
                #"["a","\n日本\na","a"]"#, #"["a","\na","a"]"#, #"["é","é\n","é"]"#,
            ])
            func `a repeated string is mutable until another takes its slot`(_ text: String) {
                #expect(Self.disagreements(Data(text.utf8)) == [])
            }

            @Test(arguments: ["[1,,]", "[1", "", #"["\x"]"#, "[[[1 2]]]"])
            func `an error is described as Foundation's is`(_ text: String) {
                let data = Data(text.utf8)
                let expected = #expect(throws: (any Swift.Error).self) {
                    try JSONSerialization.jsonObject(with: data)
                }
                let given = #expect(throws: (any Swift.Error).self) {
                    try IETF.RFC.`8259`.Value.foundation(text: data, options: [])
                }
                #expect(given.map { "\($0 as NSError)" } == expected.map { "\($0 as NSError)" })
            }
        #endif

        @Test(arguments: [
            #"{"Image":{"Width":800,"Height":600,"Title":"View from 15th Floor","Thumbnail":{"Url":"http://www.example.com/image/481989943","Height":125,"Width":100},"Animated":false,"IDs":[116,943,234,38793]}}"#,
            #"[{"precision":"zip","Latitude":37.7668,"Longitude":-122.3959,"Address":"","City":"SAN FRANCISCO","State":"CA","Zip":"94107","Country":"US"},{"precision":"zip","Latitude":37.371991,"Longitude":-122.026020,"Address":"","City":"SUNNYVALE","State":"CA","Zip":"94085","Country":"US"}]"#,
            #""Hello world!""#, "42", "true",
        ])
        func `the examples of RFC 8259 are read as Foundation reads them`(_ text: String) {
            #expect(Self.disagreements(Data(text.utf8)) == [])
        }

        #if !canImport(Darwin)
            @Test(arguments: [
                #"["\"\\\/\b\f\n\r\t"]"#, #"["\u00e9\uD83D\uDE00"]"#, #"["\"#, #"["\ud83d"#, #"["\ud83d\"#, #"["\ud83d\u"#,
                #"["\ud83dab"]"#, #"["\ud83dxude00"]"#, #"{"a":[1e400]}"#, #"[{"a":1e400}]"#, #"["\ud83d\u0041"]"#, #"["\ude00"]"#, #"["\u12"#, #"["\u12x4"]"#,
            ])
            func `an escape is read or refused as Foundation does`(_ text: String) {
                #expect(Self.disagreements(Data(text.utf8)) == [])
            }
        #endif

        @Test func `random numbers are the ones Foundation reads`() {
            var generator = Generator()
            var found: [String] = []
            for _ in 0..<5_000 where found.count < 10 {
                var number = generator.next(2) == 0 ? "-" : ""
                number += String(1 + generator.next(9))
                for _ in 0..<generator.next(45) { number += String(generator.next(10)) }
                if generator.next(2) == 0 {
                    number += "."
                    for _ in 0...generator.next(40) { number += String(generator.next(10)) }
                }
                if generator.next(2) == 0 {
                    number += ["e", "E", "e-", "e+"][generator.next(4)] + String(generator.next(400))
                }
                found += Self.disagreements(Data("[\(number)]".utf8))
            }
            #expect(found == [])
        }

        private struct Generator {
            private var state: UInt64 = 0x9E37_79B9_7F4A_7C15

            mutating func next(_ bound: Int) -> Int {
                state ^= state << 13
                state ^= state >> 7
                state ^= state << 17
                return Int(state % UInt64(bound))
            }
        }

        private static let pieces: [[UInt8]] =
            [
                "[", "]", "{", "}", ",", ":", "\"", "\\", "u", "d800", "dc00", "0041", "a", "é", "1", "0", "9",
                "-", "+", ".", "e", "E", " ", "\n", "\t", "true", "fals", "null", "\"k\":", "12345678901234567",
                "\u{FEFF}",
            ].map { [UInt8]($0.utf8) } + [[0xFF], [0xC3], [0x80], [0x00], [0x1F], [0xFF, 0xFE], [0xFE, 0xFF]]

        @Test func `random texts are read as Foundation reads them`() {
            var generator = Generator()
            var found: [String] = []
            for _ in 0..<30_000 where found.count < 10 {
                var octets: [UInt8] = generator.next(2) == 0 ? [] : [UInt8(ascii: generator.next(2) == 0 ? "[" : "{")]
                for _ in 0..<generator.next(12) { octets += Self.pieces[generator.next(Self.pieces.count)] }
                if generator.next(2) == 0 { octets.append(UInt8(ascii: generator.next(2) == 0 ? "]" : "}")) }
                found += Self.disagreements(Data(octets))
            }
            #expect(found == [])
        }
    }
}
