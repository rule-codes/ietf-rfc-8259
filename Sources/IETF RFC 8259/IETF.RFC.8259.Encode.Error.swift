extension IETF.RFC.`8259`.Encode {
    @frozen public enum Error: Swift.Error, Sendable, Hashable {

        case depthExceeded(maxDepth: Int)
    }
}
