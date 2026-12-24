public import Byte

extension Lexer.Pull.Stream where Tokens == IETF.RFC.`8259`.Pull.Tokens {

    @inlinable
    @_lifetime(self: copy self)
    public mutating func currentString() throws(IETF.RFC.`8259`.Error) -> String {
        touch()
        return try _lexString(scanner: &scanner, scratch: &scratch)
    }

    @inlinable
    @_lifetime(self: copy self)
    public mutating func currentNumber() throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Number {
        touch()
        return try _lexNumber(scanner: &scanner)
    }
}

@inlinable
package func _position(
    at cursor: Text.Position,
    scanner: borrowing Lexer.Scanner
) -> IETF.RFC.`8259`.Position {
    IETF.RFC.`8259`.Position(offset: cursor, location: scanner.location(at: cursor))
}

@inlinable
package func _checkUTF8(
    _ content: borrowing Swift.Span<Byte>,
    at start: Text.Position,
    scanner: borrowing Lexer.Scanner
) throws(IETF.RFC.`8259`.Error) {
    let wrong: Int? = content.withUnsafeBufferPointer { buffer in
        unsafe buffer.withMemoryRebound(to: UInt8.self) { octets -> Int? in
            do throws(Unicode.UTF8.ValidationError) {
                _ = try unsafe UTF8Span(validating: octets.span)
                return nil
            } catch {
                return error.byteOffsets.lowerBound
            }
        }
    }
    guard let wrong else { return }
    let cursor = start + Text.Count(Cardinal(UInt(wrong)))
    throw .invalidUTF8(at: _position(at: cursor, scanner: scanner), byte: content[wrong])
}

@inlinable
public func _lexString(
    scanner: inout Lexer.Scanner,
    scratch: inout [UInt8]
) throws(IETF.RFC.`8259`.Error) -> String {
    let startCursor = scanner.position
    scanner.advance()
    let contentCursor = scanner.position
    var plain = false
    var isASCII = true

    while let byte: Byte = scanner.peek() {
        guard byte.underlying < 0x80 else {
            isASCII = false
            scanner.advance()
            continue
        }
        let code = ASCII.Code(unchecked: byte)
        if code == .quotationMark {
            plain = true
            break
        }
        if code == .reverseSlant { break }
        if byte.underlying < 0x20 {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .controlCharacter(code)
            )
        }
        scanner.advance()
    }
    if plain {
        if !isASCII {
            try _checkUTF8(scanner.extract(from: contentCursor, to: scanner.position), at: contentCursor, scanner: scanner)
        }
        let string = _lexText(scanner.extract(from: contentCursor, to: scanner.position))
        scanner.advance()
        return string
    }

    scratch.removeAll(keepingCapacity: true)
    do {
        let prefix = scanner.extract(from: contentCursor, to: scanner.position)
        for index in prefix.indices {
            scratch.append(prefix[index].underlying)
        }
    }

    while let byte: Byte = scanner.peek() {
        guard byte.underlying < 0x80 else {

            isASCII = false
            scratch.append(byte.underlying)
            scanner.advance()
            continue
        }

        let code = ASCII.Code(unchecked: byte)
        switch code {
        case .quotationMark:
            let end = scanner.position
            scanner.advance()
            if isASCII {
                let count = scratch.count
                return scratch.withUnsafeBufferPointer { src -> String in
                    String(unsafeUninitializedCapacity: count) { dst in
                        if count > 0, let target = dst.baseAddress, let source = src.baseAddress {
                            unsafe target.update(from: source, count: count)
                        }
                        return count
                    }
                }
            }
            try _checkUTF8(scanner.extract(from: contentCursor, to: end), at: contentCursor, scanner: scanner)
            return String(decoding: scratch, as: UTF8.self)

        case .reverseSlant:
            scanner.advance()
            let escapeBytes = try _lexEscape(scanner: &scanner)
            for b in escapeBytes {
                if b > 0x7F { isASCII = false }
                scratch.append(b)
            }

        case .nul...ASCII.Code.us:
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .controlCharacter(code)
            )

        default:

            scratch.append(code.underlying)
            scanner.advance()
        }
    }

    throw .invalidString(
        at: _position(at: startCursor, scanner: scanner),
        reason: .unterminated
    )
}

