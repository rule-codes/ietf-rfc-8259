@_spi(Unsafe) public import Array

extension IETF.RFC.`8259`.Pull {
    @frozen public enum Tokens: Lexer::Lexer.Pull.Tokens {}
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
        var level = Int(clamping: depth)
        defer { depth = Cardinal(UInt(clamping: level)) }
        try skip(value: &scanner, level: &level, limit: Int(clamping: limit))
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
        level depth: inout Int,
        limit: Int
    ) throws(Error) {
        skip(whitespace: &scanner)

        guard let byte: Byte = scanner.peek() else { return }
        guard byte.underlying < 0x80 else {
            throw .unexpectedToken(

                at: position(at: scanner.position, scanner: scanner),
                found: .unknown(byte),
                expected: .value
            )
        }
        let code = ASCII.Code(unchecked: byte)

        switch code {
        case .quotationMark:
            try skipString(scanner: &scanner)

        case .hyphen,
            .`0`...ASCII.Code.`9`:
            try skipNumber(scanner: &scanner)

        case .n:
            try expectLiteral(scanner: &scanner, [.n, .u, .l, .l])

        case .t:
            try expectLiteral(scanner: &scanner, [.t, .r, .u, .e])

        case .f:
            try expectLiteral(scanner: &scanner, [.f, .a, .l, .s, .e])

        case .leftBrace,
            .leftBracket:
            try skipContainerBalanced(scanner: &scanner, depth: &depth, limit: limit)

        case .rightBrace,
            .rightBracket:
            try skipContainerBodyBalanced(scanner: &scanner, depth: &depth, limit: limit)

        default:
            throw .unexpectedToken(

                at: position(at: scanner.position, scanner: scanner),
                found: .unknown(byte),
                expected: .value
            )
        }
    }
}

extension IETF.RFC.`8259`.Pull.Tokens {
    @inlinable
    package static func position(
        at cursor: Text.Position,
        scanner: borrowing Lexer::Lexer.Scanner
    ) -> IETF.RFC.`8259`.Position {
        IETF.RFC.`8259`.Position(offset: cursor, location: scanner.location(at: cursor))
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
                        scanner.extract(from: contentCursor, to: scanner.position),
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
                    for _ in 0..<4 {
                        guard let b = scanner.upcoming(), b.isHexDigit else {

                            throw .invalidString(
                                at: position(at: scanner.position, scanner: scanner),
                                reason: .invalidUnicodeEscape
                            )
                        }
                        scanner.advance()
                    }

                    if let next = scanner.upcoming(), next == .reverseSlant,
                        let after = scanner.upcoming(at: .one), after == .u
                    {
                        scanner.advance()
                        scanner.advance()
                        for _ in 0..<4 {
                            guard let b = scanner.upcoming(), b.isHexDigit else {

                                throw .invalidString(
                                    at: position(at: scanner.position, scanner: scanner),
                                    reason: .invalidUnicodeEscape
                                )
                            }
                            scanner.advance()
                        }
                    }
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

extension IETF.RFC.`8259`.Pull.Tokens {
    @inlinable
    package static func skipContainerBalanced(
        scanner: inout Lexer::Lexer.Scanner,
        depth: inout Int,
        limit: Int
    ) throws(Error) {
        guard let opener = scanner.upcoming() else {
            preconditionFailure()
        }
        let closer: ASCII.Code = opener == .leftBrace ? .rightBrace : .rightBracket
        scanner.advance()

        var balance = 1
        let startDepth = depth
        depth &+= 1
        if depth > limit {

            throw .depthExceeded(at: position(at: scanner.position, scanner: scanner), limit: limit)
        }
        defer { depth = startDepth }

        while balance > 0 {
            skip(whitespace: &scanner)
            guard !scanner.isAtEnd else {
                throw .unexpectedEndOfInput(

                    at: position(at: scanner.position, scanner: scanner),
                    expected: closer == .rightBrace ? .objectEnd : .arrayEnd
                )
            }

            switch scanner.upcoming() {
            case .quotationMark?:
                try skipString(scanner: &scanner)

            case let inner? where inner == .leftBrace || inner == .leftBracket:
                let innerCloser: ASCII.Code = inner == .leftBrace ? .rightBrace : .rightBracket
                scanner.advance()
                depth &+= 1
                if depth > limit {

                    throw .depthExceeded(
                        at: position(at: scanner.position, scanner: scanner),
                        limit: limit
                    )
                }
                var innerBalance = 1
                while innerBalance > 0 {
                    skip(whitespace: &scanner)
                    guard !scanner.isAtEnd else {
                        throw .unexpectedEndOfInput(

                            at: position(at: scanner.position, scanner: scanner),
                            expected: innerCloser == .rightBrace ? .objectEnd : .arrayEnd
                        )
                    }
                    let ib = scanner.upcoming()
                    if ib == .quotationMark {
                        try skipString(scanner: &scanner)
                    } else if ib == inner {
                        scanner.advance()
                        depth &+= 1
                        if depth > limit {

                            throw .depthExceeded(
                                at: position(at: scanner.position, scanner: scanner),
                                limit: limit
                            )
                        }
                        innerBalance &+= 1
                    } else if ib == innerCloser {
                        scanner.advance()
                        depth &-= 1
                        innerBalance &-= 1
                    } else {
                        scanner.advance()
                    }
                }

            case closer?:
                scanner.advance()
                balance &-= 1

            default:
                scanner.advance()
            }
        }
    }

    @inlinable
    package static func skipContainerBodyBalanced(
        scanner: inout Lexer::Lexer.Scanner,
        depth: inout Int,
        limit: Int
    ) throws(Error) {

        let startDepth = depth
        defer { depth = startDepth - 1 }

        while depth >= startDepth {
            skip(whitespace: &scanner)
            guard !scanner.isAtEnd else {
                throw .unexpectedEndOfInput(

                    at: position(at: scanner.position, scanner: scanner),
                    expected: .value
                )
            }
            switch scanner.upcoming() {
            case .quotationMark?:
                try skipString(scanner: &scanner)

            case .leftBrace?, .leftBracket?:
                scanner.advance()
                depth &+= 1
                if depth > limit {

                    throw .depthExceeded(
                        at: position(at: scanner.position, scanner: scanner),
                        limit: limit
                    )
                }

            case .rightBrace?, .rightBracket?:
                scanner.advance()
                depth &-= 1

            default:
                scanner.advance()
            }
        }
    }
}
