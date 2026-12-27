public import IETF_RFC

extension IETF.RFC {
    @frozen public enum `8259` {}
}

extension IETF.RFC.`8259` {

    @inlinable
    static func equal(_ lhs: String, _ rhs: String) -> Bool {
        lhs == rhs && lhs.utf8.elementsEqual(rhs.utf8)
    }

    @inlinable
    package static func scalar(high: UInt32, low: UInt32) -> UInt32 {
        0x10000 &+ ((high & 0x3FF) << 10 | (low & 0x3FF))
    }

    static func quoted(_ string: String) -> String {
        var result: [UInt8] = [UInt8(ascii: "\"")]
        for byte in string.utf8 {
            switch byte {
            case UInt8(ascii: "\""): result += #"\""#.utf8
            case UInt8(ascii: "\\"): result += #"\\"#.utf8
            case 0x08: result += #"\b"#.utf8
            case 0x0C: result += #"\f"#.utf8
            case UInt8(ascii: "\n"): result += #"\n"#.utf8
            case UInt8(ascii: "\r"): result += #"\r"#.utf8
            case UInt8(ascii: "\t"): result += #"\t"#.utf8

            case 0x00...0x1F:
                let hex = String(byte, radix: 16, uppercase: true)
                result += #"\u"#.utf8
                result += Swift.Array(repeating: UInt8(ascii: "0"), count: 4 - hex.utf8.count)
                result += hex.utf8

            default:
                result.append(byte)
            }
        }
        result.append(UInt8(ascii: "\""))
        return String(decoding: result, as: UTF8.self)
    }
}
