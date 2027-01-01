import Byte
import Lexer
import Testing

@testable import IETF_RFC_8259

private func string(_ text: String) -> Result<String, IETF.RFC.`8259`.Error> {
    let bytes = Array(text.utf8).map(Byte.init(bitPattern:))
    let span = bytes.span
    var scanner = Lexer.Scanner(span)
    var scratch: [UInt8] = []
    do throws(IETF.RFC.`8259`.Error) {
        return .success(try _lexString(scanner: &scanner, scratch: &scratch))
    } catch {
        return .failure(error)
    }
}

private func number(_ text: String) -> Result<IETF.RFC.`8259`.Number, IETF.RFC.`8259`.Error> {
    let bytes = Array(text.utf8).map(Byte.init(bitPattern:))
    let span = bytes.span
    var scanner = Lexer.Scanner(span)
    do throws(IETF.RFC.`8259`.Error) {
        return .success(try _lexNumber(scanner: &scanner))
    } catch {
        return .failure(error)
    }
}

extension IETF.RFC.`8259`.Pull.Tokens.Test {
    @Suite struct Unit {}
}

extension IETF.RFC.`8259`.Pull.Tokens.Test.Unit {
    @Test(arguments: [
        (#""plain""#, "plain"),
        (#""""#, ""),
        (#""é😀""#, "é😀"),
        (#""a\nb""#, "a\nb"),
        (#""éA after""#, "éA after"),
        (#""\uD83D\uDE00""#, "😀"),
        (#""a longer text than fifteen bytes""#, "a longer text than fifteen bytes"),
    ])
    func `a string's value is its text, with and without escapes`(_ text: String, _ expected: String) throws {
        #expect(try string(text).get() == expected)
    }

    @Test(arguments: [#""open"#, "\"a\u{01}b\"", #""é\x""#])
    func `a string that is not closed, holds a control character or a wrong escape is refused`(_ text: String) {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try string(text).get() }
    }

    @Test(
        .tags(.`rule number`, .`rule int`, .`rule zero`, .`rule digit1-9`, .`rule minus`),
        arguments: [("0", Int64(0)), ("-0", 0), ("123", 123), ("-9223372036854775808", .min), ("9223372036854775807", .max)]
    )
    func `an integer keeps its value and its text`(_ text: String, _ expected: Int64) throws {
        let number = try number(text).get()
        #expect(number.int64 == expected)
        #expect(number.original.string == text)
    }

    @Test(arguments: [
        ("", "Unexpected end of input at line 1, column 1 (byte 0), expected JSON value"), ("1", "Unexpected 0x31 at line 1, column 1 (byte 0), expected JSON value"),
        (#""a\"#, "Unexpected end of input at line 1, column 4 (byte 3), expected JSON value"),
        ("\"\\n\u{1F}\"", "Invalid string at line 1, column 4 (byte 3): unescaped control character 0x1f"),
        (#""\u00"#, "Invalid string at line 1, column 6 (byte 5): invalid \\uXXXX escape sequence"),
        (#""\uD83D\n""#, "Invalid string at line 1, column 9 (byte 8): invalid \\uXXXX escape sequence"),
        (#""\uD83D\u0041""#, "Invalid string at line 1, column 14 (byte 13): invalid \\uXXXX escape sequence"),
    ])
    func `text that is no string is refused where it goes wrong`(_ text: String, _ error: String) {
        guard case .failure(let failure) = string(text) else {
            Issue.record("accepted")
            return
        }
        #expect(failure.description == error)
    }

    @Test(arguments: [#""\u0041\"#, #""\u0041\é""#])
    func `an escape after a hexadecimal one is judged on its own`(_ text: String) {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try IETF.RFC.`8259`.Pull.Tokens.Test.Unit.skip(text) }
    }

    static func skip(_ text: String) throws(IETF.RFC.`8259`.Error) {
        let bytes = Array(text.utf8).map(Byte.init(bitPattern:))
        let span = bytes.span
        var scanner = Lexer.Scanner(span)
        try IETF.RFC.`8259`.Pull.Tokens.skipString(scanner: &scanner)
    }

    @Test
    func `the first and the last pair of surrogates are read`() throws {
        #expect(try string(#""\uD800\uDC00\uDBFF\uDFFF""#).get() == "\u{10000}\u{10FFFF}")
    }

    @Test
    func `reading a value takes a stream out of its first state`() throws {
        let string = [Byte](utf8: #""a""#)
        let content = string.span
        var strings = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>(content)
        let text = try strings.currentString()
        let isStarted = !strings.isPristine
        #expect(text == "a" && isStarted)
        let number = [Byte](utf8: "1")
        let digits = number.span
        var numbers = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>(digits)
        let value = try numbers.currentNumber().int
        let isBegun = !numbers.isPristine
        #expect(value == 1 && isBegun)
    }

    @Test(arguments: ["", "1a", "1.5", "+1"])
    func `text that is no whole number has no integer value`(_ text: String) {
        let bytes = Array(text.utf8).map(Byte.init(bitPattern:))
        #expect(_lexInteger(bytes.span) == nil)
        #expect(text.isEmpty || _lexUnsigned(bytes.span) == nil)
    }

    @Test
    func `a number below Int64 is a double`() throws {
        #expect(try number("-9223372036854775809").get().parsed == .float(-9_223_372_036_854_775_808.0))
    }

    @Test
    func `an integer past Int64 is unsigned, and one past UInt64 is a double`() throws {
        #expect(try number("9223372036854775808").get().uint64 == 9_223_372_036_854_775_808)
        let large = try number("18446744073709551616").get()
        #expect(large.isFloatingPoint)
        #expect(large.double == 18_446_744_073_709_551_616.0)
    }

    @Test(
        .tags(.`rule frac`, .`rule decimal-point`, .`rule exp`, .`rule e`, .`rule plus`),
        arguments: [("1.5", 1.5), ("-3.25e-7", -3.25e-7), ("1E+2", 100.0), ("123456789012345678901234567890.5", 1.2345678901234568e29)]
    )
    func `a number with a fraction or an exponent is a double and keeps its text`(_ text: String, _ expected: Double) throws {
        let number = try number(text).get()
        #expect(number.isFloatingPoint)
        #expect(number.double == expected)
        #expect(number.original.string == text)
    }

    @Test
    func `a number too large for a double is refused`() {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try number("1e400").get() }
    }
}
