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

    @Test(arguments: [("0", Int64(0)), ("-0", 0), ("123", 123), ("-9223372036854775808", .min), ("9223372036854775807", .max)])
    func `an integer keeps its value and its text`(_ text: String, _ expected: Int64) throws {
        let number = try number(text).get()
        #expect(number.int64 == expected)
        #expect(number.original.string == text)
    }

    @Test
    func `an integer past Int64 is unsigned, and one past UInt64 is a double`() throws {
        #expect(try number("9223372036854775808").get().uint64 == 9_223_372_036_854_775_808)
        let large = try number("18446744073709551616").get()
        #expect(large.isFloatingPoint)
        #expect(large.double == 18_446_744_073_709_551_616.0)
    }

    @Test(arguments: [("1.5", 1.5), ("-3.25e-7", -3.25e-7), ("1E+2", 100.0), ("123456789012345678901234567890.5", 1.2345678901234568e29)])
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
