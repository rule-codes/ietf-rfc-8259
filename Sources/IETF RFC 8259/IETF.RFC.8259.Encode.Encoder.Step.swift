import Byte

extension IETF.RFC.`8259`.Encode.Encoder {

    @usableFromInline
    internal enum Step {
        case value(IETF.RFC.`8259`.Value)
        case line(comma: Bool)
        case name(Swift::String)
        case close(Byte, empty: Bool)
    }
}
