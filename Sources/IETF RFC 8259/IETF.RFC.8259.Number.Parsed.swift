extension IETF.RFC.`8259`.Number {

    @frozen public enum Parsed: Sendable, Hashable {

        case integer(Int64)

        case unsigned(UInt64)

        case float(Double)
    }
}
