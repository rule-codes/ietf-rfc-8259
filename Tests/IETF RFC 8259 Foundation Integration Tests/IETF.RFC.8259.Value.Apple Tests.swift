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
        ])
        func `a text is read as Apple's reader reads it`(text: String, object: String) {
            #expect(Self.outcome([UInt8](text.utf8)) == object)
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

        @Test(
            arguments: [
                ([0x00, 0x5B, 0x00, 0x5D], "JSON text did not start"),
                ([0x5B, 0x00, 0x5D, 0x00], "Invalid value around line 1, column 1."),
                ([0xFF, 0xFE, 0x00, 0x00, 0x5B, 0x00, 0x00, 0x00], "JSON text did not start"),
                ([0x00, 0x00, 0x00, 0x5B, 0x00, 0x00, 0x00, 0x5D], "read []"),
                ([0x00, 0x00, 0xFE, 0xFF, 0x00, 0x00, 0x00, 0x5B, 0x00, 0x00, 0x00, 0x5D], "read []"),
                ([0x5B, 0x00, 0x5D, 0x00, 0x20, 0x00], "read []"),
                ([0xEF, 0xBB, 0xBF, 0x5B, 0x78], "Invalid value around line 1, column 4."),
            ] as [([UInt8], String)]
        )
        func `the encodings Apple's reader takes are taken`(octets: [UInt8], start: String) {
            #expect(Self.outcome(octets).hasPrefix(start))
        }
    }
}
