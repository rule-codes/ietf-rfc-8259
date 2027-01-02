public import ASCII
public import Byte
public import Cardinal

extension IETF.RFC.`8259`.Encode.Encoder {

    @inlinable
    mutating func encodeDeep<Buffer: Swift.RangeReplaceableCollection>(
        _ value: IETF.RFC.`8259`.Value,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == Byte {
        var pending: [Step] = [.value(value)]
        while let step = pending.popLast() {
            switch step {
            case .value(.array(let array)):
                try open(ASCII.Code.leftBracket.byte, into: &buffer)
                pending.append(.close(ASCII.Code.rightBracket.byte, empty: array.isEmpty))
                for (offset, element) in array.enumerated().reversed() {
                    pending.append(.value(element))
                    pending.append(.line(comma: offset > 0))
                }

            case .value(.object(let object)):
                try open(ASCII.Code.leftBrace.byte, into: &buffer)
                pending.append(.close(ASCII.Code.rightBrace.byte, empty: object.isEmpty))
                let members = options.sortKeys ? object.membersInNameOrder : object._storage
                for (offset, member) in members.enumerated().reversed() {
                    pending.append(.value(member.value))
                    pending.append(.name(member.key))
                    pending.append(.line(comma: offset > 0))
                }

            case .value(let scalar):
                try encode(scalar, into: &buffer)

            case .line(let comma):
                if comma { buffer.append(ASCII.Code.comma.byte) }
                appendLine(into: &buffer)

            case .name(let name):
                encodeString(name, into: &buffer)
                buffer.append(ASCII.Code.colon.byte)
                if options.prettyPrint { buffer.append(ASCII.Code.sp.byte) }

            case .close(let bracket, let empty):
                depth -= 1
                if !empty { appendLine(into: &buffer) }
                buffer.append(bracket)
            }
        }
    }

    @inlinable
    mutating func open<Buffer: Swift.RangeReplaceableCollection>(
        _ bracket: Byte,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == Byte {
        buffer.append(bracket)
        guard depth < limit else {
            throw .depthExceeded(maxDepth: Cardinal(UInt(clamping: limit)))
        }
        depth += 1
    }

    @inlinable
    func appendLine<Buffer: Swift.RangeReplaceableCollection>(
        into buffer: inout Buffer
    ) where Buffer.Element == Byte {
        guard options.prettyPrint else { return }
        buffer.append(ASCII.Code.lf.byte)
        appendIndent(into: &buffer)
    }
}
