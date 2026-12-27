import Byte
import Lexer
import Testing

@testable import IETF_RFC_8259

private func drive(_ span: borrowing Swift::Span<Byte>, limit: Cardinal) -> Result<[String], IETF.RFC.`8259`.Error> {
    var scanner = Lexer.Scanner(span)
    var depth: Cardinal = 0
    var kinds: [String] = []
    do throws(IETF.RFC.`8259`.Error) {
        var steps = 0
        while let kind = try IETF.RFC.`8259`.Pull.Tokens.next(scanner: &scanner, depth: &depth, limit: limit) {
            kinds.append("\(kind)")
            if kind == .string || kind == .number {
                try IETF.RFC.`8259`.Pull.Tokens.skip(value: &scanner, depth: &depth, limit: limit)
            }
            steps += 1
            if steps > 10_000 { break }
        }
        return .success(kinds)
    } catch {
        return .failure(error)
    }
}

private func place(_ span: borrowing Swift::Span<Byte>, at offset: UInt) -> String {
    let scanner = Lexer.Scanner(span)
    return IETF.RFC.`8259`.Pull.Tokens.position(at: Text.Position(Ordinal(offset)), scanner: scanner).description
}

private func placed(_ text: String, at offset: UInt) -> String {
    let bytes = Array(text.utf8).map(Byte.init(bitPattern:))
    return place(bytes.span, at: offset)
}

private func tokens(_ text: String, limit: Cardinal = 64) -> Result<[String], IETF.RFC.`8259`.Error> {
    let bytes = Array(text.utf8).map(Byte.init(bitPattern:))
    return drive(bytes.span, limit: limit)
}

private func accepts(_ text: String) -> Bool {
    if case .success = tokens(text) { true } else { false }
}

extension IETF.RFC.`8259`.Pull.Tokens {
    @Suite struct Test {
        @Suite struct `Edge Case` {}
    }
}

