public import ASCII
public import Cardinal

extension IETF.RFC.`8259`.Encode {

    @frozen public struct Encoder: Hashable {
        @usableFromInline
        let options: Options

        @usableFromInline
        let indent: [UInt8]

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

    @usableFromInline static let keywordNull: [UInt8] = [ASCII.Code.n.underlying, ASCII.Code.u.underlying, ASCII.Code.l.underlying, ASCII.Code.l.underlying]
    @usableFromInline static let keywordTrue: [UInt8] = [ASCII.Code.t.underlying, ASCII.Code.r.underlying, ASCII.Code.u.underlying, ASCII.Code.e.underlying]
    @usableFromInline static let keywordFalse: [UInt8] = [
        ASCII.Code.f.underlying, ASCII.Code.a.underlying, ASCII.Code.l.underlying, ASCII.Code.s.underlying, ASCII.Code.e.underlying,
    ]

    @usableFromInline static let escapeQuote: [UInt8] = [ASCII.Code.reverseSlant.underlying, ASCII.Code.quotationMark.underlying]
    @usableFromInline static let escapeBackslash: [UInt8] = [
        ASCII.Code.reverseSlant.underlying, ASCII.Code.reverseSlant.underlying,
    ]
    @usableFromInline static let escapeSlash: [UInt8] = [ASCII.Code.reverseSlant.underlying, ASCII.Code.solidus.underlying]
    @usableFromInline static let escapeBackspace: [UInt8] = [ASCII.Code.reverseSlant.underlying, ASCII.Code.b.underlying]
    @usableFromInline static let escapeFormfeed: [UInt8] = [ASCII.Code.reverseSlant.underlying, ASCII.Code.f.underlying]
    @usableFromInline static let escapeNewline: [UInt8] = [ASCII.Code.reverseSlant.underlying, ASCII.Code.n.underlying]
    @usableFromInline static let escapeCarriageReturn: [UInt8] = [ASCII.Code.reverseSlant.underlying, ASCII.Code.r.underlying]
    @usableFromInline static let escapeTab: [UInt8] = [ASCII.Code.reverseSlant.underlying, ASCII.Code.t.underlying]
    @usableFromInline static let escapeUnicodePrefix: [UInt8] = [ASCII.Code.reverseSlant.underlying, ASCII.Code.u.underlying]

    @usableFromInline static let indent1: [UInt8] = Swift.Array("  ".utf8)
    @usableFromInline static let indent2: [UInt8] = Swift.Array("    ".utf8)
    @usableFromInline static let indent3: [UInt8] = Swift.Array("      ".utf8)
    @usableFromInline static let indent4: [UInt8] = Swift.Array("        ".utf8)
    @usableFromInline static let indent5: [UInt8] = Swift.Array("          ".utf8)
    @usableFromInline static let indent6: [UInt8] = Swift.Array("            ".utf8)
    @usableFromInline static let indent7: [UInt8] = Swift.Array("              ".utf8)
    @usableFromInline static let indent8: [UInt8] = Swift.Array("                ".utf8)
}

extension IETF.RFC.`8259`.Encode.Encoder {

