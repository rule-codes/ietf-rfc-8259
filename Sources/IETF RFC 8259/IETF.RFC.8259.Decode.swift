public import Byte

extension IETF.RFC.`8259` {

    @frozen public enum Decode {}
}

extension IETF.RFC.`8259`.Decode {

    @inlinable
    public static func parse(
        _ bytes: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Value {
        try parse(bytes, limit: 512)
    }

    @inlinable
    public static func parse(
        _ bytes: borrowing Swift.Span<Byte>,
        limit: Cardinal
    ) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Value {
        var events = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>(bytes, limit: limit)
        let value = try self.value(events: &events)
        if try events.next() != nil {
            throw .trailingContent(at: position(of: events))
        }
        return value
    }

    @inlinable
    public static func parse(_ bytes: [Byte]) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Value {
        try parse(bytes.span)
    }

    @inlinable
    public static func value(
        events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>
    ) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Value {
        var open: Frame?
        var stack: [Frame] = []
        var token = try next(&events, expected: .value)
        while true {
            var value: IETF.RFC.`8259`.Value
            switch token {
            case .null:
                value = .null

            case .`true`:
                value = .bool(true)

            case .`false`:
                value = .bool(false)

            case .string:
                value = .string(try events.currentString())

            case .number:
                value = .number(try events.currentNumber())

            case .arrayStart:
                let first = try next(&events, expected: .arrayEnd)
                guard first != .arrayEnd else {
                    value = .array(IETF.RFC.`8259`.Array([]))
                    break
                }
                if let open { stack.append(open) }
                open = .array(reserved())
                token = first
                continue

            case .objectStart:
                let first = try next(&events, expected: .objectEnd)
                guard first != .objectEnd else {
                    value = .object(IETF.RFC.`8259`.Object([]))
                    break
                }
                let key = try key(after: first, events: &events)
                if let open { stack.append(open) }
                open = .object(reserved(), key: key)
                token = try next(&events, expected: .value)
                continue

            case .objectEnd, .arrayEnd, .colon, .comma, .unknown:
                throw unexpected(token, events: &events, expected: .value)
            }
            while let frame = open.take() {
                switch consume frame {
                case .array(var elements):
                    elements.append(value)
                    let next = try next(&events, expected: .arrayEnd)
                    if next == .arrayEnd {
                        value = .array(IETF.RFC.`8259`.Array(elements))
                        open = stack.popLast()
                        continue
                    }
                    guard next == .comma else {
                        throw unexpected(next, events: &events, expected: .commaOrEnd)
                    }
                    open = .array(elements)

                case .object(var members, let key):
                    members.append((key: key, value: value))
                    let next = try next(&events, expected: .objectEnd)
                    if next == .objectEnd {
                        value = .object(IETF.RFC.`8259`.Object(members))
                        open = stack.popLast()
                        continue
                    }
                    guard next == .comma else {
                        throw unexpected(next, events: &events, expected: .commaOrEnd)
                    }
                    let following = try self.next(&events, expected: .objectKey)
                    open = .object(members, key: try self.key(after: following, events: &events))
                }
                break
            }
            if open == nil {
                return value
            }
            token = try next(&events, expected: .value)
        }
    }
}

extension IETF.RFC.`8259`.Decode {

    @inlinable
    public static func members(
        _ bytes: borrowing Swift.Span<Byte>,
        _ member: (String, IETF.RFC.`8259`.Value) -> Void
    ) throws(IETF.RFC.`8259`.Error) -> Bool {
        var events = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>(bytes, limit: 512)
        guard try next(&events, expected: .value) == .objectStart else {
            _ = try parse(bytes)
            return false
        }
        var token = try next(&events, expected: .objectEnd)
        while token != .objectEnd {
            let key = try key(after: token, events: &events)
            member(key, try value(events: &events))
            token = try next(&events, expected: .objectEnd)
            if token == .objectEnd { break }
            guard token == .comma else {
                throw unexpected(token, events: &events, expected: .commaOrEnd)
            }
            token = try next(&events, expected: .objectKey)
            if token == .objectEnd {
                throw unexpected(token, events: &events, expected: .objectKey)
            }
        }
        if try events.next() != nil {
            throw .trailingContent(at: position(of: events))
        }
        return true
    }

    @inlinable
    static func reserved<Element>() -> [Element] {
        var elements: [Element] = []
        elements.reserveCapacity(4)
        return elements
    }

    @inlinable
    static func position(
        of events: borrowing Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>
    ) -> IETF.RFC.`8259`.Position {
        _position(at: events.position, scanner: events.scanner)
    }

    @inlinable
    static func next(
        _ events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>,
        expected: IETF.RFC.`8259`.Error.Expected
    ) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Token.Kind {
        guard let token = try events.next() else {
            throw .unexpectedEndOfInput(at: position(of: events), expected: expected)
        }
        return token
    }

    @inlinable
    static func unexpected(
        _ token: IETF.RFC.`8259`.Token.Kind,
        events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>,
        expected: IETF.RFC.`8259`.Error.Expected
    ) -> IETF.RFC.`8259`.Error {
        .unexpectedToken(at: position(of: events), found: token, expected: expected)
    }

    @inlinable
    static func key(
        after token: IETF.RFC.`8259`.Token.Kind,
        events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>
    ) throws(IETF.RFC.`8259`.Error) -> String {
        guard token == .string else {
            throw unexpected(token, events: &events, expected: .objectKey)
        }
        let key = try events.currentString()
        let colon = try next(&events, expected: .colon)
        guard colon == .colon else {
            throw unexpected(colon, events: &events, expected: .colon)
        }
        return key
    }
}