extension IETF.RFC.`8259`.Pull.Tokens.Test.`Edge Case` {
    #if os(macOS) || os(Linux) || os(Windows)
        @Test(.timeLimit(.minutes(1)))
        func `a position is placed up to the end of the text, and one past it stops`() async {
            #expect(placed("[\n1", at: 3) == "line 2, column 2 (byte 3)")
            await #expect(processExitsWith: .failure) {
                _ = placed("[\n1", at: 4)
            }
        }
    #endif

    @Test(arguments: [#""a""#, #""\"\\\/\b\f\n\r\t""#, #""é😀""#, #""""#])
    func `valid strings are consumed`(_ text: String) {
        #expect(accepts(text), "\(text)")
    }

    @Test(arguments: [#""\x""#, #""\u12""#, #""abc"#, "\"a\u{01}b\"", #""\u12G4""#])
    func `invalid strings are rejected`(_ text: String) {
        #expect(!accepts(text), "\(text)")
    }

    @Test(arguments: ["0", "-0", "1.5", "1e10", "1E+2", "-3.25e-7", "123"])
    func `valid numbers are consumed`(_ text: String) {
        #expect(accepts(text), "\(text)")
    }

    @Test(arguments: ["01", "-", "1.", ".5", "1e", "1e+", "+1", "-01", "00"])
    func `invalid numbers are rejected`(_ text: String) {
        #expect(!accepts(text), "\(text)")
    }

    @Test(arguments: ["tru", "nul", "fals", "True", "NULL"])
    func `partial or mis-cased literals are rejected`(_ text: String) {
        #expect(!accepts(text), "\(text)")
    }

    @Test
    func `nesting beyond the limit is rejected and at the limit is accepted`() {
        if case .success = tokens("[[[]]]", limit: 2) { Issue.record("depth 3 accepted with limit 2") }
        if case .failure(let error) = tokens("[[]]", limit: 2) { Issue.record("depth 2 rejected: \(error)") }
    }

    @Test
    func `structural tokens come out in order`() throws {
        let kinds = try tokens(#"{"a": [1, true, null]}"#).get()
        #expect(kinds == ["'{'", "string", "':'", "'['", "number", "','", "'true'", "','", "'null'", "']'", "'}'"])
    }
}

private func tokens(octets: [UInt8]) -> Result<[String], IETF.RFC.`8259`.Error> {
    let bytes = octets.map(Byte.init(bitPattern:))
    return drive(bytes.span, limit: 64)
}

private func skipped(octets: [UInt8]) -> Result<Void, IETF.RFC.`8259`.Error> {
    let bytes = octets.map(Byte.init(bitPattern:))
    return skipped(bytes.span)
}

private func skipped(_ span: borrowing Swift::Span<Byte>) -> Result<Void, IETF.RFC.`8259`.Error> {
    var scanner = Lexer.Scanner(span)
    var depth: Cardinal = 0
    do throws(IETF.RFC.`8259`.Error) {
        try IETF.RFC.`8259`.Pull.Tokens.skip(value: &scanner, depth: &depth, limit: 64)
        return .success(())
    } catch {
        return .failure(error)
    }
}

private func lexedString(octets: [UInt8]) -> Result<String, IETF.RFC.`8259`.Error> {
    let bytes = octets.map(Byte.init(bitPattern:))
    return lexedString(bytes.span)
}

private func lexedString(_ span: borrowing Swift::Span<Byte>) -> Result<String, IETF.RFC.`8259`.Error> {
    var scanner = Lexer.Scanner(span)
    var scratch: [UInt8] = []
    do throws(IETF.RFC.`8259`.Error) {
        return .success(try _lexString(scanner: &scanner, scratch: &scratch))
    } catch {
        return .failure(error)
    }
}

private func lexedNumber(octets: [UInt8]) -> Result<IETF.RFC.`8259`.Number, IETF.RFC.`8259`.Error> {
    let bytes = octets.map(Byte.init(bitPattern:))
    return lexedNumber(bytes.span)
}

private func lexedNumber(_ span: borrowing Swift::Span<Byte>) -> Result<IETF.RFC.`8259`.Number, IETF.RFC.`8259`.Error> {
    var scanner = Lexer.Scanner(span)
    do throws(IETF.RFC.`8259`.Error) {
        return .success(try _lexNumber(scanner: &scanner))
    } catch {
        return .failure(error)
    }
}

private func skippedBody(_ span: borrowing Swift::Span<Byte>) -> Bool {
    var scanner = Lexer.Scanner(span)
    var depth = 1
    do throws(IETF.RFC.`8259`.Error) {
        try IETF.RFC.`8259`.Pull.Tokens.skipContainerBodyBalanced(scanner: &scanner, depth: &depth, limit: 64)
    } catch {
        return false
    }
    return scanner.isAtEnd
}

private func skipping(_ text: String, depth: Cardinal, limit: Cardinal) -> String {
    let bytes = Array(text.utf8).map(Byte.init(bitPattern:))
    return skipping(bytes.span, depth: depth, limit: limit)
}

private func skipping(_ span: borrowing Swift::Span<Byte>, depth: Cardinal, limit: Cardinal) -> String {
    var scanner = Lexer.Scanner(span)
    var depth = depth
    do throws(IETF.RFC.`8259`.Error) {
        try IETF.RFC.`8259`.Pull.Tokens.skip(value: &scanner, depth: &depth, limit: limit)
        return "to \(scanner.position), depth \(depth)"
    } catch {
        return error.description
    }
}

extension IETF.RFC.`8259`.Pull.Tokens.Test {
    @Suite struct Skipping {}
}

extension IETF.RFC.`8259`.Pull.Tokens.Test.Skipping {
    @Test(arguments: [
        ("", "to 0, depth 0"), (" \n1,", "to 3, depth 0"), ("[ 1 , [ 2 ] ],", "to 13, depth 0"), ("null,", "to 4, depth 0"), ("true,", "to 4, depth 0"), ("false,", "to 5, depth 0"),
        ("[1,\"]\"],", "to 7, depth 0"), ("{\"}\":1},", "to 7, depth 0"), ("[[\"]\"]],", "to 7, depth 0"),
        ("[[[]]],", "to 6, depth 0"), ("[{\"a\":{}}],", "to 10, depth 0"),
    ])
    func `a value is passed over up to its end`(_ text: String, _ outcome: String) {
        #expect(skipping(text, depth: 0, limit: 8) == outcome)
    }

    @Test(arguments: [
        ("]}", "to 1, depth 0"), ("}]", "to 1, depth 0"),
    ])
    func `a bracket that closes ends the container it stands in`(_ text: String, _ outcome: String) {
        #expect(skipping(text, depth: 1, limit: 8) == outcome)
    }

    @Test(arguments: [
        ("é", "Unexpected 0xc3 at line 1, column 1 (byte 0), expected JSON value"), (",", "Unexpected 0x2c at line 1, column 1 (byte 0), expected JSON value"),
        ("nul", "Unexpected end of input at line 1, column 4 (byte 3), expected JSON value"),
        ("[", "Unexpected end of input at line 1, column 2 (byte 1), expected ']'"), ("{", "Unexpected end of input at line 1, column 2 (byte 1), expected '}'"),
        ("[[", "Unexpected end of input at line 1, column 3 (byte 2), expected ']'"), ("[{", "Unexpected end of input at line 1, column 3 (byte 2), expected '}'"),
    ])
    func `what is no value is refused where it stands`(_ text: String, _ error: String) {
        #expect(skipping(text, depth: 0, limit: 8) == error)
    }

    @Test(
        arguments: [
            ("[]", 0, "Nesting depth exceeded 0 at line 1, column 2 (byte 1)"), ("[]", 1, "to 2, depth 0"),
            ("[[]]", 1, "Nesting depth exceeded 1 at line 1, column 3 (byte 2)"), ("[[]]", 2, "to 4, depth 0"),
            ("[[[]]]", 2, "Nesting depth exceeded 2 at line 1, column 4 (byte 3)"), ("[[[]]]", 3, "to 6, depth 0"),
            ("[[],[]]", 2, "to 7, depth 0"), ("[[[],[]]]", 3, "to 9, depth 0"),
        ] as [(String, Cardinal, String)]
    )
    func `a value nested past the limit is refused`(_ text: String, _ limit: Cardinal, _ outcome: String) {
        #expect(skipping(text, depth: 0, limit: limit) == outcome)
    }

    @Test(arguments: [("[", 0), ("{", 0), ("[[", 1), ("{{", 1)] as [(String, Cardinal)])
    func `a token that opens past the limit is refused`(_ text: String, _ limit: Cardinal) {
        guard case .failure(.depthExceeded(_, let refused)) = tokens(text, limit: limit) else {
            Issue.record("accepted or failed otherwise")
            return
        }
        #expect(Cardinal(UInt(clamping: refused)) == limit)
    }
}

private func skippingBody(_ text: String, limit: Int) -> String {
    let bytes = Array(text.utf8).map(Byte.init(bitPattern:))
    return skippingBody(bytes.span, limit: limit)
}

private func skippingBody(_ span: borrowing Swift::Span<Byte>, limit: Int) -> String {
    var scanner = Lexer.Scanner(span)
    var depth = 1
    do throws(IETF.RFC.`8259`.Error) {
        try IETF.RFC.`8259`.Pull.Tokens.skipContainerBodyBalanced(scanner: &scanner, depth: &depth, limit: limit)
        return "to \(scanner.position), depth \(depth)"
    } catch {
        return error.description
    }
}

extension IETF.RFC.`8259`.Pull.Tokens.Test.Skipping {
    @Test(arguments: [
        ("\"]\",{\"a\":[1]}],", "to 14, depth 0"), ("1", "Unexpected end of input at line 1, column 2 (byte 1), expected JSON value"),
        ("[[]]", "Nesting depth exceeded 2 at line 1, column 3 (byte 2)"),
    ])
    func `the rest of a container is passed over`(_ text: String, _ outcome: String) {
        #expect(skippingBody(text, limit: text == "[[]]" ? 2 : 3) == outcome)
    }
}

extension IETF.RFC.`8259`.Pull.Tokens.Test {
    @Suite struct `Non-ASCII Octet` {}
}

extension IETF.RFC.`8259`.Pull.Tokens.Test.`Non-ASCII Octet` {
    @Test(arguments: [UInt8(0x80), 0xFF])
    func `a literal broken by the octet is an unexpected token`(_ octet: UInt8) {
        guard case .failure(.unexpectedToken(_, let found, _)) = tokens(octets: [0x6E, 0x75, octet, 0x6C]) else {
            Issue.record("accepted or failed otherwise")
            return
        }
        #expect(found == .unknown(Byte(bitPattern: octet)))
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `an escape of the octet is rejected when a string is skipped`(_ octet: UInt8) {
        guard case .failure(.invalidString(_, let reason)) = tokens(octets: [0x22, 0x5C, octet, 0x22]) else {
            Issue.record("accepted or failed otherwise")
            return
        }
        #expect(reason == .invalidEscapeOctet(Byte(bitPattern: octet)))
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `an escape of the octet is rejected when a string is lexed`(_ octet: UInt8) {
        guard case .failure(.invalidString(_, let reason)) = lexedString(octets: [0x22, 0x5C, octet, 0x22]) else {
            Issue.record("accepted or failed otherwise")
            return
        }
        #expect(reason == .invalidEscapeOctet(Byte(bitPattern: octet)))
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `the octet in a unicode escape is rejected`(_ octet: UInt8) {
        let octets: [UInt8] = [0x22, 0x5C, 0x75, 0x30, 0x30, octet, 0x30, 0x22]
        guard case .failure(.invalidString(_, .invalidUnicodeEscape)) = tokens(octets: octets) else {
            Issue.record("skip accepted or failed otherwise")
            return
        }
        guard case .failure(.invalidString(_, .invalidUnicodeEscape)) = lexedString(octets: octets) else {
            Issue.record("lex accepted or failed otherwise")
            return
        }
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `the octet in a low surrogate escape is rejected`(_ octet: UInt8) {
        let octets: [UInt8] = [0x22, 0x5C, 0x75, 0x44, 0x38, 0x33, 0x44, 0x5C, 0x75, 0x44, octet, 0x30, 0x30, 0x22]
        if case .success = tokens(octets: octets) { Issue.record("skip accepted") }
        guard case .failure(.invalidString(_, .invalidUnicodeEscape)) = lexedString(octets: octets) else {
            Issue.record("lex accepted or failed otherwise")
            return
        }
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `the octet inside a string is refused as not UTF-8`(_ octet: UInt8) {
        let octets: [UInt8] = [0x22, 0x61, 0x5C, 0x6E, octet, 0x22]
        if case .success = tokens(octets: octets) { Issue.record("skip accepted") }
        guard case .failure(.invalidUTF8(_, Byte(bitPattern: octet))) = lexedString(octets: octets) else {
            Issue.record("lex accepted or failed otherwise")
            return
        }
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `the octet where a digit must come ends a number as missing digits`(_ octet: UInt8) {
        for octets: [UInt8] in [[0x2D, octet], [0x31, 0x2E, octet], [0x31, 0x65, octet], [0x31, 0x65, 0x2B, octet]] {
            guard case .failure(.invalidNumber(_, .missingDigits)) = lexedNumber(octets: octets) else {
                Issue.record("\(octets) accepted or failed otherwise")
                continue
            }
            guard case .failure(.invalidNumber(_, .missingDigits)) = skipped(octets: octets) else {
                Issue.record("\(octets) skipped or failed otherwise")
                continue
            }
        }
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `the octet after a number ends it`(_ octet: UInt8) throws {
        let number = try lexedNumber(octets: [0x31, 0x32, octet]).get()
        #expect(number == IETF.RFC.`8259`.Number(unchecked: .integer(12), original: number.original))
        let zero = try lexedNumber(octets: [0x30, octet]).get()
        #expect(zero == IETF.RFC.`8259`.Number(unchecked: .integer(0), original: zero.original))
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `a skipped container steps over the octet`(_ octet: UInt8) {
        for octets: [UInt8] in [[0x5B, octet, 0x5D], [0x5B, 0x5B, octet, 0x5D, 0x5D], [0x7B, 0x5B, octet, 0x5D, 0x7D]] {
            if case .failure(let error) = skipped(octets: octets) {
                Issue.record("\(octets) rejected: \(error)")
            }
        }
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `a skipped container that ends after the octet is unterminated`(_ octet: UInt8) {
        for octets: [UInt8] in [[0x5B, octet], [0x5B, 0x5B, octet, 0x5D]] {
            guard case .failure(.unexpectedEndOfInput) = skipped(octets: octets) else {
                Issue.record("\(octets) accepted or failed otherwise")
                continue
            }
        }
    }

    @Test(arguments: [UInt8(0x80), 0xFF])
    func `a skipped container body steps over the octet`(_ octet: UInt8) {
        let bytes = [octet, 0x5D].map(Byte.init(bitPattern:))
        let stepped = skippedBody(bytes.span)
        #expect(stepped)
    }
}
