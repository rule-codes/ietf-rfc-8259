@_spi(Unsafe) public import Array

extension IETF.RFC.`8259`.Pull {
    public enum Tokens: Lexer::Lexer.Pull.Tokens {}
}

extension IETF.RFC.`8259`.Pull.Tokens {
    public typealias Kind = IETF.RFC.`8259`.Token.Kind
    public typealias Error = IETF.RFC.`8259`.Error
    public typealias Scratch = [UInt8]
}

extension IETF.RFC.`8259`.Pull.Tokens {
    @inlinable
    public static func initial() -> [UInt8] {
        []
    }

    @inlinable
    public static func skip(whitespace scanner: inout Lexer::Lexer.Scanner) {
        while let byte = scanner.peek() {
            switch byte.bitPattern {
            case 0x20, 0x09, 0x0A, 0x0D:
                scanner.advance()

            default:
                return
            }
        }
    }

    @inlinable
    public static func next(
        scanner: inout Lexer::Lexer.Scanner,
        depth: inout Cardinal,
        limit: Cardinal
    ) throws(Error) -> Kind? {
        var level = Int(clamping: depth)
        defer { depth = Cardinal(UInt(clamping: level)) }
        return try next(scanner: &scanner, level: &level, limit: Int(clamping: limit))
    }

    @inlinable
    public static func skip(
        value scanner: inout Lexer::Lexer.Scanner,
        depth: inout Cardinal,
        limit: Cardinal
    ) throws(Error) {
        try skip(value: &scanner, level: Int(clamping: depth), limit: Int(clamping: limit))
    }

    @usableFromInline
    internal static func next(
        scanner: inout Lexer::Lexer.Scanner,
        level depth: inout Int,
        limit: Int
    ) throws(Error) -> Kind? {
        skip(whitespace: &scanner)

        guard let byte: Byte = scanner.peek() else { return nil }
        guard byte.underlying < 0x80 else {
            throw .unexpectedToken(

                at: position(at: scanner.position, scanner: scanner),
                found: .unknown(byte),
                expected: .value
            )
        }
        let code = ASCII.Code(unchecked: byte)

        switch code {
        case .leftBrace:
            scanner.advance()
            depth &+= 1
            if depth > limit {

                throw .depthExceeded(
                    at: position(at: scanner.position, scanner: scanner),
                    limit: limit
                )
            }
            return .objectStart

        case .rightBrace:
            scanner.advance()
            depth &-= 1
            return .objectEnd

        case .leftBracket:
            scanner.advance()
            depth &+= 1
            if depth > limit {

                throw .depthExceeded(
                    at: position(at: scanner.position, scanner: scanner),
                    limit: limit
                )
            }
            return .arrayStart

        case .rightBracket:
            scanner.advance()
            depth &-= 1
            return .arrayEnd

        case .colon:
            scanner.advance()
            return .colon

        case .comma:
            scanner.advance()
            return .comma

        case .quotationMark:

            return .string

        case .n:
            try expectLiteral(scanner: &scanner, [.n, .u, .l, .l])
            return .null

        case .t:
            try expectLiteral(scanner: &scanner, [.t, .r, .u, .e])
            return .`true`

        case .f:
            try expectLiteral(scanner: &scanner, [.f, .a, .l, .s, .e])
            return .`false`

        case .hyphen,
            .`0`...ASCII.Code.`9`:

            return .number

        default:
            throw .unexpectedToken(

                at: position(at: scanner.position, scanner: scanner),
                found: .unknown(byte),
                expected: .value
            )
        }
    }

    @usableFromInline
    internal static func skip(
        value scanner: inout Lexer::Lexer.Scanner,
        level depth: Int,
        limit: Int
    ) throws(Error) {
        skip(whitespace: &scanner)

        let code = try opening(scanner: scanner)
        switch code {
        case .leftBrace,
            .leftBracket:
            try skipContainer(scanner: &scanner, depth: depth, limit: limit)

        default:
            try skipScalar(code, scanner: &scanner)
        }
    }
}

extension IETF.RFC.`8259`.Pull.Tokens {
    private static func opening(
        scanner: borrowing Lexer::Lexer.Scanner
    ) throws(Error) -> ASCII.Code {
        guard let byte: Byte = scanner.peek() else {
            throw .unexpectedEndOfInput(at: position(at: scanner.position, scanner: scanner), expected: .value)
        }
        guard byte.underlying < 0x80 else {
            throw .unexpectedToken(at: position(at: scanner.position, scanner: scanner), found: .unknown(byte), expected: .value)
        }
        return ASCII.Code(unchecked: byte)
    }

