import ASCII
import Byte
import IETF_RFC_8259
import Testing

enum `IETF.RFC.8259.Error Tests` {}

extension `IETF.RFC.8259.Error Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Error Tests`.Test {

    @Test(arguments: [
        (IETF.RFC.`8259`.Error.Expected.value, "JSON value"), (.objectKey, "object key (string)"), (.colon, "':'"),
        (.commaOrEnd, "',' or end of container"), (.arrayEnd, "']'"), (.objectEnd, "'}'"), (.endOfInput, "end of input"),
    ])
    func `what was expected is named`(_ expected: IETF.RFC.`8259`.Error.Expected, _ text: String) {
        #expect(expected.description == text)
    }

    @Test(arguments: [
        (IETF.RFC.`8259`.Error.Number.leadingZeros, "leading zeros not permitted"),
        (.missingDigits(context: "fraction"), "missing digits in fraction"), (.invalidExponent, "invalid exponent format"),
        (.overflow, "number overflow"), (.empty, "empty number"),
    ])
    func `what is wrong with a number is named`(_ reason: IETF.RFC.`8259`.Error.Number, _ text: String) {
        #expect(reason.description == text)
    }

    @Test(arguments: [
        (IETF.RFC.`8259`.Error.String.invalidEscape(.x), #"invalid escape sequence '\\' + 0x78"#),
        (.invalidEscapeOctet(Byte(bitPattern: 0xFF)), #"invalid escape sequence '\\' + 0xff"#),
        (.invalidUnicodeEscape, #"invalid \uXXXX escape sequence"#), (.unterminated, "unterminated string"),
        (.controlCharacter(.us), "unescaped control character 0x1f"),
    ])
    func `what is wrong with a string is named`(_ reason: IETF.RFC.`8259`.Error.String, _ text: String) {
        #expect(reason.description == text)
    }

    @Test(
        arguments: [
            ([0x22, 0xFF, 0x22], "Invalid UTF-8 byte 0xff at line 1, column 2 (byte 1)"),
            ([0x5B, 0x31], "Unexpected end of input at line 1, column 3 (byte 2), expected ']'"),
            ([0x31, 0x20, 0x32], "Unexpected content after JSON value at line 1, column 3 (byte 2)"),
            ([0x5B, 0x0A, 0x2C], "Unexpected ',' at line 2, column 1 (byte 2), expected JSON value"),
            ([0x5B, 0x31, 0x20, 0x32, 0x5D], "Unexpected number at line 1, column 4 (byte 3), expected ',' or end of container"),
            ([0x5B, 0x31, 0x20, 0x78], "Unexpected 0x78 at line 1, column 4 (byte 3), expected ',' or end of container"),
            ([0x31, 0x20, 0x78], "Unexpected content after JSON value at line 1, column 3 (byte 2)"),
            ([0x30, 0x31], "Invalid number at line 1, column 1 (byte 0): leading zeros not permitted"),
            ([0x22], "Invalid string at line 1, column 1 (byte 0): unterminated string"),
        ] as [([UInt8], String)]
    )
    func `an error is described with its line and column`(_ octets: [UInt8], _ text: String) {
        let error = #expect(throws: IETF.RFC.`8259`.Error.self) {
            try IETF.RFC.`8259`.Decode.parse(octets.map(Byte.init(bitPattern:)))
        }
        #expect(error?.description == text)
    }
}
