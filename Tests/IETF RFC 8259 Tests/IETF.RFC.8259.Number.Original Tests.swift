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
    func `a number's text is kept byte for byte, inline and past 23 bytes`(_ text: String) {
        let bytes = [Byte](utf8: text)
        let original = IETF.RFC.`8259`.Number.Original(bytes)
        #expect(original == IETF.RFC.`8259`.Number.Original(utf8: text))
        #expect(original.bytes == bytes)
        #expect(original.string == text)
        #expect(original.indices.map { original[Ordinal(UInt($0))] } == bytes)
    }
}
