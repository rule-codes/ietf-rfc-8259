public import Byte

extension IETF.RFC.`8259` {

    public enum Decode {}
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
        try finish(&events)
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
        while true {
            var value: IETF.RFC.`8259`.Value
            guard let byte = events.peek(), !events.isConsumed else {
                throw .unexpectedEndOfInput(at: position(of: events), expected: .value)
            }
            switch byte.underlying {
            case 0x22:
                value = .string(try events.currentString())

            case 0x2D, 0x30...0x39:
                value = .number(try events.currentNumber())

            case 0x5B:
                _ = try events.next()
                try deepen(events, past: stack.count)
                if try take(.rightBracket, events: &events, else: .arrayEnd) {
                    value = .array(IETF.RFC.`8259`.Array([]))
                    break
                }
                if let outer = open.take() { stack.append(outer) }
                open = .array(reserved())
                continue

            case 0x7B:
                _ = try events.next()
                try deepen(events, past: stack.count)
                if try take(.rightBrace, events: &events, else: .objectEnd) {
                    value = .object(IETF.RFC.`8259`.Object([]))
                    break
                }
                let key = try key(events: &events)
                if let outer = open.take() { stack.append(outer) }
                open = .object(reserved(), key: key)
                continue

            default:
                value = try literal(events: &events)
            }
            while let frame = open.take() {
                switch consume frame {
                case .array(var elements):
                    elements.append(value)
                    if try ends(.rightBracket, events: &events, else: .arrayEnd) {
                        value = .array(IETF.RFC.`8259`.Array(elements))
                        open = stack.popLast()
                        continue
                    }
                    open = .array(elements)

                case .object(var members, let key):
                    members.append((key: key, value: value))
                    if try ends(.rightBrace, events: &events, else: .objectEnd) {
                        value = .object(IETF.RFC.`8259`.Object(members))
                        open = stack.popLast()
                        continue
                    }
                    open = .object(members, key: try self.key(events: &events))
                }
                break
            }
            if open == nil {
                return value
            }
        }
    }
}

extension IETF.RFC.`8259`.Decode {

    @usableFromInline static let ceiling = 1024

    @inlinable
    public static func members(
        _ bytes: borrowing Swift.Span<Byte>,
        _ member: (String, IETF.RFC.`8259`.Value) -> Void
    ) throws(IETF.RFC.`8259`.Error) -> Bool {
        var events = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>(bytes, limit: 512)
        guard events.peek() == ASCII.Code.leftBrace.byte else {
            _ = try parse(bytes)
            return false
        }
        _ = try events.next()
        if try !take(.rightBrace, events: &events, else: .objectEnd) {
            repeat {
                let key = try key(events: &events)
                member(key, try value(events: &events))
            } while try !ends(.rightBrace, events: &events, else: .objectEnd)
        }
        try finish(&events)
        return true
    }

    @inlinable
    static func reserved<Element>() -> [Element] {
        var elements: [Element] = []
        elements.reserveCapacity(4)
        return elements
    }

    @inlinable
    static func finish(
        _ events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>
    ) throws(IETF.RFC.`8259`.Error) {
        if events.peek() != nil {
            throw .trailingContent(at: position(of: events))
        }
    }

    @inlinable
    static func position(
        of events: borrowing Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>
    ) -> IETF.RFC.`8259`.Position {
        _position(at: events.position, scanner: events.scanner)
    }

    @inlinable
    static func deepen(
        _ events: borrowing Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>,
        past outer: Int
    ) throws(IETF.RFC.`8259`.Error) {
        guard outer &+ 1 < ceiling else {
            throw .depthExceeded(at: position(of: events), limit: ceiling)
        }
    }

    @inlinable
    static func literal(
        events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>
    ) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Value {
        switch events.peek() {
        case ASCII.Code.colon.byte, ASCII.Code.comma.byte, ASCII.Code.rightBracket.byte, ASCII.Code.rightBrace.byte:
            throw unexpected(&events, expected: .value)

        default:
            break
        }
        return switch try events.next() {
        case .`true`: .bool(true)
        case .`false`: .bool(false)
        default: .null
        }
    }

    @inlinable
    static func take(
        _ closer: ASCII.Code,
        events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>,
        else expected: IETF.RFC.`8259`.Error.Expected
    ) throws(IETF.RFC.`8259`.Error) -> Bool {
        guard let byte = events.peek() else {
            throw .unexpectedEndOfInput(at: position(of: events), expected: expected)
        }
        guard byte == closer.byte else { return false }
        _ = try events.next()
        return true
    }

    @inlinable
    static func ends(
        _ closer: ASCII.Code,
        events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>,
        else expected: IETF.RFC.`8259`.Error.Expected
    ) throws(IETF.RFC.`8259`.Error) -> Bool {
        switch events.peek() {
        case ASCII.Code.comma.byte:
            events.scanner.advance()
            return false

        case closer.byte:
            _ = try events.next()
            return true

        case nil:
            throw .unexpectedEndOfInput(at: position(of: events), expected: expected)

        case _:
            throw unexpected(&events, expected: .commaOrEnd)
        }
    }

    @inlinable
    static func key(
        events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>
    ) throws(IETF.RFC.`8259`.Error) -> String {
        guard events.peek() == ASCII.Code.quotationMark.byte else {
            throw unexpected(&events, expected: .objectKey)
        }
        let key = try events.currentString()
        guard events.peek() == ASCII.Code.colon.byte else {
            throw unexpected(&events, expected: .colon)
        }
        events.scanner.advance()
        return key
    }

    @usableFromInline
    static func unexpected(
        _ events: inout Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>,
        expected: IETF.RFC.`8259`.Error.Expected
    ) -> IETF.RFC.`8259`.Error {
        guard let byte = events.peek() else {
            return .unexpectedEndOfInput(at: position(of: events), expected: expected)
        }
        let place = position(of: events)
        do throws(IETF.RFC.`8259`.Error) {
            return .unexpectedToken(at: place, found: try events.next() ?? .unknown(byte), expected: expected)
        } catch {
            return .unexpectedToken(at: place, found: .unknown(byte), expected: expected)
        }
    }
}
