import Byte
import IETF_RFC_8259
import Ordinal
import Testing

enum `IETF.RFC.8259.Number.Original Tests` {}

extension `IETF.RFC.8259.Number.Original Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Number.Original Tests`.Test {

    @Test(arguments: ["0", "12345678901234567890123", "123456789012345678901234"])
    func `a number's text is kept byte for byte, inline and past 23 bytes`(_ text: String) throws {
        let bytes = [Byte](utf8: text)
        let original = try #require(IETF.RFC.`8259`.Number.Original(bytes))
        #expect(original == IETF.RFC.`8259`.Number.Original(utf8: text))
        #expect(original == IETF.RFC.`8259`.Number.Original(bytes.span))
        #expect(original.bytes == bytes)
        #expect(original.string == text)
        #expect(original.indices.map { original[Ordinal(UInt($0))] } == bytes)
        #expect(original[Ordinal(UInt(bytes.count))] == nil)
    }
}

extension `IETF.RFC.8259.Number.Original Tests`.Test {

    @Test(
        .tags(.`section 6`, .`rule number`, .`rule int`, .`rule zero`, .`rule digit1-9`, .`rule minus`, .`rule frac`, .`rule decimal-point`, .`rule exp`, .`rule e`, .`rule plus`),
        arguments: ["abc", "", "-", "+1", "01", "1.", ".5", "1e", "1e+", "nan", "inf", "-inf", "Infinity", " 1", "1 ", "1,2"]
    )
    func `text outside the number grammar of section 6 is no number`(_ text: String) {
        #expect(IETF.RFC.`8259`.Number.Original(utf8: text) == nil)
        let bytes = [Byte](utf8: text)
        #expect(IETF.RFC.`8259`.Number.Original(bytes) == nil)
        #expect(IETF.RFC.`8259`.Number.Original(bytes.span) == nil)
    }
}