    private static func skipScalar(
        _ code: ASCII.Code,
        scanner: inout Lexer::Lexer.Scanner
    ) throws(Error) {
        switch code {
        case .quotationMark:
            try skipString(scanner: &scanner)

        case .hyphen,
            .`0`...ASCII.Code.`9`:
            let start = scanner.position
            try skipNumber(scanner: &scanner)
            guard isFinite(scanner.extract(from: start)) else {
                throw .invalidNumber(at: position(at: start, scanner: scanner), reason: .overflow)
            }

        case .n:
            try expectLiteral(scanner: &scanner, [.n, .u, .l, .l])

        case .t:
            try expectLiteral(scanner: &scanner, [.t, .r, .u, .e])

        case .f:
            try expectLiteral(scanner: &scanner, [.f, .a, .l, .s, .e])

        default:
            throw .unexpectedToken(at: position(at: scanner.position, scanner: scanner), found: .unknown(code.byte), expected: .value)
        }
    }

    private static func skipContainer(
        scanner: inout Lexer::Lexer.Scanner,
        depth: Int,
        limit: Int
    ) throws(Error) {
        var open = Nesting()
        var level = depth

        repeat {
            skip(whitespace: &scanner)
            let code = try opening(scanner: scanner)
            if code == .leftBrace || code == .leftBracket {
                scanner.advance()
                level &+= 1
                if level > limit {
                    throw .depthExceeded(at: position(at: scanner.position, scanner: scanner), limit: limit)
                }
                let isObject = code == .leftBrace
                guard try take(isObject ? .rightBrace : .rightBracket, scanner: &scanner, else: isObject ? .objectEnd : .arrayEnd) else {
                    open.push(isObject: isObject)
                    if isObject { try skipName(scanner: &scanner) }
                    continue
                }
                level &-= 1
            } else {
                try skipScalar(code, scanner: &scanner)
            }

            while let isObject = open.popLast() {
                let end: Error.Expected = isObject ? .objectEnd : .arrayEnd
                if try take(isObject ? .rightBrace : .rightBracket, scanner: &scanner, else: end) {
                    level &-= 1
                    continue
                }
                guard try take(.comma, scanner: &scanner, else: end) else {
                    throw unexpected(scanner: scanner, expected: .commaOrEnd)
                }
                open.push(isObject: isObject)
                if isObject { try skipName(scanner: &scanner) }
                break
            }
        } while !open.isEmpty
    }

    private static func skipName(
        scanner: inout Lexer::Lexer.Scanner
    ) throws(Error) {
        skip(whitespace: &scanner)
        guard let byte: Byte = scanner.peek() else {
            throw .unexpectedEndOfInput(at: position(at: scanner.position, scanner: scanner), expected: .objectKey)
        }
        guard byte == ASCII.Code.quotationMark.byte else {
            throw unexpected(scanner: scanner, expected: .objectKey)
        }
        try skipString(scanner: &scanner)
        guard try take(.colon, scanner: &scanner, else: .colon) else {
            throw unexpected(scanner: scanner, expected: .colon)
        }
    }

    private static func take(
        _ code: ASCII.Code,
        scanner: inout Lexer::Lexer.Scanner,
        else expected: Error.Expected
    ) throws(Error) -> Bool {
        skip(whitespace: &scanner)
        guard let byte: Byte = scanner.peek() else {
            throw .unexpectedEndOfInput(at: position(at: scanner.position, scanner: scanner), expected: expected)
        }
        guard byte == code.byte else { return false }
        scanner.advance()
        return true
    }

    private static func unexpected(
        scanner: borrowing Lexer::Lexer.Scanner,
        expected: Error.Expected
    ) -> IETF.RFC.`8259`.Error {
        guard let byte: Byte = scanner.peek() else {
            return .unexpectedEndOfInput(at: position(at: scanner.position, scanner: scanner), expected: expected)
        }
        return .unexpectedToken(at: position(at: scanner.position, scanner: scanner), found: .unknown(byte), expected: expected)
    }

    private static func isFinite(_ text: borrowing Swift.Span<Byte>) -> Bool {
        var digits = 0
        var exponent = 0
        var sign = 1
        var isInteger = true
        var isExponent = false
        for index in text.indices {
            let byte = text[index].underlying
            switch byte {
            case 0x30...0x39:
                if isExponent {
                    if exponent < 100_000 { exponent = exponent * 10 + Int(byte - 0x30) }
                } else if isInteger {
                    digits += 1
                }

            case 0x2D:
                if isExponent { sign = -1 }

            case 0x2E:
                isInteger = false

            case 0x45, 0x65:
                isInteger = false
                isExponent = true

            default:
                break
            }
        }
        guard digits + sign * exponent > 308 else { return true }
        do throws(ASCII.Decimal.Float.Error) { return try ASCII.Decimal.Float.parse(text, as: Swift.Double.self).isFinite } catch { return false }
    }
}

