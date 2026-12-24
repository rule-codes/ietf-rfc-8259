extension IETF.RFC.`8259`.Object {

    @frozen public struct Name: Sendable {
        public let text: String

        @inlinable
        public init(_ text: String) {
            self.text = text
        }
    }
}

extension IETF.RFC.`8259`.Object.Name: Hashable {

    @inlinable
    public static func == (lhs: Self, rhs: Self) -> Bool {
        IETF.RFC.`8259`.equal(lhs.text, rhs.text)
    }

    public func hash(into hasher: inout Hasher) {
        var text = text
        text.withUTF8 { unsafe hasher.combine(bytes: UnsafeRawBufferPointer($0)) }
        hasher.combine(0xFF as UInt8)
    }
}
