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

            @Test func `what Apple's Foundation reads`() {
                let texts = [
                    #"{"a":1,"a":2}"#, #"{"é":1,"é":2}"#, "[1,]", #"{"a":1,}"#, "[,]", "{,}", "[1,,2]", "[01]", "[1.]",
                    "[.5]", "[+1]", "[-01]", "[NaN]", "[Infinity]", "[1]x", "[1] [2]", "[/*c*/1]", "['a']", "{a:1}",
                    #"["\x"]"#, #"["\uD800"]"#, #"["\uDC00"]"#, "[\"\u{1}\"]", "", " ", "[", "{", "[1", #"{"a""#,
                    #"{"a":}"#, "[tru]", "1", #""a""#, "null", #"["\u0000"]"#, "\u{FEFF}[1]", "[\"\u{FEFF}a\"]",
                    "[0]", "[-0]", "[-0.0]", "[1.0]", "[1.5]", "[1e2]", "[100]", "[12345678901234567]",
                    "[9223372036854775807]", "[9223372036854775808]", "[-9223372036854775808]", "[-9223372036854775809]",
                    "[18446744073709551615]", "[18446744073709551616]", "[0.1]", "[0.10000000000000001]",
                    "[3.141592653589793238462643383279]", "[1.0000000000000000000000001e127]",
                    "[1.0000000000000000000000001e128]", "[123456789012345678E2]", "[1E400]", "[1e-400]",
                    "[1.7976931348623157e308]", "[2.2250738585072014e-308]", "[100000000000000000000000000000000000000000]",
                ]
                for text in texts { Self.read(Data(text.utf8), []) }
                Self.read(Data("1".utf8), .fragmentsAllowed)
                Self.read(Data(#"{"a":["b"]}"#.utf8), .mutableContainers)
                Self.read(Data(#"{"a":["b"]}"#.utf8), .mutableLeaves)
                Self.read(Data([0x5B, 0x22, 0xFF, 0x22, 0x5D]), [])
                Self.read(Data([0x00, 0x5B, 0x00, 0x5D, 0x00]), [])
                Self.read(Data([0xFF, 0xFE, 0x5B, 0x00, 0x5D, 0x00]), [])
            }

            @Test func `what Apple's Foundation writes`() throws {
                let every = String(String.UnicodeScalarView((0..<0x30).map { Unicode.Scalar(UInt8($0)) }))
                let objects: [Any] = [
                    [Any](), [String: Any](), [1, [2, ["a": [Any]()]]] as [Any], ["b": 1, "a": [String: Any]()] as [String: Any],
                    [every, "/", "\u{7F}", "\u{2028}", "é"], [true, false, 0, -1, Int.min, UInt64.max],
                    [1.0, -0.0, 0.1, 0.5, 1e100, 1e-7, 1e21, 3.141592653589793, 100.0, 12345678.9],
                    [Float(0.1), Float(3), Float(1e30)], [NSDecimalNumber(string: "0.00000000000000000001"), NSDecimalNumber(string: "12345678901234567890.5")],
                    [NSNull()],
                ]
                for object in objects {
                    for options in [JSONSerialization.WritingOptions(), [.prettyPrinted, .sortedKeys], .withoutEscapingSlashes] {
                        let data = try JSONSerialization.data(withJSONObject: object, options: options)
                        print("PROBE write \(options.rawValue) \(String(decoding: data, as: UTF8.self).debugDescription)")
                    }
                }
                let names = ["b", "a", "B", "A", "a10", "a2", "é", "e", "f", "", "_", "1", "01", "Z", "ä", "😀"]
                let object = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })
                let data = try JSONSerialization.data(withJSONObject: object, options: .sortedKeys)
                print("PROBE sorted \(String(decoding: data, as: UTF8.self))")
                let valid: [Any] = [[Double.nan], [Date()], [1: 2], 1]
                print("PROBE valid \(valid.map { JSONSerialization.isValidJSONObject($0) })")
            }
        }
    }
#endif
