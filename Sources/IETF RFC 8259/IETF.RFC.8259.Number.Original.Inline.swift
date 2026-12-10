public import Byte

extension IETF.RFC.`8259`.Number.Original {

    @usableFromInline
    internal struct Inline: Sendable, Hashable {

        @usableFromInline internal var b0: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b1: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b2: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b3: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b4: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b5: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b6: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b7: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b8: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b9: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b10: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b11: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b12: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b13: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b14: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b15: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b16: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b17: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b18: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b19: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b20: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b21: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var b22: Byte = Byte(bitPattern: 0)
        @usableFromInline internal var count: UInt8 = 0

        @usableFromInline
        internal init(_ bytes: [Byte]) {
            precondition(bytes.count <= 23, "Inline can hold at most 23 bytes")
            count = UInt8(bytes.count)
            if bytes.count > 0 { b0 = bytes[0] }
            if bytes.count > 1 { b1 = bytes[1] }
            if bytes.count > 2 { b2 = bytes[2] }
            if bytes.count > 3 { b3 = bytes[3] }
            if bytes.count > 4 { b4 = bytes[4] }
            if bytes.count > 5 { b5 = bytes[5] }
            if bytes.count > 6 { b6 = bytes[6] }
            if bytes.count > 7 { b7 = bytes[7] }
            if bytes.count > 8 { b8 = bytes[8] }
            if bytes.count > 9 { b9 = bytes[9] }
            if bytes.count > 10 { b10 = bytes[10] }
            if bytes.count > 11 { b11 = bytes[11] }
            if bytes.count > 12 { b12 = bytes[12] }
            if bytes.count > 13 { b13 = bytes[13] }
            if bytes.count > 14 { b14 = bytes[14] }
            if bytes.count > 15 { b15 = bytes[15] }
            if bytes.count > 16 { b16 = bytes[16] }
            if bytes.count > 17 { b17 = bytes[17] }
            if bytes.count > 18 { b18 = bytes[18] }
            if bytes.count > 19 { b19 = bytes[19] }
            if bytes.count > 20 { b20 = bytes[20] }
            if bytes.count > 21 { b21 = bytes[21] }
            if bytes.count > 22 { b22 = bytes[22] }
        }

        @usableFromInline
        internal init(_ bytes: borrowing Swift::Span<Byte>) {
            precondition(bytes.count <= 23, "Inline can hold at most 23 bytes")
            count = UInt8(bytes.count)
            if bytes.count > 0 { b0 = bytes[0] }
            if bytes.count > 1 { b1 = bytes[1] }
            if bytes.count > 2 { b2 = bytes[2] }
            if bytes.count > 3 { b3 = bytes[3] }
            if bytes.count > 4 { b4 = bytes[4] }
            if bytes.count > 5 { b5 = bytes[5] }
            if bytes.count > 6 { b6 = bytes[6] }
            if bytes.count > 7 { b7 = bytes[7] }
            if bytes.count > 8 { b8 = bytes[8] }
            if bytes.count > 9 { b9 = bytes[9] }
            if bytes.count > 10 { b10 = bytes[10] }
            if bytes.count > 11 { b11 = bytes[11] }
            if bytes.count > 12 { b12 = bytes[12] }
            if bytes.count > 13 { b13 = bytes[13] }
            if bytes.count > 14 { b14 = bytes[14] }
            if bytes.count > 15 { b15 = bytes[15] }
            if bytes.count > 16 { b16 = bytes[16] }
            if bytes.count > 17 { b17 = bytes[17] }
            if bytes.count > 18 { b18 = bytes[18] }
            if bytes.count > 19 { b19 = bytes[19] }
            if bytes.count > 20 { b20 = bytes[20] }
            if bytes.count > 21 { b21 = bytes[21] }
            if bytes.count > 22 { b22 = bytes[22] }
        }
    }
}

extension IETF.RFC.`8259`.Number.Original.Inline {
    @usableFromInline
    internal var bytes: [Byte] {
        var result: [Byte] = []
        result.reserveCapacity(Int(count))
        if count > 0 { result.append(b0) }
        if count > 1 { result.append(b1) }
        if count > 2 { result.append(b2) }
        if count > 3 { result.append(b3) }
        if count > 4 { result.append(b4) }
        if count > 5 { result.append(b5) }
        if count > 6 { result.append(b6) }
        if count > 7 { result.append(b7) }
        if count > 8 { result.append(b8) }
        if count > 9 { result.append(b9) }
        if count > 10 { result.append(b10) }
        if count > 11 { result.append(b11) }
        if count > 12 { result.append(b12) }
        if count > 13 { result.append(b13) }
        if count > 14 { result.append(b14) }
        if count > 15 { result.append(b15) }
        if count > 16 { result.append(b16) }
        if count > 17 { result.append(b17) }
        if count > 18 { result.append(b18) }
        if count > 19 { result.append(b19) }
        if count > 20 { result.append(b20) }
        if count > 21 { result.append(b21) }
        if count > 22 { result.append(b22) }
        return result
    }
}

extension IETF.RFC.`8259`.Number.Original.Inline {
    @usableFromInline
    internal subscript(index: Int) -> Byte {
        precondition(index >= 0 && index < Int(count), "Inline index is outside its bytes")
        switch index {
        case 0: return b0
        case 1: return b1
        case 2: return b2
        case 3: return b3
        case 4: return b4
        case 5: return b5
        case 6: return b6
        case 7: return b7
        case 8: return b8
        case 9: return b9
        case 10: return b10
        case 11: return b11
        case 12: return b12
        case 13: return b13
        case 14: return b14
        case 15: return b15
        case 16: return b16
        case 17: return b17
        case 18: return b18
        case 19: return b19
        case 20: return b20
        case 21: return b21
        default: return b22
        }
    }
}

extension IETF.RFC.`8259`.Number.Original.Inline {
    @usableFromInline
    internal init() {}

    @usableFromInline
    internal mutating func append(_ byte: Byte) {
        precondition(count < 23, "Inline can hold at most 23 bytes")
        switch count {
        case 0: b0 = byte
        case 1: b1 = byte
        case 2: b2 = byte
        case 3: b3 = byte
        case 4: b4 = byte
        case 5: b5 = byte
        case 6: b6 = byte
        case 7: b7 = byte
        case 8: b8 = byte
        case 9: b9 = byte
        case 10: b10 = byte
        case 11: b11 = byte
        case 12: b12 = byte
        case 13: b13 = byte
        case 14: b14 = byte
        case 15: b15 = byte
        case 16: b16 = byte
        case 17: b17 = byte
        case 18: b18 = byte
        case 19: b19 = byte
        case 20: b20 = byte
        case 21: b21 = byte
        default: b22 = byte
        }
        count += 1
    }
}
