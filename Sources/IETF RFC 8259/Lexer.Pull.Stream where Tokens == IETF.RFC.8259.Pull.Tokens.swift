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
    guard let location = scanner.location(at: cursor) else {
        preconditionFailure()
    }
    return IETF.RFC.`8259`.Position(offset: cursor, location: location)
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
    let cursor = start.advance.saturating(by: Text.Count(Cardinal(UInt(wrong))))
    throw .invalidUTF8(at: _position(at: cursor, scanner: scanner), byte: content[wrong])
}

@inlinable
public func _lexString(
    scanner: inout Lexer.Scanner,
    scratch: inout [UInt8]
) throws(IETF.RFC.`8259`.Error) -> String {
    let startCursor = scanner.position
    guard let first: Byte = scanner.peek() else {
        throw .unexpectedEndOfInput(at: _position(at: startCursor, scanner: scanner), expected: .value)
    }
    guard first == ASCII.Code.quotationMark.byte else {
        throw .unexpectedToken(
            at: _position(at: startCursor, scanner: scanner),
            found: .unknown(first),
            expected: .value
        )
    }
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
            try _checkUTF8(scanner.extract(from: contentCursor), at: contentCursor, scanner: scanner)
        }
        let string = _lexText(scanner.extract(from: contentCursor))
        scanner.advance()
        return string
    }

    scratch.removeAll(keepingCapacity: true)
    do {
        let prefix = scanner.extract(from: contentCursor)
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
            if isASCII {
                scanner.advance()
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
            try _checkUTF8(scanner.extract(from: contentCursor), at: contentCursor, scanner: scanner)
            scanner.advance()
            return String(decoding: scratch, as: UTF8.self)

        case .reverseSlant:
            scanner.advance()
            try _lexEscape(scanner: &scanner, into: &scratch)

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
    scanner: inout Lexer.Scanner,
    into scratch: inout [UInt8]
) throws(IETF.RFC.`8259`.Error) {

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
    case .quotationMark: scratch.append(ASCII.Code.quotationMark.underlying)
    case .reverseSlant: scratch.append(ASCII.Code.reverseSlant.underlying)
    case .solidus: scratch.append(ASCII.Code.solidus.underlying)
    case .b: scratch.append(ASCII.Code.bs.underlying)
    case .f: scratch.append(ASCII.Code.ff.underlying)
    case .n: scratch.append(ASCII.Code.lf.underlying)
    case .r: scratch.append(ASCII.Code.cr.underlying)
    case .t: scratch.append(ASCII.Code.htab.underlying)
    case .u: try _lexUnicodeEscape(scanner: &scanner, into: &scratch)

    default:
        throw .invalidString(
            at: _position(at: scanner.position, scanner: scanner),
            reason: .invalidEscape(code)
        )
    }
}

@inlinable
package func _lexUnicodeEscape(
    scanner: inout Lexer.Scanner,
    into scratch: inout [UInt8]
) throws(IETF.RFC.`8259`.Error) {
    UTF8.encode(try _lexScalar(scanner: &scanner)) { scratch.append($0) }
}

@inlinable
package func _lexScalar(
    scanner: inout Lexer.Scanner
) throws(IETF.RFC.`8259`.Error) -> Unicode.Scalar {
    var codePoint = try _lexCodeUnit(scanner: &scanner)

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

        let low = try _lexCodeUnit(scanner: &scanner)
        guard low >= 0xDC00 && low <= 0xDFFF else {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .invalidUnicodeEscape
            )
        }
        codePoint = IETF.RFC.`8259`.scalar(high: codePoint, low: low)
    }

    guard let scalar = Unicode.Scalar(codePoint) else {
        throw .invalidString(
            at: _position(at: scanner.position, scanner: scanner),
            reason: .invalidUnicodeEscape
        )
    }
    return scalar
}

@inlinable
package func _lexCodeUnit(
    scanner: inout Lexer.Scanner
) throws(IETF.RFC.`8259`.Error) -> UInt32 {
    var result: UInt32 = 0
    for _ in 0..<4 {
        guard let code = scanner.upcoming(), let digit = ASCII.Hexadecimal.value(code) else {
            throw .invalidString(
                at: _position(at: scanner.position, scanner: scanner),
                reason: .invalidUnicodeEscape
            )
        }
        result = result << 4 | UInt32(digit)
        scanner.advance()
    }
    return result
}

@inlinable
package func _isDigit(_ byte: Byte) -> Bool {
    byte.underlying &- 0x30 < 10
}

@inlinable
package func _lexDigits(scanner: inout Lexer.Scanner) -> Bool {
    let start = scanner.position
    while let byte = scanner.peek(), _isDigit(byte) {
        scanner.advance()
    }
    return scanner.position != start
}

@inlinable
package func _lexNumber(
    scanner: inout Lexer.Scanner
) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Number {
    let startCursor = scanner.position

    if scanner.peek() == ASCII.Code.hyphen.byte {
        scanner.advance()
    }

    guard let first = scanner.peek(), _isDigit(first) else {
        throw .invalidNumber(
            at: _position(at: startCursor, scanner: scanner),
            reason: .missingDigits(context: "integer part")
        )
    }
    if first == ASCII.Code.`0`.byte {
        scanner.advance()
        if let next = scanner.peek(), _isDigit(next) {
            throw .invalidNumber(
                at: _position(at: startCursor, scanner: scanner),
                reason: .leadingZeros
            )
        }
    } else {
        _ = _lexDigits(scanner: &scanner)
    }

    var isFloat = false

    if scanner.peek() == ASCII.Code.period.byte {
        isFloat = true
        scanner.advance()
        guard _lexDigits(scanner: &scanner) else {
            throw .invalidNumber(
                at: _position(at: startCursor, scanner: scanner),
                reason: .missingDigits(context: "fraction")
            )
        }
    }

    if let mark = scanner.peek(), mark == ASCII.Code.e.byte || mark == ASCII.Code.E.byte {
        isFloat = true
        scanner.advance()
        if let sign = scanner.peek(), sign == ASCII.Code.plusSign.byte || sign == ASCII.Code.hyphen.byte {
            scanner.advance()
        }
        guard _lexDigits(scanner: &scanner) else {
            throw .invalidNumber(
                at: _position(at: startCursor, scanner: scanner),
                reason: .missingDigits(context: "exponent")
            )
        }
    }

    let text = scanner.extract(from: startCursor)
    let original = IETF.RFC.`8259`.Number.Original(unchecked: text)

    if !isFloat {
        if let value = _lexInteger(text) { return IETF.RFC.`8259`.Number(unchecked: .integer(value), original: original) }
        if let value = _lexUnsigned(text) { return IETF.RFC.`8259`.Number(unchecked: .unsigned(value), original: original) }
    }
    let parsed = Result<Double, ASCII.Decimal.Float.Error> { () throws(ASCII.Decimal.Float.Error) in try ASCII.Decimal.Float.parse(text) }
    guard case .success(let value) = parsed, value.isFinite else {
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
    guard !negative || value != 0 else { return nil }
    return value
}
