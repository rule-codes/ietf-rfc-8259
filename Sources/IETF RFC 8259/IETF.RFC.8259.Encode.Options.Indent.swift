import ASCII
public import Byte

extension IETF.RFC.`8259`.Encode.Options {

    @frozen public struct Indent: Hashable {

        public let bytes: [Byte]

        public init() {
            self.bytes = [ASCII.Code.sp.byte, ASCII.Code.sp.byte]
        }

        public init?(_ text: Swift::String) {
            guard text.utf8.allSatisfy({ $0 == 0x20 || $0 == 0x09 || $0 == 0x0A || $0 == 0x0D }) else { return nil }
            self.bytes = [Byte](utf8: text)
        }
    }
}
