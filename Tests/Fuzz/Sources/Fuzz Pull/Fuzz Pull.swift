import Byte
import IETF_RFC_8259
import Lexer

private typealias Events = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>

@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    var bytes: [Byte] = []
    bytes.reserveCapacity(size)
    for index in 0..<size {
        // SAFETY: libFuzzer gives `size` bytes at `data`, alive for this call.
        if let byte = unsafe data?[index] { bytes.append(Byte(bitPattern: byte)) }
    }

    let tree = read(bytes)
    precondition(accepts(bytes, skipped) == (tree != nil), "skipping a text accepts otherwise than reading it")
    precondition(accepts(bytes, stepped) == (tree != nil), "skipping each part accepts otherwise than reading the text")

    var found: [Token] = []
    let isRead = accepts(bytes) { events throws(IETF.RFC.`8259`.Error) in
        try tokens(&events, into: &found)
        return true
    }
    if let tree {
        var expected: [Token] = []
        list(tree, into: &expected)
        precondition(isRead && found == expected, "the tokens are not those of the tree")
    }
    return 0
}

private enum Token: Equatable {
    case kind(IETF.RFC.`8259`.Token.Kind)
    case string(IETF.RFC.`8259`.Object.Name)
    case number(IETF.RFC.`8259`.Number)
}

private func read(_ bytes: [Byte]) -> IETF.RFC.`8259`.Value? {
    do throws(IETF.RFC.`8259`.Error) { return try IETF.RFC.`8259`.Decode.parse(bytes) } catch { return nil }
}

private func accepts(_ bytes: [Byte], _ read: (inout Events) throws(IETF.RFC.`8259`.Error) -> Bool) -> Bool {
    let span = bytes.span
    var events = Events(span)
    do throws(IETF.RFC.`8259`.Error) {
        guard try read(&events) else { return false }
        return try events.next() == nil
    } catch {
        return false
    }
}

private func skipped(_ events: inout Events) throws(IETF.RFC.`8259`.Error) -> Bool {
    try events.skip()
    return true
}

private func stepped(_ events: inout Events) throws(IETF.RFC.`8259`.Error) -> Bool {
    guard let first = events.peek()?.bitPattern, first == 0x5B || first == 0x7B else { return try skipped(&events) }
    let end: UInt8 = first == 0x5B ? 0x5D : 0x7D
    _ = try events.next()
    if events.peek()?.bitPattern == end { return try events.next() != nil }
    while true {
        if first == 0x7B {
            guard try events.next() == .string else { return false }
            _ = try events.currentString()
            guard try events.next() == .colon else { return false }
        }
        try events.skip()
        if events.peek()?.bitPattern == end { return try events.next() != nil }
        guard try events.next() == .comma else { return false }
    }
}

private func tokens(_ events: inout Events, into tokens: inout [Token]) throws(IETF.RFC.`8259`.Error) {
    while let kind = try events.next() {
        switch kind {
        case .string: tokens.append(.string(IETF.RFC.`8259`.Object.Name(try events.currentString())))
        case .number: tokens.append(.number(try events.currentNumber()))
        default: tokens.append(.kind(kind))
        }
    }
}

private func list(_ value: IETF.RFC.`8259`.Value, into tokens: inout [Token]) {
    switch value {
    case .null: tokens.append(.kind(.null))
    case .bool(let bool): tokens.append(.kind(bool ? .true : .false))
    case .number(let number): tokens.append(.number(number))
    case .string(let string): tokens.append(.string(IETF.RFC.`8259`.Object.Name(string)))

    case .array(let array):
        tokens.append(.kind(.arrayStart))
        for (index, element) in array.enumerated() {
            if index > 0 { tokens.append(.kind(.comma)) }
            list(element, into: &tokens)
        }
        tokens.append(.kind(.arrayEnd))

    case .object(let object):
        tokens.append(.kind(.objectStart))
        for (index, member) in object.enumerated() {
            if index > 0 { tokens.append(.kind(.comma)) }
            tokens.append(.string(IETF.RFC.`8259`.Object.Name(member.key)))
            tokens.append(.kind(.colon))
            list(member.value, into: &tokens)
        }
        tokens.append(.kind(.objectEnd))
    }
}
