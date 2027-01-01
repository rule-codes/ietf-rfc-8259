import IETF_RFC_8259
import Testing

enum `RFC 8259 UTF-8 Tests` {}

extension `RFC 8259 UTF-8 Tests` {
    @Suite struct Test {}
}

extension `RFC 8259 UTF-8 Tests` {

    static func refusal(_ read: () throws(IETF.RFC.`8259`.Error) -> Void) -> (offset: Int, byte: UInt8)? {
        do throws(IETF.RFC.`8259`.Error) {
            try read()
            return nil
        } catch {
            guard case .invalidUTF8(let position, let byte) = error else { return nil }
            return (Int(bitPattern: position.offset), byte.bitPattern)
        }
    }
}

extension `RFC 8259 UTF-8 Tests` {

    static func skip(_ bytes: borrowing Swift.Span<Byte>) throws(IETF.RFC.`8259`.Error) {
        var scanner = Lexer.Scanner(bytes)
        var depth: Cardinal = 0
        try IETF.RFC.`8259`.Pull.Tokens.skip(value: &scanner, depth: &depth, limit: 64)
    }

    static func current(_ bytes: borrowing Swift.Span<Byte>) throws(IETF.RFC.`8259`.Error) {
        var events = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>(bytes, limit: 4)
        _ = try events.next()
        _ = try events.currentString()
    }
}

extension `RFC 8259 UTF-8 Tests`.Test {

    @Test(
        .tags(.`section 8.1`),
        arguments: [
            ([0x22, 0xFF, 0x22], 1, 0xFF),
            ([0x22, 0xC0, 0xAF, 0x22], 1, 0xC0),
            ([0x22, 0xED, 0xBA, 0xAD, 0x22], 1, 0xED),
            ([0x22, 0x61, 0xC3, 0xA9, 0x80, 0x22], 4, 0x80),
            ([0x22, 0x5C, 0x6E, 0x61, 0xE2, 0x82, 0x22], 4, 0xE2),
            ([0x22, 0xC3, 0x5C, 0x6E, 0x22], 1, 0xC3),
            ([0x7B, 0x22, 0xFF, 0x22, 0x3A, 0x31, 0x7D], 2, 0xFF),
            ([0x7B, 0x22, 0x61, 0x22, 0x3A, 0x22, 0xFF, 0x22, 0x7D], 6, 0xFF),
        ] as [([UInt8], Int, UInt8)]
    )
    func `bytes of a string that are not UTF-8 are refused at the first wrong one`(_ octets: [UInt8], _ offset: Int, _ wrong: UInt8) {
        let bytes = octets.map(Byte.init(bitPattern:))
        let parsed = `RFC 8259 UTF-8 Tests`.refusal { () throws(IETF.RFC.`8259`.Error) in
            _ = try IETF.RFC.`8259`.Decode.parse(bytes)
        }
        #expect(parsed?.offset == offset)
        #expect(parsed?.byte == wrong)
        let members = `RFC 8259 UTF-8 Tests`.refusal { () throws(IETF.RFC.`8259`.Error) in
            _ = try IETF.RFC.`8259`.Decode.members(bytes.span) { _, _ in }
        }
        #expect(members?.offset == offset)
        let skipped = `RFC 8259 UTF-8 Tests`.refusal { () throws(IETF.RFC.`8259`.Error) in
            try `RFC 8259 UTF-8 Tests`.skip(bytes.span)
        }
        #expect(skipped?.offset == offset)
        #expect(skipped?.byte == wrong)
    }

    @Test
    func `a stream refuses the current string`() {
        let bytes: [Byte] = [0x22, 0xFF, 0x22].map { Byte(bitPattern: $0 as UInt8) }
        let refused = `RFC 8259 UTF-8 Tests`.refusal { () throws(IETF.RFC.`8259`.Error) in
            try `RFC 8259 UTF-8 Tests`.current(bytes.span)
        }
        #expect(refused?.offset == 1)
    }

    @Test(.tags(.`rule quotation-mark`, .`rule unescaped`, .`section 8.1`), arguments: ["\u{e9}", "\u{20ac}", "\u{1D11E}", "a\u{e9}b\u{20ac}"])
    func `UTF-8 of every length reads as written`(_ text: String) throws {
        for written in ["\"\(text)\"", "\"\\/\(text)\""] {
            let read = try IETF.RFC.`8259`.Decode.parse([Byte](utf8: written)).string
            #expect(read?.utf8.suffix(text.utf8.count).elementsEqual(text.utf8) == true)
        }
    }
}
