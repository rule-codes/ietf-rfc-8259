public import Foundation
public import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {

    public init?(text: Data) {
        guard let octets = Self.utf8(text: text) else { return nil }
        self.init(utf8: octets)
    }

    public static func foundation(text: Data) -> Any? {
        guard let octets = utf8(text: text) else { return nil }
        return foundation(utf8: octets)
    }

    static func utf8(text: Data) -> Data? {
        let (width, bigEndian, mark) = encoding(of: text)
        guard width > 1 else { return text }
        return utf8(text.dropFirst(mark), width: width, bigEndian: bigEndian)
    }

    static func encoding(of text: Data) -> (width: Int, bigEndian: Bool, mark: Int) {
        var head = InlineArray<4, UInt8>(repeating: 0xAA)
        for (offset, octet) in text.prefix(4).enumerated() { head[offset] = octet }
        let count = text.count

        if count >= 4 {
            switch (head[0], head[1], head[2], head[3]) {
            case (0xEF, 0xBB, 0xBF, _): return (1, true, 3)
            case (0, 0, 0xFE, 0xFF): return (4, true, 4)
            case (0xFF, 0xFE, 0, 0): return (4, false, 4)
            case (0xFF, 0xFE, _, _): return (2, false, 2)
            case (0xFE, 0xFF, _, _): return (2, true, 2)
            case (0, 0, 0, _): return (4, true, 0)
            case (_, 0, 0, 0): return (4, false, 0)
            case (0, _, 0, _): return (2, true, 0)
            case (_, 0, _, 0): return (2, false, 0)
            default: return (1, true, 0)
            }
        }

        guard count >= 2 else { return (1, true, 0) }
        if head[0] == 0 { return (2, true, 0) }
        if head[1] == 0 { return (2, false, 0) }
        return (1, true, 0)
    }

    static func utf8(_ octets: Data, width: Int, bigEndian: Bool) -> Data? {
        guard octets.count.isMultiple(of: width) else { return nil }

        var units: [UInt32] = []
        units.reserveCapacity(octets.count >> (width == 4 ? 2 : 1))
        var unit: UInt32 = 0
        var place = 0
        for octet in octets {
            unit = unit << 8 | UInt32(octet)
            place &+= 1
            guard place == width else { continue }
            units.append(bigEndian ? unit : width == 4 ? unit.byteSwapped : unit.byteSwapped >> 16)
            unit = 0
            place = 0
        }

        return width == 2
            ? utf8(units.lazy.map { UInt16(truncatingIfNeeded: $0) }.makeIterator(), from: UTF16.self, count: units.count)
            : utf8(units.makeIterator(), from: UTF32.self, count: units.count)
    }

    private static func utf8<Units: IteratorProtocol, Encoding: Unicode.Encoding>(
        _ units: Units,
        from encoding: Encoding.Type,
        count: Int
    ) -> Data? where Units.Element == Encoding.CodeUnit {
        var result = Data()
        result.reserveCapacity(count)
        let isBroken = transcode(
            units,
            from: encoding,
            to: UTF8.self,
            stoppingOnError: true,
            into: { result.append($0) }
        )
        return isBroken ? nil : result
    }
}
