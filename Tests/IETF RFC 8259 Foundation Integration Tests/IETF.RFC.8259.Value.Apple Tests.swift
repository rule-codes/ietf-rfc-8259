import Foundation
import IETF_RFC_8259
import Testing

@testable import IETF_RFC_8259_Foundation_Integration

extension IETF.RFC.`8259`.Value.Apple {
    @Suite struct Test {

        private static func outcome(
            _ octets: [UInt8],
            _ options: JSONSerialization.ReadingOptions = []
        ) -> String {
            do throws(NSError) {
                let object = try IETF.RFC.`8259`.Value.Apple.object(
                    of: Data(octets),
                    options: options
                )
                return "read \(shown(object))"
            } catch {
                return "\(error.userInfo[NSDebugDescriptionErrorKey] ?? "")"
            }
        }

        private static func shown(_ object: Any) -> String {
            switch object {
            case let number as NSDecimalNumber:
                return "decimal \(number.stringValue)"

            case let number as NSNumber:
                return unsafe String(cString: number.objCType) == "d"
                    ? "double \(number.doubleValue)" : "integer \(number.stringValue)"

            case let array as NSArray:
                return "[" + array.map { shown($0) }.joined(separator: ",") + "]"

            case let members as NSDictionary:
                let names = members.allKeys.compactMap { $0 as? String }.sorted()
                return "{" + names.map { "\($0):\(shown(members[$0]!))" }.joined(separator: ",") + "}"

            default:
                return "\(object)"
            }
        }

        @Test(arguments: [
            ("[01]", "Number with leading zero around line 1, column 2."),
            ("[-]", "Number with minus sign but no digits around line 1, column 2."),
            ("[1.]", "Number with decimal point but no additional digits around line 1, column 3."),
            ("[1e]", "Number with 'e' but no additional digits around line 1, column 3."),
            ("[1e", "Number with exponent followed by EoF around line 1, column 2."),
            ("[1e+]", "Number with '+' or '-' but no additional digits around line 1, column 4."),
            ("[1a]", "Badly formed array around line 1, column 2."),
            ("{\"a\":1 2}", "Badly formed object around line 1, column 7."),
            ("[1,,]", "Invalid value around line 1, column 3."),
            ("{\"a\":1,,}", "No string key for value in object around line 1, column 7."),
            ("{\"a\" 1}", "No value for key in object around line 1, column 5."),
            ("[", "Unexpected end of file during JSON parse. around line 1, column 0."),
            ("[1,", "Unexpected end of file during JSON parse. around line 1, column 2."),
            ("[1, ", "Unexpected end of file around line 1, column 4."),
            ("[[]", "Unexpected end of file around line 1, column 3."),
            ("[tr", "Unexpected end of file during JSON parse. around line 1, column 1."),
            ("[nul]", "Something looked like a 'null' but wasn't around line 1, column 1."),
            ("[]x", "Garbage at end around line 1, column 2."),
            ("\n\n", "JSON text did not have any content around line 3, column 0."),
            ("[\r1\r x]", "Badly formed array around line 3, column 1."),
            ("[\r\n x]", "Invalid value around line 2, column 1."),
            ("{\"", "Unexpected end of file during string parse around line 1, column 1."),
            ("[\"a", "Unterminated string around line 1, column 1."),
            ("[\"\\u12\"]", "Unterminated string around line 1, column 1."),
            ("[\"\\u12xz\"]", "Invalid hex digit in unicode escape sequence around line 1, column 6."),
            (
                "[\"\\udc00\"]",
                "Unable to convert hex escape sequence (no high character) to UTF8-encoded character. around line 1, column 2."
            ),
            (
                "[\"\\ud800\\u0041\"]",
                "Invalid surrogate pair in unicode escape sequence around line 1, column 2."
            ),
            ("[\"é\n", "Unescaped control character around line 1, column 4."),
            ("[1E400]", "Number wound up as NaN around line 1, column 1."),
            (
                "1",
                "JSON text did not start with array or object and option to allow fragments not set. around line 1, column 0."
            ),
            ("", "Unable to parse empty data."),
        ])
        func `a refused text gives the error Apple's reader gives`(text: String, error: String) {
            #expect(Self.outcome([UInt8](text.utf8)) == error)
        }

