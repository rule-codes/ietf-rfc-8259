import IETF_RFC_8259
import Testing

enum `IETF.RFC.8259.Object.Name Tests` {}

extension `IETF.RFC.8259.Object.Name Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Object.Name Tests` {

    static func parse(_ text: String) throws(IETF.RFC.`8259`.Error) -> IETF.RFC.`8259`.Value {
        try IETF.RFC.`8259`.Decode.parse([Byte](utf8: text))
    }
}

extension `IETF.RFC.8259.Object.Name Tests`.Test {

    @Test(.tags(.`section 8.3`))
    func `an escaped and an unescaped spelling of one text are one name`() throws {
        let value = try `IETF.RFC.8259.Object.Name Tests`.parse(#"["a\\b", "a\u005Cb"]"#)
        let strings = try #require(value.array).compactMap(\.string)
        #expect(value.array?.first == value.array?.last)
        #expect(IETF.RFC.`8259`.Object.Name(strings[0]) == IETF.RFC.`8259`.Object.Name(strings[1]))
    }

    @Test(.tags(.`section 8.3`))
    func `canonically equivalent texts of other code units differ`() throws {
        let object = try #require(try `IETF.RFC.8259.Object.Name Tests`.parse(#"{"e\u0301": 1, "\u00e9": 2}"#).object)
        #expect(object["\u{e9}"] == 2)
        #expect(object["e\u{301}"] == 1)
        #expect(object.repeatedNames == [])
        #expect(IETF.RFC.`8259`.Object.Name("e\u{301}") != IETF.RFC.`8259`.Object.Name("\u{e9}"))
        #expect(IETF.RFC.`8259`.Value.string("e\u{301}") != .string("\u{e9}"))
        #expect(Set([IETF.RFC.`8259`.Value.string("e\u{301}"), .string("\u{e9}")]).count == 2)
        #expect(IETF.RFC.`8259`.Object([("e\u{301}", 1)]) != IETF.RFC.`8259`.Object([("\u{e9}", 1)]))
        #expect(Set([IETF.RFC.`8259`.Object([("e\u{301}", 1)]), ["\u{e9}": 1]]).count == 2)
    }

    @Test
    func `setting and removing leave a canonically equivalent name alone`() {
        var object: IETF.RFC.`8259`.Object = ["e\u{301}": 1]
        object["\u{e9}"] = 2
        #expect(object.values == [1, 2])
        object["\u{e9}"] = nil
        #expect(object.values == [1])
    }

    @Test(.tags(.`section 4`))
    func `repeated names are given once each, and reading keeps every pair`() throws {
        let object = try #require(try `IETF.RFC.8259.Object.Name Tests`.parse(#"{"b":1,"a":2,"b":3,"b":4,"c":5,"a":6}"#).object)
        #expect(object.count == 6)
        #expect(object["b"] == 4)
        #expect(object.repeatedNames == ["b", "a"])
    }

    @Test
    func `setting a repeated name leaves one pair in the place of the first`() {
        var object = IETF.RFC.`8259`.Object([("a", 1), ("b", 2), ("a", 3), ("c", 4), ("a", 5)])
        object["a"] = 9
        #expect(object.keys == ["a", "b", "c"])
        #expect(object.values == [9, 2, 4])
    }
}
