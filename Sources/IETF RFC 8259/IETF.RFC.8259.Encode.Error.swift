public import Cardinal

extension IETF.RFC.`8259`.Encode {
    @frozen public enum Error: Swift.Error, Hashable {

        case depthExceeded(maxDepth: Cardinal)
    }
}
