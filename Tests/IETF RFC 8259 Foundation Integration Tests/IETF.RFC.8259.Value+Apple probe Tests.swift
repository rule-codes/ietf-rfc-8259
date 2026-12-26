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
                    "[1 2]", "[}", "{]", "]", "}", ",", "{\"a\"}", "{\"a\" 1}", "{\"a\":1 2}", "{1:2}", "[:]", "nul", "[nul]",
                    "[fals]", "tru", "[-]", "[-a]", "-", "[1e]", "[1e+]", "[1ea]", "[1.e1]", "[1.5.5]", "[1a]", #"["\u12"]"#,
                    #"["\u12xz"]"#, #"["\ud800\n"]"#, #"["\ud800\u0041"]"#, "[\"a", "[\"\\", "[1]\0", "\u{0B}[1]", "[1,,]",
                    "{\"a\":1,,}", "{\"a\":", "{\"a\":1", "{\"a\":1,", "[1,", "[\n1,\n x]", "[\r\n x]", "[\"é\" x]",
                    "[\"😀\", x]", "{\"é\":x}", "\n\n", "[\n\"a", "[1\n", "[\"\n\"]", "\n[1]x", "[\"é\n",
                    "{\"é\":1,\"e\u{301}\":2}", "{\"b\":1,\"b\":{}}", "{\"a\":1e400,\"a\":2}", "[1e400, x]", "[12345678901234567.5]",
                    "[1234567890123456.7]", "[1.2345678901234567e5]", "[123456789012345678e200]", "[12345678901234567.8e-200]",
                    "[100000000000000000e0]", "[1.000000000000000000000e0]", "[18446744073709551616.0]", "[1e308]",
                    "[-12345678901234567.5]", "[0.000000000000000000001]",
                ]
                for text in texts { Self.report(text.debugDescription, Data(text.utf8)) }
                for text in ["1x", "\"a\" x", "tru", "1 2", "-", "\"a", " "] {
                    Self.report("fragment \(text.debugDescription)", Data(text.utf8), .fragmentsAllowed)
                }
                for depth in [512, 513] {
                    let text = String(repeating: "[", count: depth) + String(repeating: "]", count: depth)
                    do throws(any Swift.Error) {
                        _ = try JSONSerialization.jsonObject(with: Data(text.utf8))
                        print("PROBE depth \(depth) read")
                    } catch {
                        let error = error as NSError
                        print("PROBE depth \(depth) ! \(error.userInfo)")
                    }
                }
                let encodings: [(String, String.Encoding)] = [
                    ("16be", .utf16BigEndian), ("16le", .utf16LittleEndian), ("32be", .utf32BigEndian), ("32le", .utf32LittleEndian),
                ]
                for (name, encoding) in encodings {
                    for text in ["[]", "[\"é😀\" x]", "{}"] {
                        let plain = text.data(using: encoding)!
                        Self.report("\(name) \(text.debugDescription)", plain)
                        Self.report("\(name) marked \(text.debugDescription)", "\u{FEFF}".data(using: encoding)! + plain)
                    }
                }
                Self.report("utf8 marked", Data([0xEF, 0xBB, 0xBF] + Array("[x]".utf8)))
                Self.report("bad utf8 later", Data(Array("[1, \"".utf8) + [0xC3] + Array("\"]".utf8)))
                Self.report("bad utf8 outside", Data(Array("[1, ".utf8) + [0xFF] + Array("]".utf8)))
                Self.report("odd utf16", Data([0x00, 0x5B, 0x00]))
            }
        }
    }
#endif
