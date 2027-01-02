import ASCII
import Byte
public import IETF_RFC

extension IETF.RFC {
    public enum `8259` {}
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
        var result: [Byte] = [ASCII.Code.quotationMark.byte]
        for byte in string.utf8 {
            switch byte {
            case UInt8(ascii: "\""): result.append(utf8: #"\""#)
            case UInt8(ascii: "\\"): result.append(utf8: #"\\"#)
            case 0x08: result.append(utf8: #"\b"#)
            case 0x0C: result.append(utf8: #"\f"#)
            case UInt8(ascii: "\n"): result.append(utf8: #"\n"#)
            case UInt8(ascii: "\r"): result.append(utf8: #"\r"#)
            case UInt8(ascii: "\t"): result.append(utf8: #"\t"#)

            case 0x00...0x1F:
                let hex = String(byte, radix: 16, uppercase: true)
                result.append(utf8: #"\u"#)
                result += Swift.Array(repeating: ASCII.Code.`0`.byte, count: 4 - hex.utf8.count)
                result.append(utf8: hex)

            default:
                result.append(Byte(bitPattern: byte))
            }
        }
        result.append(ASCII.Code.quotationMark.byte)
        return String(decoding: result, as: UTF8.self)
    }
}
