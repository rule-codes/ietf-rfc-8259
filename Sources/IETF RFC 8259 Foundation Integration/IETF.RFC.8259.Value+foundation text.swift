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

    private static func utf8(text: Data) -> Data? {
        var head = InlineArray<4, UInt8>(repeating: 0xAA)
        for (offset, octet) in text.prefix(4).enumerated() { head[offset] = octet }
        let count = text.count

        if count >= 4 {
            switch (head[0], head[1], head[2], head[3]) {
            case (0xEF, 0xBB, 0xBF, _): return text
            case (0, 0, 0xFE, 0xFF): return utf8(text.dropFirst(4), width: 4, bigEndian: true)
            case (0xFF, 0xFE, 0, 0): return utf8(text.dropFirst(4), width: 4, bigEndian: false)
            case (0xFF, 0xFE, _, _): return utf8(text.dropFirst(2), width: 2, bigEndian: false)
            case (0xFE, 0xFF, _, _): return utf8(text.dropFirst(2), width: 2, bigEndian: true)
            case (0, 0, 0, _): return utf8(text, width: 4, bigEndian: true)
            case (_, 0, 0, 0): return utf8(text, width: 4, bigEndian: false)
            case (0, _, 0, _): return utf8(text, width: 2, bigEndian: true)
            case (_, 0, _, 0): return utf8(text, width: 2, bigEndian: false)
            default: return text
            }
        }

        guard count >= 2 else { return text }
        if head[0] == 0 { return utf8(text, width: 2, bigEndian: true) }
        if head[1] == 0 { return utf8(text, width: 2, bigEndian: false) }
        return text
    }

    private static func utf8(_ octets: Data, width: Int, bigEndian: Bool) -> Data? {
        guard octets.count.isMultiple(of: width) else { return nil }

        var units: [UInt32] = []
        units.reserveCapacity(octets.count / width)
        var unit: UInt32 = 0
        for (offset, octet) in octets.enumerated() {
            let place = offset % width
            unit |= UInt32(octet) << (8 * (bigEndian ? width - 1 - place : place))
            if place == width - 1 {
                units.append(unit)
                unit = 0
            }
        }

        var result = Data()
        result.reserveCapacity(units.count)
        let broken =
            if width == 2 {
                transcode(
                    units.lazy.map { UInt16(truncatingIfNeeded: $0) }.makeIterator(),
                    from: UTF16.self,
                    to: UTF8.self,
                    stoppingOnError: true,
                    into: { result.append($0) }
                )
            } else {
                transcode(
                    units.makeIterator(),
                    from: UTF32.self,
                    to: UTF8.self,
                    stoppingOnError: true,
                    into: { result.append($0) }
                )
            }
        return broken ? nil : result
    }
}
