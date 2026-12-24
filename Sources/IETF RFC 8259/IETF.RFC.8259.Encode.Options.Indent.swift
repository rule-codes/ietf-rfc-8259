extension IETF.RFC.`8259`.Encode.Options {

    @frozen public struct Indent: Hashable, Sendable {

        public let bytes: [UInt8]

        public init() {
            self.bytes = [0x20, 0x20]
        }

        public init?(_ text: Swift::String) {
            let bytes = Swift::Array(text.utf8)
            guard bytes.allSatisfy({ $0 == 0x20 || $0 == 0x09 || $0 == 0x0A || $0 == 0x0D }) else { return nil }
            self.bytes = bytes
        }
    }
}
