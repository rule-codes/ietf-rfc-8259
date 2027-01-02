public import ASCII
public import Byte
public import Cardinal

extension IETF.RFC.`8259`.Encode {

    @frozen public struct Encoder: Hashable {
        @usableFromInline
        let options: Options

        @usableFromInline
        let indent: [Byte]

        @usableFromInline
        var depth: Int

        @usableFromInline
        let limit: Int

        @inlinable
        public init(options: Options, maxDepth: Cardinal = 512) {
            self.limit = Int(clamping: maxDepth.rawValue)
            self.options = options
            self.indent = options.prettyPrint ? options.indent.bytes : []
            self.depth = 0
        }
    }
}

extension IETF.RFC.`8259`.Encode.Encoder {

    @usableFromInline static let recursion = 64

    @usableFromInline static let keywordNull: [Byte] = [ASCII.Code.n.byte, ASCII.Code.u.byte, ASCII.Code.l.byte, ASCII.Code.l.byte]
    @usableFromInline static let keywordTrue: [Byte] = [ASCII.Code.t.byte, ASCII.Code.r.byte, ASCII.Code.u.byte, ASCII.Code.e.byte]
    @usableFromInline static let keywordFalse: [Byte] = [
        ASCII.Code.f.byte, ASCII.Code.a.byte, ASCII.Code.l.byte, ASCII.Code.s.byte, ASCII.Code.e.byte,
    ]

    @usableFromInline static let escapeQuote: [Byte] = [ASCII.Code.reverseSlant.byte, ASCII.Code.quotationMark.byte]
    @usableFromInline static let escapeBackslash: [Byte] = [
        ASCII.Code.reverseSlant.byte, ASCII.Code.reverseSlant.byte,
    ]
    @usableFromInline static let escapeSlash: [Byte] = [ASCII.Code.reverseSlant.byte, ASCII.Code.solidus.byte]
    @usableFromInline static let escapeBackspace: [Byte] = [ASCII.Code.reverseSlant.byte, ASCII.Code.b.byte]
    @usableFromInline static let escapeFormfeed: [Byte] = [ASCII.Code.reverseSlant.byte, ASCII.Code.f.byte]
    @usableFromInline static let escapeNewline: [Byte] = [ASCII.Code.reverseSlant.byte, ASCII.Code.n.byte]
    @usableFromInline static let escapeCarriageReturn: [Byte] = [ASCII.Code.reverseSlant.byte, ASCII.Code.r.byte]
    @usableFromInline static let escapeTab: [Byte] = [ASCII.Code.reverseSlant.byte, ASCII.Code.t.byte]
    @usableFromInline static let escapeUnicodePrefix: [Byte] = [ASCII.Code.reverseSlant.byte, ASCII.Code.u.byte]

    @usableFromInline static let indent1: [Byte] = [Byte](utf8: "  ")
    @usableFromInline static let indent2: [Byte] = [Byte](utf8: "    ")
    @usableFromInline static let indent3: [Byte] = [Byte](utf8: "      ")
    @usableFromInline static let indent4: [Byte] = [Byte](utf8: "        ")
    @usableFromInline static let indent5: [Byte] = [Byte](utf8: "          ")
    @usableFromInline static let indent6: [Byte] = [Byte](utf8: "            ")
    @usableFromInline static let indent7: [Byte] = [Byte](utf8: "              ")
    @usableFromInline static let indent8: [Byte] = [Byte](utf8: "                ")
}

extension IETF.RFC.`8259`.Encode.Encoder {

