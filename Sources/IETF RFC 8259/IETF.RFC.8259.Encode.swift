public import Byte
import Cardinal

extension IETF.RFC.`8259` {

    public enum Encode {}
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

    @_disfavoredOverload
    @inlinable
    public static func encode(
        _ value: IETF.RFC.`8259`.Value,
        options: IETF.RFC.`8259`.Encode.Options = IETF.RFC.`8259`.Encode.Options()
    ) -> [Byte] {
        var buffer: [Byte] = []
        buffer.reserveCapacity(minimumCount(value, options: options))
        encode(value, into: &buffer, options: options)
        return buffer
    }

    @inlinable
    public static func encode<Buffer: Swift.RangeReplaceableCollection>(
        _ value: IETF.RFC.`8259`.Value,
        into buffer: inout Buffer,
        options: IETF.RFC.`8259`.Encode.Options = IETF.RFC.`8259`.Encode.Options()
    ) where Buffer.Element == Byte {
        var bytes = Bytes(Buffer())
        swap(&bytes.storage, &buffer)
        encode(value, into: &bytes, options: options)
        swap(&bytes.storage, &buffer)
    }
}

extension IETF.RFC.`8259`.Encode {

    @usableFromInline
    static func minimumCount(
        _ value: IETF.RFC.`8259`.Value,
        options: IETF.RFC.`8259`.Encode.Options
    ) -> Int {
        let count =
            options.prettyPrint
            ? minimumCount(value, depth: 0, line: 1, indent: size(options.indent.bytes.count), name: 4)
            : minimumCount(value, depth: 0, line: 0, indent: 0, name: 3)
        return Int(clamping: count)
    }

    private static func minimumCount(
        _ value: IETF.RFC.`8259`.Value,
        depth: Int,
        line: Cardinal,
        indent: Cardinal,
        name: Cardinal
    ) -> Cardinal {
        switch value {
        case .null, .bool(true): return 4
        case .bool(false): return 5
        case .number(let number): return size(number.original.count)
        case .string(let string): return size(string.utf8.count).add.saturating(2)

        case .array(let array):
            guard depth < Encoder.recursion else { return 2 }
            let inner = line.add.saturating(indent)
            var total = minimumFrame(count: array.count, line: line)
            for element in array {
                total = total.add.saturating(inner).add.saturating(
                    minimumCount(element, depth: depth &+ 1, line: inner, indent: indent, name: name)
                )
            }
            return total

        case .object(let object):
            guard depth < Encoder.recursion else { return 2 }
            let inner = line.add.saturating(indent)
            var total = minimumFrame(count: object.count, line: line)
            for (key, value) in object {
                total = total.add.saturating(inner).add.saturating(size(key.utf8.count)).add.saturating(name)
                    .add.saturating(minimumCount(value, depth: depth &+ 1, line: inner, indent: indent, name: name))
            }
            return total
        }
    }

    private static func minimumFrame(count: Int, line: Cardinal) -> Cardinal {
        count == 0 ? 2 : size(count).add.saturating(1).add.saturating(line)
    }

    private static func size(_ count: Int) -> Cardinal {
        Cardinal(UInt(clamping: count))
    }
}
