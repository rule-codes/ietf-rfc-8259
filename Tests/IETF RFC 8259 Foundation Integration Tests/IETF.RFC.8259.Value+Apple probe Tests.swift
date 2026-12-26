#if canImport(Darwin)
    import Foundation
    import IETF_RFC_8259
    import Testing

    extension IETF.RFC.`8259`.Value {
        @Suite struct `Apple probe` {

            private static func shown(_ object: Any) -> String {
                switch object {
                case let number as NSNumber:
                    return unsafe "\(type(of: number)) \(String(cString: number.objCType)) \(number.stringValue)"

                case let string as NSString:
                    return "\(type(of: string)) \(Swift.Array((string as String).utf8))"

                case let array as NSArray:
                    return "\(type(of: array)) [" + array.map { shown($0) }.joined(separator: ",") + "]"

                case let dictionary as NSDictionary:
                    let names = dictionary.allKeys.compactMap { $0 as? String }.sorted()
                    return "\(type(of: dictionary)) {"
                        + names.map { "\($0):\(shown(dictionary[$0]!))" }.joined(separator: ",") + "}"

                default:
                    return "\(type(of: object))"
                }
            }

            private static func read(_ data: Data, _ options: JSONSerialization.ReadingOptions) {
                do throws(any Swift.Error) {
                    let object = try JSONSerialization.jsonObject(with: data, options: options)
                    print("PROBE read \(String(decoding: data, as: UTF8.self).debugDescription) \(options.rawValue) = \(shown(object))")
                } catch {
                    let error = error as NSError
                    print("PROBE read \(String(decoding: data, as: UTF8.self).debugDescription) \(options.rawValue) ! \(error.domain) \(error.code) \(error.userInfo)")
                }
            }

            private static func report(_ label: String, _ data: Data, _ options: JSONSerialization.ReadingOptions = []) {
                do throws(any Swift.Error) {
                    let object = try JSONSerialization.jsonObject(with: data, options: options)
                    print("PROBE \(label) = \(shown(object))")
                } catch {
                    let error = error as NSError
                    let index = error.userInfo["NSJSONSerializationErrorIndex"] ?? "-"
                    print("PROBE \(label) ! \(index) \(error.userInfo[NSDebugDescriptionErrorKey] ?? "")")
                }
            }

            @Test func `what Apple's Foundation reads`() {
                let texts = [
                    "[01]", "[-01]", "[00]", "[0.]", "[.5]", "[+1]", "[Infinity]", "[NaN]", "[0x10]", "[1.]", "-x", "[\"\\x\"]",
                    #"["\udc00"]"#, #"["\udc00\ud800"]"#, #"["\ud800"]"#, #"["\ud800x"]"#, #"["\u0000"]"#, "[", "{", "[ ", "[1, ",
                    "[1,  ", "{\"a\" ", "{\"a\": ", "{\"a\":1 ", "[1 ", "[1e", "[-", "[tr", "[tru ", "{ ", "[\"a\"", "[[]", "[]x",
                    "[] x", "[],", "{},", "[\"a\":1]", "[,]", "{,}", "[1,]", "[,1]", "{\"a\":1,}", "[[],]", "[1, ]", "{\"a\":,}",
                    "{\"a\"}", "{\"a\",1}", "{a:1}", "['a']", "//c\n[1]", "[1]\n\n x", " ", "  \n ", "\t\n1", "  x", "[truex]",
                    "[1true]", "[\"a\"1]", "[{}{}]", "{\"a\":1\"b\":2}", "[\r1\r x]", "[\r\r x]", "[\n\r x]",
                ]
                for text in texts { Self.report(text.debugDescription, Data(text.utf8)) }
                for text in texts + ["1", "-", "\"a\"", "1.5e", "1.", "-a", "nul", "true x", "tru ", " 1", "01", "1,", "1]", "\"\\", ""] {
                    Self.report("fragment \(text.debugDescription)", Data(text.utf8), .fragmentsAllowed)
                }
                let numbers = [
                    "0", "-0", "-0.0", "1.0", "1.5", "1e2", "1E400", "1e-400", "5e-324", "123456789012345678", "-123456789012345678",
                    "9223372036854775807", "9223372036854775808", "-9223372036854775808", "-9223372036854775809", "18446744073709551615",
                    "18446744073709551616", "12345678901234567", "1234567890123456.0", "12345678901234567.0", "0.12345678901234567",
                    "0.1234567890123456789", "00000", "1.0000000000000000000000001e127", "1.0000000000000000000000001e128",
                    "1.0000000000000000000000001e129", "1e-129", "123456789012345678e-129", "123456789012345678e127",
                    "123456789012345678e110", "3.141592653589793238462643383279", "12345678901234567890123456789012345678901234567890",
                    "0.000000000000000000000000000000000000000000000000000001", "100000000000000000000", "1.7976931348623159e308",
                    "4.9e-325", "1234567890123456e400", "0.1234567890123456e-400", "-0.0000000000000000000000",
                ]
                for number in numbers {
                    Self.report("number \(number)", Data("[\(number)]".utf8))
                    Self.report("fragment number \(number)", Data(number.utf8), .fragmentsAllowed)
                }
                for depth in [512, 513, 1000, 1025, 20000] {
                    for open in ["[", "{\"a\":"] {
                        let close = open == "[" ? "]" : "}"
                        let text = String(repeating: open, count: depth) + (open == "[" ? "" : "1") + String(repeating: close, count: depth)
                        do throws(any Swift.Error) {
                            _ = try JSONSerialization.jsonObject(with: Data(text.utf8))
                            print("PROBE depth \(depth) \(open) read")
                        } catch {
                            let error = error as NSError
                            print("PROBE depth \(depth) \(open) ! \(error.userInfo)")
                        }
                    }
                }
                let encodings: [(String, String.Encoding)] = [
                    ("16be", .utf16BigEndian), ("16le", .utf16LittleEndian), ("32be", .utf32BigEndian), ("32le", .utf32LittleEndian),
                ]
                for (name, encoding) in encodings {
                    for text in ["1", "[]", "{}", "[1]", "[1 ]", "[\"é\"]", "[\"é😀\"]", "\"é😀\"", "  []", "[1", "[x]", "[\"é\"]x"] {
                        let plain = text.data(using: encoding)!
                        Self.report("\(name) \(text.debugDescription)", plain)
                        Self.report("\(name) fragment \(text.debugDescription)", plain, .fragmentsAllowed)
                        Self.report("\(name) marked \(text.debugDescription)", "\u{FEFF}".data(using: encoding)! + plain)
                    }
                }
                for octets in [
                    [], [0x5B], [0x00], [0x00, 0x00], [0xFF, 0xFE], [0xFE, 0xFF], [0xEF, 0xBB, 0xBF], [0xEF, 0xBB], [0x00, 0x00, 0xFE, 0xFF],
                    [0xFF, 0xFE, 0x00, 0x00], [0x00, 0x5B, 0x00, 0x5D, 0x00], [0x00, 0x5B, 0x00, 0x5D, 0x00, 0x20],
                    [0x00, 0x5B, 0xD8, 0x00, 0x00, 0x5D], [0x00, 0x22, 0xD8, 0x00, 0x00, 0x22], [0xFE, 0xFF, 0x00, 0x22, 0xD8, 0x00, 0x00, 0x22],
                    [0x00, 0x5B, 0x00, 0x5D, 0x61], [0x5B, 0x00, 0x00, 0x00, 0x5D, 0x00, 0x00], [0x00, 0x00, 0x00, 0x5B, 0x00, 0x11, 0x00, 0x00],
                    [0xEF, 0xBB, 0xBF, 0x31], [0xEF, 0xBB, 0xBF, 0x20], [0xEF, 0xBB, 0xBF, 0x5B, 0x0A, 0x78], [0x5B, 0x22, 0xFF, 0x22, 0x5D],
                    [0x5B, 0x22, 0x61, 0x5C, 0x6E, 0xFF, 0x22, 0x5D], [0x7B, 0x22, 0xFF, 0x22, 0x3A, 0x31, 0x7D], [0x5B, 0x22, 0xFF],
                ] as [[UInt8]] {
                    Self.report("octets \(octets)", Data(octets))
                    Self.report("octets fragment \(octets)", Data(octets), .fragmentsAllowed)
                }
                for options in [JSONSerialization.ReadingOptions.mutableContainers, [.mutableLeaves, .fragmentsAllowed]] {
                    for text in ["[\"a long enough string to stand apart\",{\"a\":[1]}]", "\"a\""] {
                        Self.read(Data(text.utf8), options)
                    }
                }
            }
        }
    }
#endif
