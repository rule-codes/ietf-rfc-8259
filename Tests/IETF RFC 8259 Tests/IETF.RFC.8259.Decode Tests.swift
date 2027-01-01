import IETF_RFC_8259
import Standard_Library_Extensions_Test_Support
import Testing

enum `IETF.RFC.8259.Decode Tests` {}

extension `IETF.RFC.8259.Decode Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `IETF.RFC.8259.Decode Tests` {

    static func parse(_ text: String) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Value {
        try IETF.RFC.`8259`.Decode.parse([Byte](utf8: text))
    }
}

extension `IETF.RFC.8259.Decode Tests`.Test.Unit {

    @Test(.tags(.`section 1`, .`section 3`, .`rule value`, .`section 4`, .`section 5`, .`rule array`))
    func `a value reads with its members in order and its numbers' text`() throws {
        let value = try `IETF.RFC.8259.Decode Tests`.parse(#" {"b": [1.50, true, null], "a": "x\n", "b": 2} "#)
        let object = try #require(value.object)
        #expect(object.keys == ["b", "a", "b"])
        #expect(object["a"] == .string("x\n"))
        #expect(object["b"] == 2)
        #expect(object.values.first?.array?.first?.number?.description == "1.50")
    }
}

extension `IETF.RFC.8259.Decode Tests`.Test.`Edge Case` {

    @Test(.tags(.`section 2`))
    func `anything after the value is refused`() {
        #expect {
            try `IETF.RFC.8259.Decode Tests`.parse("1 2")
        } throws: { error in
            guard case .trailingContent = error as? IETF.RFC.`8259`.Error else { return false }
            return true
        }
    }

    @Test
    func `members says whether the text is an object`() throws {
        #expect(try IETF.RFC.`8259`.Decode.members([Byte](utf8: "{}").span) { _, _ in })
        #expect(try !IETF.RFC.`8259`.Decode.members([Byte](utf8: "[1]").span) { _, _ in })
    }

    @Test(.tags(.`section 2`))
    func `empty input is an unexpected end`() {
        #expect {
            try `IETF.RFC.8259.Decode Tests`.parse("  ")
        } throws: { error in
            guard case .unexpectedEndOfInput = error as? IETF.RFC.`8259`.Error else { return false }
            return true
        }
    }
}

extension `IETF.RFC.8259.Decode Tests`.Test.`Edge Case` {

    @Test(.tags(.`section 9`))
    func `nesting deeper than 512 is refused`() throws {
        _ = try `IETF.RFC.8259.Decode Tests`.parse(String(repeating: "[", count: 512) + String(repeating: "]", count: 512))
        #expect {
            try `IETF.RFC.8259.Decode Tests`.parse(String(repeating: "[", count: 513) + String(repeating: "]", count: 513))
        } throws: { error in
            guard case .depthExceeded = error as? IETF.RFC.`8259`.Error else { return false }
            return true
        }
    }
}

extension `IETF.RFC.8259.Decode Tests`.Test.`Edge Case` {

    @Test(.tags(.`section 9`), arguments: [1, 513] as [Int])
    func `a limit of one's own refuses one level past it`(levels: Int) throws {
        let limit = Cardinal(UInt(levels))
        let at = [Byte](utf8: String(repeating: "[", count: levels) + String(repeating: "]", count: levels))
        _ = try IETF.RFC.`8259`.Decode.parse(at.span, limit: limit)

        let past = [Byte](utf8: String(repeating: "[", count: levels + 1) + String(repeating: "]", count: levels + 1))
        #expect(throws: IETF.RFC.`8259`.Error.self) { try IETF.RFC.`8259`.Decode.parse(past.span, limit: limit) }
    }

    @Test
    func `a limit past 1024 ends there`() throws {
        let nested = { (levels: Int) in [Byte](utf8: String(repeating: "[", count: levels) + String(repeating: "]", count: levels)) }
        _ = try IETF.RFC.`8259`.Decode.parse(nested(1024).span, limit: .max)
        #expect {
            try IETF.RFC.`8259`.Decode.parse(nested(1025).span, limit: .max)
        } throws: { error in
            guard case .depthExceeded(let position, limit: 1024) = error as? IETF.RFC.`8259`.Error else { return false }
            return position.offset == 1025
        }
    }

    @Test(arguments: [
        ("[1:2]", IETF.RFC.`8259`.Token.Kind.colon, IETF.RFC.`8259`.Error.Expected.commaOrEnd),
        (#"{"a",1}"#, .comma, .colon),
        ("{1:2}", .number, .objectKey),
        ("[,]", .comma, .value),
    ])
    func `a token out of place is named with what was expected`(
        _ text: String,
        _ found: IETF.RFC.`8259`.Token.Kind,
        _ expected: IETF.RFC.`8259`.Error.Expected
    ) {
        #expect {
            try `IETF.RFC.8259.Decode Tests`.parse(text)
        } throws: { error in
            guard case .unexpectedToken(_, found, expected) = error as? IETF.RFC.`8259`.Error else { return false }
            return true
        }
    }
}

extension `IETF.RFC.8259.Decode Tests`.Test.Unit {

    @Test(.tags(.`rule object`))
    func `members are those of the parsed object, in order`() throws {
        let text = #" {"b": [1, {"c": [[2], {}]}, []], "a": {}, "b": {"d": null}} "#
        var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []
        let isObject = try IETF.RFC.`8259`.Decode.members([Byte](utf8: text).span) { key, value in
            members.append((key: key, value: value))
        }
        #expect(isObject)
        #expect(try `IETF.RFC.8259.Decode Tests`.parse(text) == .object(IETF.RFC.`8259`.Object(members)))
    }
}

extension `IETF.RFC.8259.Decode Tests`.Test.`Edge Case` {

    @Test(.hang, .tags(.`rule object`), arguments: ["", "[1]", "1 2", "{", "{}}", "{1:2}", #"{"a"}"#, #"{"a":1,}"#, #"{"a":1 "b":2}"#])
    func `members refuses what parsing refuses`(_ text: String) {
        func failure(_ read: () throws(IETF.RFC.`8259`.Error) -> Void) -> String? {
            do throws(IETF.RFC.`8259`.Error) {
                try read()
                return nil
            } catch {
                return "\(error)"
            }
        }
        #expect(
            failure { () throws(IETF.RFC.`8259`.Error) in
                _ = try IETF.RFC.`8259`.Decode.members([Byte](utf8: text).span) { _, _ in }
            }
                == failure { () throws(IETF.RFC.`8259`.Error) in _ = try `IETF.RFC.8259.Decode Tests`.parse(text) }
        )
    }
}
