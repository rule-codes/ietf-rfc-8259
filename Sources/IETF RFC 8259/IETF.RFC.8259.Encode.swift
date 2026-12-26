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
        buffer.reserveCapacity(minimumCount(value, options: options))
        var encoder = Encoder(options: options, maxDepth: .max)
        do throws(IETF.RFC.`8259`.Encode.Error) {
            try encoder.encode(value, into: &buffer)
        } catch {}
        return buffer
    }

    @inlinable
    public static func encode<Buffer: Swift.RangeReplaceableCollection>(
        _ value: IETF.RFC.`8259`.Value,
        into buffer: inout Buffer,
        options: IETF.RFC.`8259`.Encode.Options = IETF.RFC.`8259`.Encode.Options()
    ) where Buffer.Element == UInt8 {
        var encoder = Encoder(options: options, maxDepth: .max)
        do throws(IETF.RFC.`8259`.Encode.Error) {
            try encoder.encode(value, into: &buffer)
        } catch {}
    }
}

extension IETF.RFC.`8259`.Encode {

    @usableFromInline
    static func minimumCount(
        _ value: IETF.RFC.`8259`.Value,
        depth: Int = 0,
        options: IETF.RFC.`8259`.Encode.Options
    ) -> Int {
        switch value {
        case .null, .bool(true): 4
        case .bool(false): 5
        case .number(let number): number.original.indices.count
        case .string(let string): string.utf8.count + 2

        case .array(let array):
            depth == IETF.RFC.`8259`.Encode.Encoder.recursion
                ? 2
                : array.reduce(minimumFrame(count: array.count, depth: depth, options: options)) {
                    $0 + minimumCount($1, depth: depth + 1, options: options)
                }

        case .object(let object):
            depth == IETF.RFC.`8259`.Encode.Encoder.recursion
                ? 2
                : object.reduce(minimumFrame(count: object.count, depth: depth, options: options)) {
                    $0 + $1.key.utf8.count + (options.prettyPrint ? 4 : 3)
                        + minimumCount($1.value, depth: depth + 1, options: options)
                }
        }
    }

    private static func minimumFrame(count: Int, depth: Int, options: IETF.RFC.`8259`.Encode.Options) -> Int {
        let compact = max(2, count + 1)
        guard options.prettyPrint, count > 0 else { return compact }
        let width = options.indent.bytes.count
        return compact + count * (1 + (depth + 1) * width) + 1 + depth * width
    }
}