@inlinable
package func _lexEscape(
    scanner: inout Lexer.Scanner
) throws(IETF.RFC.`8259`.Error) -> [UInt8] {

    guard let escaped: Byte = scanner.peek() else {
        throw .unexpectedEndOfInput(
            at: _position(at: scanner.position, scanner: scanner),
            expected: .value
        )
    }
    let code = scanner.upcoming()
    scanner.advance()
    guard let code else {
        throw .invalidString(
            at: _position(at: scanner.position, scanner: scanner),
            reason: .invalidEscapeOctet(escaped)
        )
    }
    switch code {
    case .quotationMark: return [ASCII.Code.quotationMark.underlying]
    case .reverseSlant: return [ASCII.Code.reverseSlant.underlying]
    case .solidus: return [ASCII.Code.solidus.underlying]
    case .b: return [ASCII.Code.bs.underlying]
    case .f: return [ASCII.Code.ff.underlying]
    case .n: return [ASCII.Code.lf.underlying]
    case .r: return [ASCII.Code.cr.underlying]
    case .t: return [ASCII.Code.htab.underlying]
    case .u: return try _lexUnicodeEscape(scanner: &scanner)

    default:
        throw .invalidString(
            at: _position(at: scanner.position, scanner: scanner),
            reason: .invalidEscape(code)
        )
    }
}

@inlinable
package func _lexUnicodeEscape(
    scanner: inout Lexer.Scanner
) throws(IETF.RFC.`8259`.Error) -> [UInt8] {
    var hex: [ASCII.Code] = []
    hex.reserveCapacity(4)

    for _ in 0..<4 {
        guard let code = scanner.upcoming() else {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .invalidUnicodeEscape
            )
        }
        guard code.isHexDigit else {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .invalidUnicodeEscape
            )
        }
        hex.append(code)
        scanner.advance()
    }

    guard let codePoint = _parseHex(hex) else {
        throw .invalidString(
            at: _position(at: scanner.position, scanner: scanner),
            reason: .invalidUnicodeEscape
        )
    }

    if codePoint >= 0xD800 && codePoint <= 0xDBFF {
        guard let rs = scanner.upcoming(), rs == .reverseSlant else {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .invalidUnicodeEscape
            )
        }
        scanner.advance()
        guard let u = scanner.upcoming(), u == .u else {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .invalidUnicodeEscape
            )
        }
        scanner.advance()

        var lowHex: [ASCII.Code] = []
        lowHex.reserveCapacity(4)
        for _ in 0..<4 {
            guard let code = scanner.upcoming(), code.isHexDigit else {
                throw .invalidString(
                    at: _position(at: scanner.position, scanner: scanner),
                    reason: .invalidUnicodeEscape
                )
            }
            lowHex.append(code)
            scanner.advance()
        }

        guard let lowCodePoint = _parseHex(lowHex),
            lowCodePoint >= 0xDC00 && lowCodePoint <= 0xDFFF
        else {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .invalidUnicodeEscape
            )
        }

        let combined = 0x10000 + ((codePoint - 0xD800) << 10) + (lowCodePoint - 0xDC00)
        guard let combinedScalar = Unicode.Scalar(combined) else {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .invalidUnicodeEscape
            )
        }
        return Swift.Array(String(combinedScalar).utf8)
    }

    guard let scalar = Unicode.Scalar(codePoint) else {
        throw .invalidString(
            at: _position(at: scanner.position, scanner: scanner),
            reason: .invalidUnicodeEscape
        )
    }
    return Swift.Array(String(scalar).utf8)
}

@inlinable
package func _parseHex(_ codes: [ASCII.Code]) -> UInt32? {
    guard codes.count == 4 else { return nil }
    var result: UInt32 = 0
    for code in codes {
        guard let digit = ASCII.Hexadecimal.value(code) else { return nil }
        result = result * 16 + UInt32(digit)
    }
    return result
}

