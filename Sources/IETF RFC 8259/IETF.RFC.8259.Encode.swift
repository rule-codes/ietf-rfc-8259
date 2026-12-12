extension IETF.RFC.`8259` {

    @frozen public enum Encode {}
}

extension IETF.RFC.`8259`.Encode.Error: CustomStringConvertible {
    public var description: String {
        switch self {
        case .depthExceeded(let maxDepth):
            var text = "JSON encoding exceeded maximum depth of "
            text += Swift::String(maxDepth)
            return text
        }
    }
}

extension IETF.RFC.`8259`.Encode {

    @inlinable
    public static func encode(
        _ value: IETF.RFC.`8259`.Value,
        options: IETF.RFC.`8259`.Encode.Options = IETF.RFC.`8259`.Encode.Options()
    ) -> [UInt8] {
        var buffer: [UInt8] = []
        var encoder = Encoder(options: options)
        do throws(IETF.RFC.`8259`.Encode.Error) {
            try encoder.encode(value, into: &buffer)
        } catch {
            preconditionFailure(
                "JSON encoding exceeded maximum depth despite non-throwing contract: \(error)"
            )
        }
        return buffer
    }

    @inlinable
    public static func encode<Buffer: Swift.RangeReplaceableCollection>(
        _ value: IETF.RFC.`8259`.Value,
        into buffer: inout Buffer,
        options: IETF.RFC.`8259`.Encode.Options = IETF.RFC.`8259`.Encode.Options()
    ) where Buffer.Element == UInt8 {
        var encoder = Encoder(options: options)
        do throws(IETF.RFC.`8259`.Encode.Error) {
            try encoder.encode(value, into: &buffer)
        } catch {
            preconditionFailure(
                "JSON encoding exceeded maximum depth despite non-throwing contract: \(error)"
            )
        }
    }
}