        @Test(arguments: [
            ("[1,]", "read [integer 1]"),
            ("{\"a\":1,}", "read {a:integer 1}"),
            ("{\"a\":1,\"a\":2}", "read {a:integer 1}"),
            ("[18446744073709551615]", "read [integer 18446744073709551615]"),
            ("[18446744073709551616]", "read [decimal 18446744073709551616]"),
            ("[0.12345678901234567]", "read [double 0.12345678901234566]"),
            ("[12345678901234567.5]", "read [decimal 12345678901234567.5]"),
            ("[-0.0]", "read [double -0.0]"),
            ("[-9223372036854775808]", "read [integer -9223372036854775808]"),
            ("[-9223372036854775809]", "read [decimal -9223372036854775809]"),
            ("[true,false,null]", "read [integer 1,integer 0,<null>]"),
            (#"["\"\\\/\b\f\n\r\t\u00e9\uD83D\uDE00a"]"#, "read [\"\\/\u{08}\u{0C}\n\r\té😀a]"),
            ("[[1],{\"a\":[]}]", "read [[integer 1],{a:[]}]"),
            ("[1.5e3]", "read [double 1500.0]"),
        ])
        func `a text is read as Apple's reader reads it`(text: String, object: String) {
            #expect(Self.outcome([UInt8](text.utf8)) == object)
        }

        @Test(
            arguments: [
                ([], false), (.mutableContainers, true), (.mutableLeaves, false),
            ] as [(JSONSerialization.ReadingOptions, Bool)]
        )
        func `a container is mutable where that is asked`(options: JSONSerialization.ReadingOptions, isMutable: Bool) throws {
            let array = try IETF.RFC.`8259`.Value.Apple.object(of: Data("[1]".utf8), options: options)
            #expect((array is NSMutableArray) == isMutable)
            let members = try IETF.RFC.`8259`.Value.Apple.object(of: Data(#"{"a":1}"#.utf8), options: options)
            #expect((members is NSMutableDictionary) == isMutable)
        }

        @Test func `a string with an escape is mutable where that is asked`() throws {
            let leaf = { (text: String, options: JSONSerialization.ReadingOptions) in
                try IETF.RFC.`8259`.Value.Apple.object(of: Data(text.utf8), options: options.union(.fragmentsAllowed))
            }
            #expect(try leaf(#""a\n""#, .mutableLeaves) is NSMutableString)
            #expect(try leaf(#""""#, .mutableLeaves) is NSMutableString)
            #expect(try !(leaf(#""a""#, .mutableLeaves) is NSMutableString))
            #expect(try !(leaf(#""a\n""#, []) is NSMutableString))
        }

        @Test func `a string is repeated until another takes its slot`() throws {
            let octets = [UInt8](#"["a\u0041","b","a\u0041",""]"#.utf8)
            var reading = IETF.RFC.`8259`.Value.Apple(octets, from: 0, options: [])
            let texts = [2..<9, 12..<13, 16..<23, 26..<26].map { reading.isRepeated($0) }
            #expect(texts == [false, false, true, true])
            var shared = IETF.RFC.`8259`.Value.Apple([UInt8]("c95d7c95d8c95".utf8), from: 0, options: [])
            #expect([0..<3, 3..<5, 5..<8, 8..<10, 10..<13].map { shared.isRepeated($0) } == [false, false, false, false, true])
        }

        @Test(
            arguments: [
                ("a", 0xE40C_292C), ("foobar", 0xBF9C_F968),
                (#"a\n"#, 0x6F25_3B50), (#"a\u0041b"#, 0x299C_2FB6),
            ] as [(String, UInt32)]
        )
        func `a string's hash is FNV-1a over the first octet of each escape`(text: String, hash: UInt32) {
            #expect(IETF.RFC.`8259`.Value.Apple.hash(of: [UInt8](text.utf8)) == hash)
        }

        @Test func `a name counts for the strings after it only where leaves are mutable`() throws {
            for (options, isRepeated) in [(.mutableLeaves, true), ([], false)] as [(JSONSerialization.ReadingOptions, Bool)] {
                var reading = IETF.RFC.`8259`.Value.Apple([UInt8](#"{"a":1}"#.utf8), from: 0, options: options)
                _ = try reading.value()
                let given = reading.isRepeated(2..<3)
                #expect(given == isRepeated)
            }
        }

        @Test func `an escape that is refused goes before an octet that is no UTF-8`() {
            let text = [UInt8]("[\"".utf8) + [0xFF] + [UInt8]("\\x\"]".utf8)
            #expect(Self.outcome(text) == "Invalid escape sequence around line 1, column 3.")
        }

        @Test(arguments: [("[", "[", 513), ("{\"a\":", "[", 2565), ("{\"a\":", "{", 2565)])
        func `the container that would be number 514 is refused`(open: String, last: String, column: Int) {
            let text = String(repeating: open, count: 513)
            #expect(
                Self.outcome([UInt8]((text + last).utf8))
                    == "Too many nested arrays or dictionaries around line 1, column \(column)."
            )
            #expect(!Self.outcome([UInt8](text.utf8)).hasPrefix("Too many"))
        }

        @Test(arguments: [("1", ""), ("x", ""), (" ", "1"), ("\"", "")])
        func `no value is read in container 513`(value: String, spaced: String) {
            let text = String(repeating: "[", count: 513) + value + spaced
            let column = value == " " ? 514 : 513
            #expect(
                Self.outcome([UInt8](text.utf8))
                    == "Too many nested arrays or dictionaries around line 1, column \(column)."
            )
        }

        @Test(arguments: [
            ("[1e0005]", "read [double 100000.0]"),
            ("[1e00005]", "Number wound up as NaN around line 1, column 1."),
            ("[1e-0005]", "Number wound up as NaN around line 1, column 1."),
            ("[1e-999]", "read [double 0.0]"),
            ("[0e10091]", "Number wound up as NaN around line 1, column 1."),
            ("[1e-4030x", "Number wound up as NaN around line 1, column 1."),
        ])
        func `an exponent has at most four characters`(text: String, expected: String) {
            #expect(Self.outcome([UInt8](text.utf8)) == expected)
        }

        @Test(arguments: [
            (#"["\ud83dude00"]"#, "Unexpected end of file during string parse"),
            (#"["\ud83dude007"]"#, "Missing low code point in surrogate pair around line 1, column 2."),
            (#"["\ud833d\ude00"]"#, "Missing low code point in surrogate pair around line 1, column 2."),
        ])
        func `a missing low surrogate is named by what is left`(text: String, start: String) {
            #expect(Self.outcome([UInt8](text.utf8)).hasPrefix(start))
        }

        @Test(arguments: [
            ("{\"\\u\":-6}\n", "Unescaped control character around line 1, column 9."),
            ("[\"\\u00\u{0}0a\"]", "Invalid hex digit in unicode escape sequence around line 1, column 6."),
            ("[\"\\u [ \"\\u", "Unterminated string around line 1, column 1."),
            ("[\"\\\n]\nx\"]", "Unescaped control character around line 1, column 5."),
            (" \n{\"\\u0:\r\n255\t0e9\":1}", "Unescaped control character around line 2, column 11."),
        ])
        func `the end of a string is sought past the four digits of an escape`(
            text: String,
            expected: String
        ) {
            #expect(Self.outcome([UInt8](text.utf8)) == expected)
        }

        @Test(
            arguments: [
                ([0xA9], "read [\u{FFFD}]"), ([0x61, 0xA9, 0xC3, 0xA9], "read [a\u{FFFD}é]"),
                ([0xA9, 0x80], "Unable to convert data to string around line 1, column 1."),
                ([0xE2, 0xA9], "Unable to convert data to string around line 1, column 1."),
                ([0xF0, 0x90, 0xA9], "Unable to convert data to string around line 1, column 1."),
            ] as [([UInt8], String)]
        )
        func `a lone octet A9 is read as a replacement character`(octets: [UInt8], expected: String) {
            #expect(Self.outcome([0x5B, 0x22] + octets + [0x22, 0x5D]) == expected)
        }

        @Test(
            arguments: [
                ([0x00, 0x5B, 0x00, 0x5D], "JSON text did not start"),
                ([0x5B, 0x00, 0x5D, 0x00], "Invalid value around line 1, column 1."),
                ([0xFF, 0xFE, 0x00, 0x00, 0x5B, 0x00, 0x00, 0x00], "JSON text did not start"),
                ([0x00, 0x00, 0x00, 0x5B, 0x00, 0x00, 0x00, 0x5D], "read []"),
                ([0x00, 0x00, 0xFE, 0xFF, 0x00, 0x00, 0x00, 0x5B, 0x00, 0x00, 0x00, 0x5D], "read []"),
                ([0x5B, 0x00, 0x5D, 0x00, 0x20, 0x00], "read []"),
                ([0xEF, 0xBB, 0xBF, 0x5B, 0x78], "Invalid value around line 1, column 4."),
                ([0x00, 0x5B, 0x00, 0x00, 0x5D, 0x00], "JSON text did not start"),
                ([0xFE, 0xFF, 0x00, 0xFF, 0x00, 0x61], "Unable to convert data to a string using"),
                ([0xFE, 0xFF, 0x00, 0xFF, 0x5B, 0, 0, 0, 0x5D, 0, 0, 0], "read []"),
                ([0xFE, 0xFF, 0x00, 0x5B, 0x00, 0x5D], "read []"), ([0xFF, 0xFE, 0x5B, 0x00, 0x5D, 0x00], "read []"),
                ([0x00, 0x5B, 0x00, 0x5D, 0x00, 0x20], "read []"),
                ([0x00, 0x5B, 0x00, 0x31, 0x00, 0x5D], "read [integer 1]"),
                ([0x5B, 0x00, 0x00, 0x00, 0x5D, 0x00, 0x00, 0x00], "read []"),
                ([0x00, 0x00, 0x00, 0x00, 0x5B, 0x5D], "JSON text did not start"),
                ([0xEF, 0xBB, 0xBF], "JSON text did not start"), ([0xFE, 0xFF], "JSON text did not start"),
                ([0xFF, 0xFE, 0x5B, 0x00, 0x00, 0xD8], "JSON text did not have any content"),
                ([0xFE, 0xFF, 0x00, 0xFF, 0, 0, 0, 0x5B, 0, 0, 0, 0x5D], "Unable to convert data to a string using"),
            ] as [([UInt8], String)]
        )
        func `the encodings Apple's reader takes are taken`(octets: [UInt8], start: String) {
            #expect(Self.outcome(octets).hasPrefix(start))
        }

        @Test(arguments: [(#""a""#, false), (#""""#, true), (#""\u0061""#, true)])
        func `an empty or escaped leaf is mutable when leaves are asked mutable`(
            text: String,
            isMutable: Bool
        ) throws {
            let object = try IETF.RFC.`8259`.Value.Apple.object(
                of: Data(text.utf8),
                options: [.fragmentsAllowed, .mutableLeaves]
            )
            #expect(object is NSMutableString == isMutable)
        }

        @Test func `a mark alone and a number that ends the text are named where fragments are allowed`() {
            #expect(Self.outcome([0xFF, 0xFE], .fragmentsAllowed) == "Invalid value around line 1, column 0.")
            #expect(Self.outcome([0x2D], .fragmentsAllowed) == "Number with minus sign but no digits around line 1, column 0.")
            #expect(Self.outcome([0x37], .fragmentsAllowed) == "read integer 7")
        }
    }
}