@inlinable
package func _lexNumber(
    scanner: inout Lexer.Scanner
) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Number {
    let startCursor = scanner.position

    if let b = scanner.upcoming(), b == .hyphen {
        scanner.advance()
    }

    guard let firstDigit = scanner.upcoming(), firstDigit.isDigit else {
        throw .invalidNumber(
            at: _position(at: startCursor, scanner: scanner),
            reason: .missingDigits(context: "integer part")
        )
    }
    if firstDigit == .`0` {
        scanner.advance()
        if let next = scanner.upcoming(), next.isDigit {
            throw .invalidNumber(
                at: _position(at: startCursor, scanner: scanner),
                reason: .leadingZeros
            )
        }
    } else {
        while let code = scanner.upcoming(), code.isDigit {
            scanner.advance()
        }
    }

    var isFloat = false

    if let b = scanner.upcoming(), b == .period {
        isFloat = true
        scanner.advance()
        guard let firstFracDigit = scanner.upcoming(), firstFracDigit.isDigit else {
            throw .invalidNumber(
                at: _position(at: startCursor, scanner: scanner),
                reason: .missingDigits(context: "fraction")
            )
        }
        while let code = scanner.upcoming(), code.isDigit {
            scanner.advance()
        }
    }

    if let e = scanner.upcoming(), e == .e || e == .E {
        isFloat = true
        scanner.advance()
        if let sign = scanner.upcoming(), sign == .plusSign || sign == .hyphen {
            scanner.advance()
        }
        guard let firstExpDigit = scanner.upcoming(), firstExpDigit.isDigit else {
            throw .invalidNumber(
                at: _position(at: startCursor, scanner: scanner),
                reason: .missingDigits(context: "exponent")
            )
        }
        while let code = scanner.upcoming(), code.isDigit {
            scanner.advance()
        }
    }

    let text = scanner.extract(from: startCursor, to: scanner.position)
    let original = IETF.RFC.`8259`.Number.Original(unchecked: text)

    if !isFloat {
        if let value = _lexInteger(text) { return IETF.RFC.`8259`.Number(unchecked: .integer(value), original: original) }
        if let value = _lexUnsigned(text) { return IETF.RFC.`8259`.Number(unchecked: .unsigned(value), original: original) }
    }
    guard let value = Double(_lexText(text)), value.isFinite else {
        throw .invalidNumber(
            at: _position(at: startCursor, scanner: scanner),
            reason: .overflow
        )
    }
    return IETF.RFC.`8259`.Number(unchecked: .float(value), original: original)
}

@inlinable
package func _lexText(_ bytes: borrowing Swift.Span<Byte>) -> String {
    bytes.withUnsafeBufferPointer { buffer in
        unsafe buffer.withMemoryRebound(to: UInt8.self) { unsafe String(decoding: $0, as: UTF8.self) }
    }
}

@inlinable
package func _lexUnsigned(_ digits: borrowing Swift.Span<Byte>) -> UInt64? {
    var value: UInt64 = 0
    for index in digits.indices {
        let byte = digits[index].underlying
        guard byte >= 0x30, byte <= 0x39 else { return nil }
        let (scaled, scaledOverflow) = value.multipliedReportingOverflow(by: 10)
        let (sum, sumOverflow) = scaled.addingReportingOverflow(UInt64(byte - 0x30))
        guard !scaledOverflow, !sumOverflow else { return nil }
        value = sum
    }
    return value
}

@inlinable
package func _lexInteger(_ text: borrowing Swift.Span<Byte>) -> Int64? {
    guard !text.isEmpty else { return nil }
    let negative = text[0].underlying == 0x2D
    var value: Int64 = 0
    for index in text.indices.dropFirst(negative ? 1 : 0) {
        let byte = text[index].underlying
        guard byte >= 0x30, byte <= 0x39 else { return nil }
        let digit = Int64(byte - 0x30)
        let (scaled, scaledOverflow) = value.multipliedReportingOverflow(by: 10)
        let (sum, sumOverflow) = negative ? scaled.subtractingReportingOverflow(digit) : scaled.addingReportingOverflow(digit)
        guard !scaledOverflow, !sumOverflow else { return nil }
        value = sum
    }
    return value
}