    @inlinable
    public mutating func encode<Buffer: Swift.RangeReplaceableCollection>(
        _ value: IETF.RFC.`8259`.Value,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == UInt8 {
        switch value {
        case .null:
            buffer.append(contentsOf: Self.keywordNull)

        case .bool(true):
            buffer.append(contentsOf: Self.keywordTrue)

        case .bool(false):
            buffer.append(contentsOf: Self.keywordFalse)

        case .number(let n):

            let original = n.original
            for offset in original.indices { buffer.append(original.byte(at: offset).underlying) }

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
    ) where Buffer.Element == UInt8 {
        buffer.append(ASCII.Code.quotationMark.underlying)

        var mutableString = string
        mutableString.withUTF8 { utf8 in
            unsafe _escapeUTF8(utf8, escapeSlashes: options.escapeSlashes, into: &buffer)
        }

        buffer.append(ASCII.Code.quotationMark.underlying)
    }

    @unsafe
    @usableFromInline
    func _escapeUTF8<Buffer: Swift.RangeReplaceableCollection>(
        _ utf8: UnsafeBufferPointer<UInt8>,
        escapeSlashes: Bool,
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {
        guard let base = utf8.baseAddress else { return }
        var cursor = unsafe base
        let end = unsafe base + utf8.count
        var mark = unsafe cursor

        while unsafe cursor < end {
            switch unsafe cursor.pointee {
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
                unsafe encodeHex(UInt16(cursor.pointee), into: &buffer)
                unsafe cursor += 1
                unsafe mark = cursor

            case 0x7F... where options.escapeNonASCII:
                unsafe _appendSafe(from: mark, to: cursor, into: &buffer)
                let lead = unsafe cursor.pointee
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
    @usableFromInline
    func _appendSafe<Buffer: Swift.RangeReplaceableCollection>(
        from mark: UnsafePointer<UInt8>,
        to cursor: UnsafePointer<UInt8>,
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {
        let count = unsafe cursor - mark
        if count > 0 {
            unsafe buffer.append(contentsOf: UnsafeBufferPointer(start: mark, count: count))
        }
    }

    @inlinable
    func encodeHex<Buffer: Swift.RangeReplaceableCollection>(
        _ value: UInt16,
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {

        for shift in stride(from: 12, through: 0, by: -4) {
            if let digit = ASCII.Hexadecimal.code(UInt8((value >> UInt16(truncatingIfNeeded: shift)) & 0x0F), case: .lower) {
                buffer.append(digit.underlying)
            }
        }
    }

    @inlinable
    mutating func encodeArray<Buffer: Swift.RangeReplaceableCollection>(
        _ array: IETF.RFC.`8259`.Array,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == UInt8 {
        buffer.append(ASCII.Code.leftBracket.underlying)

        guard depth < limit else {
            throw .depthExceeded(maxDepth: Cardinal(UInt(clamping: limit)))
        }
        depth += 1

        var first = true
        for element in array {
            if !first {
                buffer.append(ASCII.Code.comma.underlying)
            }
            first = false

            if options.prettyPrint {
                buffer.append(ASCII.Code.lf.underlying)
                appendIndent(into: &buffer)
            }

            try encode(element, into: &buffer)
        }

        depth -= 1

        if !array.isEmpty && options.prettyPrint {
            buffer.append(ASCII.Code.lf.underlying)
            appendIndent(into: &buffer)
        }

        buffer.append(ASCII.Code.rightBracket.underlying)
    }

    @inlinable
    mutating func encodeObject<Buffer: Swift.RangeReplaceableCollection>(
        _ object: IETF.RFC.`8259`.Object,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == UInt8 {
        buffer.append(ASCII.Code.leftBrace.underlying)

        guard depth < limit else {
            throw .depthExceeded(maxDepth: Cardinal(UInt(clamping: limit)))
        }
        depth += 1

        var first = true
        for (key, value) in options.sortKeys ? object.membersInNameOrder : object._storage {
            if !first { buffer.append(ASCII.Code.comma.underlying) }
            first = false
            if options.prettyPrint {
                buffer.append(ASCII.Code.lf.underlying)
                appendIndent(into: &buffer)
            }
            encodeString(key, into: &buffer)
            buffer.append(ASCII.Code.colon.underlying)
            if options.prettyPrint { buffer.append(ASCII.Code.sp.underlying) }
            try encode(value, into: &buffer)
        }

        depth -= 1

        if !object.isEmpty && options.prettyPrint {
            buffer.append(ASCII.Code.lf.underlying)
            appendIndent(into: &buffer)
        }

        buffer.append(ASCII.Code.rightBrace.underlying)
    }

    @inlinable
    func appendIndent<Buffer: Swift.RangeReplaceableCollection>(
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {

        if indent.count == 2 && indent[0] == ASCII.Code.sp.underlying && indent[1] == ASCII.Code.sp.underlying {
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
