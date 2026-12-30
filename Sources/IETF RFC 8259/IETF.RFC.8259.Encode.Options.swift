import Product_Macro

extension IETF.RFC.`8259`.Encode {

    @Memberwise
    @frozen public struct Options: Hashable {

        public var prettyPrint: Bool = false

        public var sortKeys: Bool = false

        public var escapeSlashes: Bool = false

        public var escapeNonASCII: Bool = false

        public var indent: Indent = Indent()
    }
}
