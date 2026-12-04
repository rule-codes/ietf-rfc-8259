import Testing

@testable import IETF_RFC_8259

enum `IETF.RFC.8259 Tests` {}

extension `IETF.RFC.8259 Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
    }
}

extension `IETF.RFC.8259 Tests`.Test.Unit {

    @Test
    func `Value.null is .null case`() {
        let value: IETF.RFC.`8259`.Value = .null
        if case .null = value {} else { Issue.record("Expected .null") }
    }

    @Test
    func `Value.bool roundtrips`() {
        let t: IETF.RFC.`8259`.Value = .bool(true)
        let f: IETF.RFC.`8259`.Value = .bool(false)
        if case .bool(let v) = t {
            #expect(v == true)
        } else {
            Issue.record("Expected .bool(true)")
        }
        if case .bool(let v) = f {
            #expect(v == false)
        } else {
            Issue.record("Expected .bool(false)")
        }
    }

    @Test
    func `Value.string roundtrips`() {
        let v: IETF.RFC.`8259`.Value = .string("hello")
        if case .string(let s) = v {
            #expect(s == "hello")
        } else {
            Issue.record("Expected .string")
        }
    }

    @Test
    func `Object preserves insertion order`() {
        let pairs: [(String, IETF.RFC.`8259`.Value)] = [
            ("a", .number(IETF.RFC.`8259`.Number(1))),
            ("b", .number(IETF.RFC.`8259`.Number(2))),
            ("c", .number(IETF.RFC.`8259`.Number(3))),
        ]
        let object = IETF.RFC.`8259`.Object(pairs)
        let keys = object.map { $0.key }
        #expect(keys == ["a", "b", "c"])
    }

    @Test
    func `Array preserves element order`() {
        let elements: [IETF.RFC.`8259`.Value] = [.bool(true), .bool(false), .null]
        let array = IETF.RFC.`8259`.Array(elements)
        #expect(array.count == 3)
        if case .bool(let v) = array[0] {
            #expect(v == true)
        } else {
            Issue.record("Expected .bool(true)")
        }
        if case .bool(let v) = array[1] {
            #expect(v == false)
        } else {
            Issue.record("Expected .bool(false)")
        }
        if case .null = array[2] {} else { Issue.record("Expected .null") }
    }

    @Test
    func `Number from Int round-trips`() {
        let n = IETF.RFC.`8259`.Number(42)
        #expect(n.int64 == 42)
    }

    @Test
    func `Number from Double round-trips`() {
        let n = IETF.RFC.`8259`.Number(3.14)
        #expect(n.double == 3.14)
    }

    @Test
    func `Token.Kind covers RFC 8259 structural characters`() {
        let kinds: [IETF.RFC.`8259`.Token.Kind] = [
            .objectStart, .objectEnd,
            .arrayStart, .arrayEnd,
            .colon, .comma,
            .null, .`true`, .`false`,
            .string, .number,
        ]

        #expect(kinds.count == 11)
    }

    @Test
    func `Error.unexpectedEndOfInput exists with expected payload`() {
        let pos = IETF.RFC.`8259`.Position(offset: .zero, location: .init(line: 1, column: 1))
        let err: IETF.RFC.`8259`.Error = .unexpectedEndOfInput(at: pos, expected: .value)
        if case .unexpectedEndOfInput(let p, let exp) = err {
            #expect(p.offset == .zero)
            #expect(exp == .value)
        } else {
            Issue.record("Expected .unexpectedEndOfInput")
        }
    }

    @Test
    func `Value.string description escapes control characters`() {
        let value: IETF.RFC.`8259`.Value = .string("a\"b\\c\n\r\t\u{08}\u{0C}\u{00}\u{1F}\r\nd")
        #expect(value.description == #""a\"b\\c\n\r\t\b\f\u0000\u001F\r\nd""#)
    }

    @Test
    func `Object description escapes keys`() {
        let object: IETF.RFC.`8259`.Object = ["k\"\n\u{01}": .string("v")]
        #expect(object.description == #"{"k\"\n\u0001": "v"}"#)
    }

    @Test
    func `Token.string description escapes control characters`() {
        let token: IETF.RFC.`8259`.Token = .string("x\ty")
        #expect(token.description == #""x\ty""#)
    }

    @Test
    func `Value subscript reads an array element at an ordinal position`() {
        let value: IETF.RFC.`8259`.Value = .array([.bool(true), .null])
        let first: Ordinal = 0
        let second: Ordinal = 1
        let third: Ordinal = 2
        #expect(value[first] == .bool(true))
        #expect(value[second] == .null)
        #expect(value[third] == nil)
        #expect(IETF.RFC.`8259`.Value.null[first] == nil)
    }

    @Test
    func `Number is built from any binary integer`() {
        #expect(IETF.RFC.`8259`.Number(42).int64 == 42)
        #expect(IETF.RFC.`8259`.Number(UInt8(7)).int64 == 7)
        #expect(IETF.RFC.`8259`.Number(-3).description == "-3")
    }
}
