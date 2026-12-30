import Byte

extension IETF.RFC.`8259`.Number.Original {

    internal struct Digits {

        internal let end: Int

        internal let power: Int64

        internal init(_ original: IETF.RFC.`8259`.Number.Original) {
            var end = 0
            var power: Int64 = 0
            var fraction: Int64?
            var offsets = original.indices.makeIterator()
            scan: while let offset = offsets.next() {
                switch original.byte(at: offset).underlying {
                case UInt8(ascii: "."):
                    fraction = 0

                case UInt8(ascii: "e"), UInt8(ascii: "E"):
                    break scan

                case UInt8(ascii: "0"):
                    if let place = fraction { fraction = place + 1 } else { power += 1 }

                case UInt8(ascii: "1")...UInt8(ascii: "9"):
                    end = offset + 1
                    fraction = fraction.map { $0 + 1 }
                    power = fraction.map { -$0 } ?? 0

                default:
                    break
                }
            }
            var isNegative = false
            var exponent: Int64 = 0
            while let offset = offsets.next() {
                switch original.byte(at: offset).underlying {
                case UInt8(ascii: "-"):
                    isNegative = true

                case let byte where byte >= UInt8(ascii: "0") && exponent < 1 << 56:
                    exponent = exponent * 10 + Int64(byte - UInt8(ascii: "0"))

                default:
                    break
                }
            }
            self.end = end
            self.power = end == 0 ? 0 : power + (isNegative ? -exponent : exponent)
        }
    }
}

extension IETF.RFC.`8259`.Number.Original.Digits {

    internal var isWhole: Bool { power >= 0 }
}
