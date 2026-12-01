public import Byte

extension IETF.RFC.`8259`.Number.Original {
    @usableFromInline
    internal enum Storage: Sendable, Hashable {
        case inline(Inline)
        case heap([Byte])
    }
}
