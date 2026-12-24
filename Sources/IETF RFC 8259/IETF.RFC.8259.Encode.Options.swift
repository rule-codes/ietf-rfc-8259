extension IETF.RFC.`8259`.Encode {

    @frozen public struct Options: Hashable {

        public var prettyPrint: Bool

        public var sortKeys: Bool

        public var escapeSlashes: Bool

        public var indent: Indent

        public init(
            prettyPrint: Bool = false,
            sortKeys: Bool = false,
            escapeSlashes: Bool = false,
            indent: Indent = Indent()
        ) {
            self.prettyPrint = prettyPrint
            self.sortKeys = sortKeys
            self.escapeSlashes = escapeSlashes
            self.indent = indent
        }
    }
}