    @inlinable
    public mutating func encode<Buffer: Swift.RangeReplaceableCollection>(
        _ value: IETF.RFC.`8259`.Value,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == Byte {
        switch value {
        case .null:
            buffer.append(contentsOf: Self.keywordNull)

        case .bool(true):
            buffer.append(contentsOf: Self.keywordTrue)

        case .bool(false):
            buffer.append(contentsOf: Self.keywordFalse)

        case .number(let n):

            let original = n.original
            for offset in original.indices { buffer.append(original.byte(at: offset)) }

        case .string(let s):
            encodeString(s, into: &buffer)

        case .array(let a):
            guard depth < Self.recursion else { return try encodeDeep(value, into: &buffer) }
            try encodeArray(a, into: &buffer)

        case .object(let o):
            guard depth < Self.recursion else { return try encodeDeep(value, into: &buffer) }
            try encodeObject(o, into: &buffer)
        }
    }

    @inlinable
    package mutating func encodeString<Buffer: Swift.RangeReplaceableCollection>(
        _ string: String,
        into buffer: inout Buffer
    ) where Buffer.Element == Byte {
        buffer.append(ASCII.Code.quotationMark.byte)

        var mutableString = string
        mutableString.withUTF8 { utf8 in
            unsafe utf8.withMemoryRebound(to: Byte.self) { bytes in
                unsafe _escapeUTF8(bytes, escapeSlashes: options.escapeSlashes, into: &buffer)
            }
        }

        buffer.append(ASCII.Code.quotationMark.byte)
    }

    @unsafe
    @inlinable
    func _escapeUTF8<Buffer: Swift.RangeReplaceableCollection>(
        _ utf8: UnsafeBufferPointer<Byte>,
        escapeSlashes: Bool,
        into buffer: inout Buffer
    ) where Buffer.Element == Byte {
        guard let base = utf8.baseAddress else { return }
        var cursor = unsafe base
        let end = unsafe base + utf8.count
        var mark = unsafe cursor

        while unsafe cursor < end {
            if !options.escapeNonASCII {
                unsafe cursor += _plainCount(from: cursor, to: end, escapeSlashes: escapeSlashes)
                guard unsafe cursor < end else { break }
            }
            switch unsafe cursor.pointee.bitPattern {
            case 0x22:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeQuote)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x5C:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeBackslash)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x2F where escapeSlashes:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeSlash)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x08:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeBackspace)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x0C:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeFormfeed)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x0A:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeNewline)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x0D:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeCarriageReturn)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x09:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeTab)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x00...0x1F:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                buffer.append(contentsOf: Self.escapeUnicodePrefix)
                unsafe encodeHex(UInt16(cursor.pointee.bitPattern), into: &buffer)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x7F... where options.escapeNonASCII:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                let lead = unsafe cursor.pointee.bitPattern
                let width = lead < 0x80 ? 1 : lead < 0xE0 ? 2 : lead < 0xF0 ? 3 : 4
                for unit in unsafe Swift::String(decoding: UnsafeBufferPointer(start: cursor, count: width), as: UTF8.self).utf16 {
                    buffer.append(contentsOf: Self.escapeUnicodePrefix)
                    encodeHex(unit, into: &buffer)
                }
                unsafe cursor += width
                unsafe mark = cursor

            default:
                unsafe cursor += 1
            }
        }

        unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
    }

    @unsafe
    @inlinable
    func _plainCount(from start: UnsafePointer<Byte>, to end: UnsafePointer<Byte>, escapeSlashes: Bool) -> Int {
        let ones: UInt64 = 0x0101_0101_0101_0101
        var cursor = unsafe start
        while unsafe end - cursor >= 8 {
            let word = unsafe UInt64(littleEndian: UnsafeRawPointer(cursor).loadUnaligned(as: UInt64.self))
            let quotes = word ^ (ones &* 0x22)
            let backslashes = word ^ (ones &* 0x5C)
            var escaped = (word &- (ones &* 0x20)) & ~word
            escaped |= (quotes &- ones) & ~quotes
            escaped |= (backslashes &- ones) & ~backslashes
            if escapeSlashes {
                let slashes = word ^ (ones &* 0x2F)
                escaped |= (slashes &- ones) & ~slashes
            }
            escaped &= ones &* 0x80
            guard escaped == 0 else { return unsafe cursor - start + escaped.trailingZeroBitCount / 8 }
            unsafe cursor += 8
        }
        while unsafe cursor < end {
            let unit = unsafe cursor.pointee.bitPattern
            guard unit >= 0x20, unit != 0x22, unit != 0x5C, unit != 0x2F || !escapeSlashes else { break }
            unsafe cursor += 1
        }
        return unsafe cursor - start
    }

    @unsafe
    @inlinable
    func _appendSafe<Buffer: Swift.RangeReplaceableCollection>(
        from mark: UnsafePointer<Byte>,
        to cursor: UnsafePointer<Byte>,
        into buffer: inout Buffer
    ) where Buffer.Element == Byte {
        let count = unsafe cursor - mark
        if count > 0 {
            unsafe buffer.append(contentsOf: UnsafeBufferPointer(start: mark, count: count))
        }
    }

    @inlinable
    func encodeHex<Buffer: Swift.RangeReplaceableCollection>(
        _ value: UInt16,
        into buffer: inout Buffer
    ) where Buffer.Element == Byte {

        for shift in stride(from: 12, through: 0, by: -4) {
            if let digit = ASCII.Hexadecimal.code(UInt8((value >> UInt16(truncatingIfNeeded: shift)) & 0x0F), case: .lower) {
                buffer.append(digit.byte)
            }
        }
    }

    @inlinable
    mutating func encodeArray<Buffer: Swift.RangeReplaceableCollection>(
        _ array: IETF.RFC.`8259`.Array,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == Byte {
        buffer.append(ASCII.Code.leftBracket.byte)

        guard depth < limit else {
            throw .depthExceeded(maxDepth: Cardinal(UInt(clamping: limit)))
        }
        depth += 1

        var first = true
        for element in array {
            if !first {
                buffer.append(ASCII.Code.comma.byte)
            }
            first = false

            if options.prettyPrint {
                buffer.append(ASCII.Code.lf.byte)
                appendIndent(into: &buffer)
            }

            try encode(element, into: &buffer)
        }

        depth -= 1

        if !array.isEmpty && options.prettyPrint {
            buffer.append(ASCII.Code.lf.byte)
            appendIndent(into: &buffer)
        }

        buffer.append(ASCII.Code.rightBracket.byte)
    }

    @inlinable
    mutating func encodeObject<Buffer: Swift.RangeReplaceableCollection>(
        _ object: IETF.RFC.`8259`.Object,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == Byte {
        buffer.append(ASCII.Code.leftBrace.byte)

        guard depth < limit else {
            throw .depthExceeded(maxDepth: Cardinal(UInt(clamping: limit)))
        }
        depth += 1

        var first = true
        for (key, value) in options.sortKeys ? object.membersInNameOrder : object._storage {
            if !first { buffer.append(ASCII.Code.comma.byte) }
            first = false
            if options.prettyPrint {
                buffer.append(ASCII.Code.lf.byte)
                appendIndent(into: &buffer)
            }
            encodeString(key, into: &buffer)
            buffer.append(ASCII.Code.colon.byte)
            if options.prettyPrint { buffer.append(ASCII.Code.sp.byte) }
            try encode(value, into: &buffer)
        }

        depth -= 1

        if !object.isEmpty && options.prettyPrint {
            buffer.append(ASCII.Code.lf.byte)
            appendIndent(into: &buffer)
        }

        buffer.append(ASCII.Code.rightBrace.byte)
    }

    @inlinable
    func appendIndent<Buffer: Swift.RangeReplaceableCollection>(
        into buffer: inout Buffer
    ) where Buffer.Element == Byte {

        if indent.count == 2 && indent[0] == ASCII.Code.sp.byte && indent[1] == ASCII.Code.sp.byte {
            switch depth {
            case 0: return
            case 1: buffer.append(contentsOf: Self.indent1)
            case 2: buffer.append(contentsOf: Self.indent2)
            case 3: buffer.append(contentsOf: Self.indent3)
            case 4: buffer.append(contentsOf: Self.indent4)
            case 5: buffer.append(contentsOf: Self.indent5)
            case 6: buffer.append(contentsOf: Self.indent6)
            case 7: buffer.append(contentsOf: Self.indent7)
            case 8: buffer.append(contentsOf: Self.indent8)

            default:

                break
            }
            if depth <= 8 { return }
        }

        for _ in 0..<depth {
            buffer.append(contentsOf: indent)
        }
    }
}
