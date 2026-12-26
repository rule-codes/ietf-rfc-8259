import Foundation
import Testing

@Suite struct Probe {
    private func show(_ object: Any) -> String {
        switch object {
        case let array as NSArray: return "[" + array.map { show($0) }.joined(separator: ",") + "]"
        case let dictionary as NSDictionary:
            return "{" + dictionary.allKeys.map { "\($0 as! String):\(show(dictionary[$0]!))" }.sorted().joined(separator: ",") + "}"
        case let string as NSString:
            let mutable = (string.copy() as AnyObject) === string ? "" : "m"
            return "\(mutable)'\(string)' \(String(describing: type(of: string)))"
        case let number as NSNumber: return "\(type(of: number)) \(number.stringValue)"
        default: return "other"
        }
    }

    private func read(_ octets: [UInt8], _ raw: UInt) -> String {
        do {
            return show(try JSONSerialization.jsonObject(with: Data(octets), options: .init(rawValue: raw)))
        } catch {
            let error = error as NSError
            return "E \(error.userInfo[NSDebugDescriptionErrorKey] ?? "") \(error.userInfo["NSJSONSerializationErrorIndex"] ?? "-")"
        }
    }

    @Test func probe() {
        let texts: [Swift.String] = [
            #"["\x"#, #"["\x""#, #""\x"#, #"["\x","a"#, "[\"\\x\u{01}\"]", "[\"\u{01}\\x", "[\"a\\", #"["\u12"#, #"["\u12xz"#,
            #"["\ud800"#, #"["\ud800a"#, #"["\udc00"#, #"{"a\x":1}"#, #"{"a\x"#, #"["\x\"]"#, "[\"\\x\u{01}", "[\"\\ud800\u{01}\"]", "[\"é\\x\\", #"["\x]["#,
            "-1e400", "[-1e400]", "1e400", "-1.8e308", "[-1234567890123456789e400]", "[-12345678901234567e400]",
            "-123456789012345678901234567890123456789012345678901234567890", "[-1e-400]", "[1e-400]", "[-0.0]", "[-0]",
        ]
        for text in texts {
            print("PROBE \(Swift.Array(text.utf8).count) \(text.debugDescription) => \(read([UInt8](text.utf8), 4))")
        }
        let octets: [[UInt8]] = [
            [0xFF, 0xFE], [0xFE, 0xFF], [0xFF, 0xFE, 0x31], [0xFE, 0xFF, 0x7D], [0xFF, 0xFE, 0x31, 0], [0xFF, 0xFE, 0x31, 0, 0x32],
            [0xFF, 0xFE, 0, 0xD8], [0xFF, 0xFE, 0x5B, 0, 0, 0xD8, 0x5D, 0], [0xFF, 0xFE, 0x22, 0, 0, 0xDC, 0x22, 0], [0xFF, 0xFE, 0, 0], [0, 0, 0xFE, 0xFF],
            [0, 0, 0xFE, 0xFF, 0, 0, 0, 0x31], [0, 0, 0xFE, 0xFF, 0x31], [0, 0, 0xFE, 0xFF, 0, 0x11, 0, 0], [0, 0, 0, 0x5B, 0, 0, 0, 0x5D, 0], [0, 0x5B, 0, 0x5D, 0],
            [0, 0, 0, 0x31], [0x31, 0, 0, 0], [0, 0x31], [0x31, 0], [0, 0x5B, 0, 0x5D], [0x5B, 0, 0x5D, 0], [0x5B, 0, 0x5D, 0, 0], [0xEF, 0xBB], [0xFF], [0xFF, 0xFE, 0x20, 0], [0xEF, 0xBB, 0xBF, 0x31],
        ]
        for text in octets {
            for raw: UInt in [0, 4] { print("PROBE \(text) \(raw) => \(read(text, raw))") }
        }
        let leaves: [Swift.String] = [
            #""a""#, #""""#, #""aaaaaaaaaaaaaaaaaaaaaaaa""#, #"["a"]"#, #"["a","a","a"]"#, #"["abcdefghijklmnop","abcdefghijklmnop"]"#,
            #"{"a":"a","b":"a","c":"zz"}"#, #"["zz",{"zz":"zz"},["zz","yy","yy"]]"#, #"["é","é","é\n","é\n"]"#, #"["a\n","a\n",""]"#, #"{"k":"v"}"#, #"[{"k":"v"},{"k":"v"}]"#, #"["k",{"k":"k"}]"#,
        ]
        for text in leaves {
            for raw: UInt in [6, 7] { print("PROBE \(text) \(raw) => \(read([UInt8](text.utf8), raw))") }
        }
    }
}
