import ASCII

extension IETF.RFC.`8259`.Encode.Encoder {

    @usableFromInline
    mutating func encodeDeep<Buffer: Swift.RangeReplaceableCollection>(
        _ value: IETF.RFC.`8259`.Value,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == UInt8 {
        var pending: [Step] = [.value(value)]
        while let step = pending.popLast() {
            switch step {
            case .value(.array(let array)):
                try open(ASCII.Code.leftBracket.underlying, into: &buffer)
                pending.append(.close(ASCII.Code.rightBracket.underlying, empty: array.isEmpty))
                for (offset, element) in array.enumerated().reversed() {
                    pending.append(.value(element))
                    pending.append(.line(comma: offset > 0))
                }

            case .value(.object(let object)):
                try open(ASCII.Code.leftBrace.underlying, into: &buffer)
                pending.append(.close(ASCII.Code.rightBrace.underlying, empty: object.isEmpty))
                var members = object.map { (key: $0.key, value: $0.value) }
                if options.sortKeys {
                    members.sort { $0.key.utf8.lexicographicallyPrecedes($1.key.utf8) }
                }
                for (offset, member) in members.enumerated().reversed() {
                    pending.append(.value(member.value))
                    pending.append(.name(member.key))
                    pending.append(.line(comma: offset > 0))
                }

            case .value(let scalar):
                try encode(scalar, into: &buffer)

            case .line(let comma):
                if comma { buffer.append(ASCII.Code.comma.underlying) }
                appendLine(into: &buffer)

            case .name(let name):
                encodeString(name, into: &buffer)
                buffer.append(ASCII.Code.colon.underlying)
                if options.prettyPrint { buffer.append(ASCII.Code.sp.underlying) }

            case .close(let bracket, let empty):
                depth -= 1
                if !empty { appendLine(into: &buffer) }
                buffer.append(bracket)
            }
        }
    }

    private mutating func open<Buffer: Swift.RangeReplaceableCollection>(
        _ bracket: UInt8,
        into buffer: inout Buffer
    ) throws(IETF.RFC.`8259`.Encode.Error) where Buffer.Element == UInt8 {
        buffer.append(bracket)
        guard depth < limit else {
            throw .depthExceeded(maxDepth: limit)
        }
        depth += 1
    }

    private func appendLine<Buffer: Swift.RangeReplaceableCollection>(
        into buffer: inout Buffer
    ) where Buffer.Element == UInt8 {
        guard options.prettyPrint else { return }
        buffer.append(ASCII.Code.lf.underlying)
        appendIndent(into: &buffer)
    }
}
