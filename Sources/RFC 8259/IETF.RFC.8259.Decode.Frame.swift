extension IETF.RFC.`8259`.Decode {

    @usableFromInline
    enum Frame {

        case array([IETF.RFC.`8259`.Value])

        case object([(key: String, value: IETF.RFC.`8259`.Value)], key: String)
    }
}