extension IETF.RFC.`8259`.Pull.Tokens {
    @inlinable
    package static func position(
        at cursor: Text.Position,
        scanner: borrowing Lexer::Lexer.Scanner
    ) -> IETF.RFC.`8259`.Position {
        _position(at: cursor, scanner: scanner)
    }
}

extension IETF.RFC.`8259`.Pull.Tokens {
    @inlinable
    package static func expectLiteral(
        scanner: inout Lexer::Lexer.Scanner,
        _ expected: [ASCII.Code]
    ) throws(Error) {

        let startCursor = scanner.position
        for expectedCode in expected {
            guard let byte: Byte = scanner.peek() else {
                throw .unexpectedEndOfInput(

                    at: position(at: scanner.position, scanner: scanner),
                    expected: .value
                )
            }
            guard byte == expectedCode.byte else {
                throw .unexpectedToken(
                    at: position(at: startCursor, scanner: scanner),
                    found: .unknown(byte),
                    expected: .value
                )
            }
            scanner.advance()
        }
    }
}

extension IETF.RFC.`8259`.Pull.Tokens {
    @inlinable
    package static func skipString(
        scanner: inout Lexer::Lexer.Scanner
    ) throws(Error) {

        let startCursor = scanner.position
        scanner.advance()
        let contentCursor = scanner.position
        var isASCII = true

        while let byte: Byte = scanner.peek() {
            guard byte.underlying < 0x80 else {
                isASCII = false
                scanner.advance()
                continue
            }
            let code = ASCII.Code(unchecked: byte)
            switch code {
            case .quotationMark:
                if !isASCII {
                    try _checkUTF8(
                        scanner.extract(from: contentCursor),
                        at: contentCursor,
                        scanner: scanner
                    )
                }
                scanner.advance()
                return

            case .reverseSlant:
                scanner.advance()
                guard let escaped: Byte = scanner.peek() else {

                    throw .invalidString(
                        at: position(at: scanner.position, scanner: scanner),
                        reason: .unterminated
                    )
                }
                let esc = scanner.upcoming()
                scanner.advance()
                guard let esc else {
                    throw .invalidString(
                        at: position(at: scanner.position, scanner: scanner),
                        reason: .invalidEscapeOctet(escaped)
                    )
                }
                guard
                    esc == .u || esc == .quotationMark || esc == .reverseSlant || esc == .solidus
                        || esc == .b || esc == .f || esc == .n || esc == .r || esc == .t
                else {
                    throw .invalidString(
                        at: position(at: scanner.position, scanner: scanner),
                        reason: .invalidEscape(esc)
                    )
                }
                if esc == .u {
                    _ = try _lexScalar(scanner: &scanner)
                }

            case .nul...ASCII.Code.us:

                throw .invalidString(
                    at: position(at: scanner.position, scanner: scanner),
                    reason: .controlCharacter(code)
                )

            default:
                scanner.advance()
            }
        }

        throw .invalidString(
            at: position(at: startCursor, scanner: scanner),
            reason: .unterminated
        )
    }
}

extension IETF.RFC.`8259`.Pull.Tokens {
    @inlinable
    package static func skipNumber(
        scanner: inout Lexer::Lexer.Scanner
    ) throws(Error) {

        let startCursor = scanner.position

        if let b = scanner.upcoming(), b == .hyphen {
            scanner.advance()
        }

        guard let firstDigit = scanner.upcoming(), firstDigit.isDigit else {
            throw .invalidNumber(
                at: position(at: startCursor, scanner: scanner),
                reason: .missingDigits(context: "integer part")
            )
        }
        if firstDigit == .`0` {
            scanner.advance()
            if let next = scanner.upcoming(), next.isDigit {
                throw .invalidNumber(
                    at: position(at: startCursor, scanner: scanner),
                    reason: .leadingZeros
                )
            }
        } else {
            while let code = scanner.upcoming(), code.isDigit {
                scanner.advance()
            }
        }

        if let b = scanner.upcoming(), b == .period {
            scanner.advance()
            guard let firstFracDigit = scanner.upcoming(), firstFracDigit.isDigit else {
                throw .invalidNumber(
                    at: position(at: startCursor, scanner: scanner),
                    reason: .missingDigits(context: "fraction")
                )
            }
            while let code = scanner.upcoming(), code.isDigit {
                scanner.advance()
            }
        }

        if let e = scanner.upcoming(), e == .e || e == .E {
            scanner.advance()
            if let sign = scanner.upcoming(), sign == .plusSign || sign == .hyphen {
                scanner.advance()
            }
            guard let firstExpDigit = scanner.upcoming(), firstExpDigit.isDigit else {
                throw .invalidNumber(
                    at: position(at: startCursor, scanner: scanner),
                    reason: .missingDigits(context: "exponent")
                )
            }
            while let code = scanner.upcoming(), code.isDigit {
                scanner.advance()
            }
        }
    }
}
