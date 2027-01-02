import Byte
import IETF_RFC_8259
import Testing

enum `IETF.RFC.8259.Encode Tests` {}

extension `IETF.RFC.8259.Encode Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `IETF.RFC.8259.Encode Tests` {

    static func text(_ value: IETF.RFC.`8259`.Value, _ options: IETF.RFC.`8259`.Encode.Options = .init()) -> String {
        String(decoding: IETF.RFC.`8259`.Encode.encode(value, options: options), as: UTF8.self)
    }
}

extension `IETF.RFC.8259.Encode Tests`.Test.Unit {

    @Test
    func `output is compact and keeps member order`() {
        let value: IETF.RFC.`8259`.Value = ["b": [1, true, nil], "a": "x"]
        #expect(`IETF.RFC.8259.Encode Tests`.text(value) == #"{"b":[1,true,null],"a":"x"}"#)
    }

    @Test
    func `pretty printing puts members on their own lines`() {
        let value: IETF.RFC.`8259`.Value = ["a": [1], "e": [:]]
        #expect(
            `IETF.RFC.8259.Encode Tests`.text(value, .init(prettyPrint: true))
                == "{\n  \"a\": [\n    1\n  ],\n  \"e\": {}\n}"
        )
    }

    @Test
    func `what a buffer holds stays before what is written into it`() {
        let value: IETF.RFC.`8259`.Value = ["b": [1, true, nil, -2.5], "a": "x\n\u{E9}/", "c": [:]]
        let head = [Byte](utf8: ">")
        let written = IETF.RFC.`8259`.Encode.encode(value)

        var array = head
        IETF.RFC.`8259`.Encode.encode(value, into: &array)
        #expect(array == head + written)

        var slice = (head + head)[1...]
        IETF.RFC.`8259`.Encode.encode(value, into: &slice)
        #expect(Array(slice) == head + written)
    }

    @Test
    func `sorting orders keys by their UTF-8 bytes`() {
        let value: IETF.RFC.`8259`.Value = ["é": 1, "Z": 2, "a": 3]
        #expect(`IETF.RFC.8259.Encode Tests`.text(value, .init(sortKeys: true)) == #"{"Z":2,"a":3,"é":1}"#)
    }
}

extension `IETF.RFC.8259.Encode Tests`.Test.`Edge Case` {

    @Test(arguments: [false, true], [false, true])
    func `a character is escaped alike wherever it stands in a long text`(_ slashes: Bool, _ nonASCII: Bool) {
        let options = IETF.RFC.`8259`.Encode.Options(escapeSlashes: slashes, escapeNonASCII: nonASCII)
        let units = (0..<0x82).map { Character(Unicode.Scalar($0 as UInt8)) } + ["\u{7FF}", "\u{FFFF}", "\u{1F600}"]
        for unit in units {
            let alone = `IETF.RFC.8259.Encode Tests`.text(.string(String(unit)), options).dropFirst().dropLast()
            for before in 0..<18 {
                for after in [0, 1, 7, 8, 9] {
                    let head = String(repeating: "a", count: before)
                    let tail = String(repeating: "z", count: after)
                    let text = `IETF.RFC.8259.Encode Tests`.text(.string(head + String(unit) + tail + String(unit)), options)
                    #expect(text == "\"" + head + alone + tail + alone + "\"")
                }
            }
        }
    }

    @Test(.tags(.`section 7`, .`rule string`, .`rule char`, .`rule escape`))
    func `strings escape quotes, backslashes and controls but not slashes or non-ASCII`() {
        let value: IETF.RFC.`8259`.Value = .string("\"\\/\n\u{1}é</")
        #expect(`IETF.RFC.8259.Encode Tests`.text(value) == #""\"\\/\n\u0001é</""#)
        #expect(`IETF.RFC.8259.Encode Tests`.text(value, .init(escapeSlashes: true)) == #""\"\\\/\n\u0001é<\/""#)
    }

    @Test
    func `characters outside ASCII and the delete character are escaped where asked, in names and values`() throws {
        let value: IETF.RFC.`8259`.Value = ["é": .string("a~\u{7F}\u{80}\u{7FF}\u{800}\u{FFFF}\u{1F600}/z")]
        let text = `IETF.RFC.8259.Encode Tests`.text(value, .init(escapeNonASCII: true))
        #expect(text == #"{"\u00e9":"a~\u007f\u0080\u07ff\u0800\uffff\ud83d\ude00/z"}"#)
        #expect(try `IETF.RFC.8259.Decode Tests`.parse(text) == value)
    }
}

extension `IETF.RFC.8259.Encode Tests`.Test.Unit {

    @Test(.tags(.`section 3`, .`rule value`, .`rule false`, .`rule null`, .`rule true`))
    func `each literal is written as itself`() {
        #expect(IETF.RFC.`8259`.Encode.encode([nil, true, false]) == [Byte](utf8: "[null,true,false]"))
        #expect(IETF.RFC.`8259`.Encode.encode(false) == [Byte](utf8: "false"))
    }

    @Test(arguments: ["  ", "    ", "\t", "\t\t"])
    func `each level of arrays and objects is indented once more`(_ unit: String) throws {
        let options = IETF.RFC.`8259`.Encode.Options(prettyPrint: true, indent: try #require(.init(unit)))
        var array: IETF.RFC.`8259`.Value = 1
        var object: IETF.RFC.`8259`.Value = 1
        for _ in 0..<10 {
            array = .array([array])
            object = ["a": object]
        }
        let down = (0..<10).map { String(repeating: unit, count: $0) }
        let innermost = String(repeating: unit, count: 10)
        let arrays = (down.map { "\($0)[" } + ["\(innermost)1"] + down.reversed().map { "\($0)]" }).joined(separator: "\n")
        #expect(String(decoding: IETF.RFC.`8259`.Encode.encode(array, options: options), as: UTF8.self) == arrays)
        let names = ["{"] + down.dropFirst().map { "\($0)\"a\": {" } + ["\(innermost)\"a\": 1"]
        let objects = (names + down.reversed().map { "\($0)}" }).joined(separator: "\n")
        #expect(String(decoding: IETF.RFC.`8259`.Encode.encode(object, options: options), as: UTF8.self) == objects)
    }

    @Test
    func `an object past the depth of an encoder is refused`() {
        var encoder = IETF.RFC.`8259`.Encode.Encoder(options: .init(), maxDepth: 1)
        var buffer: [Byte] = []
        #expect(throws: IETF.RFC.`8259`.Encode.Error.depthExceeded(maxDepth: 1)) {
            try encoder.encode(["a": ["b": 1]], into: &buffer)
        }
    }

    @Test
    func `encoding into a buffer appends to what it holds`() {
        var buffer = [Byte](utf8: "data: ")
        IETF.RFC.`8259`.Encode.encode(["a": 1.5], into: &buffer)
        #expect(String(decoding: buffer, as: UTF8.self) == #"data: {"a":1.5}"#)
    }
}

extension `IETF.RFC.8259.Encode Tests`.Test.`Edge Case` {

    @Test
    func `a value nested past the maximum depth is refused by name`() {
        var encoder = IETF.RFC.`8259`.Encode.Encoder(options: .init(), maxDepth: 1)
        var buffer: [Byte] = []
        let error = #expect(throws: IETF.RFC.`8259`.Encode.Error.self) { try encoder.encode([[[1]]], into: &buffer) }
        #expect(error?.description == "JSON encoding exceeded maximum depth of 1")
    }

    @Test(.tags(.`section 10`), arguments: [2, 513] as [Int])
    func `the encoder writes as many levels as its limit and refuses one more`(limit: Int) throws {
        let levels = try Cardinal(limit)
        var encoder = IETF.RFC.`8259`.Encode.Encoder(options: .init(), maxDepth: levels)
        var buffer: [Byte] = []
        try encoder.encode(Self.nested(limit), into: &buffer)

        #expect(throws: IETF.RFC.`8259`.Encode.Error.depthExceeded(maxDepth: levels)) {
            try encoder.encode(Self.nested(limit + 1), into: &buffer)
        }
    }
}

extension `IETF.RFC.8259.Encode Tests`.Test.`Edge Case` {

    static func nested(_ levels: Int) -> IETF.RFC.`8259`.Value {
        var value: IETF.RFC.`8259`.Value = 1
        for level in 0..<levels {
            value = level.isMultiple(of: 2) ? [value] : ["a": value]
        }
        return value
    }

    @Test
    func `the functions write a value nested past 512 where the encoder refuses it`() throws {
        let value = Self.nested(1500)
        let opening = String(repeating: #"{"a":["#, count: 750)
        let closing = String(repeating: "]}", count: 750)
        #expect(`IETF.RFC.8259.Encode Tests`.text(value) == opening + "1" + closing)

        var buffer: [Byte] = []
        IETF.RFC.`8259`.Encode.encode(value, into: &buffer)
        #expect(String(decoding: buffer, as: UTF8.self) == opening + "1" + closing)

        var encoder = IETF.RFC.`8259`.Encode.Encoder(options: .init())
        #expect(throws: IETF.RFC.`8259`.Encode.Error.depthExceeded(maxDepth: 512)) {
            try encoder.encode(value, into: &buffer)
        }
    }

    @Test
    func `past 512 levels pretty printing and sorting write the same layout`() {
        var value: IETF.RFC.`8259`.Value = ["b": [], "a": [1, [:]]]
        for _ in 0..<513 { value = [value] }
        let indent = String(repeating: " ", count: 2 * 513)
        let written = `IETF.RFC.8259.Encode Tests`.text(value, .init(prettyPrint: true, sortKeys: true))
        #expect(written.contains("{\n\(indent)  \"a\": [\n\(indent)    1,\n\(indent)    {}\n\(indent)  ],\n\(indent)  \"b\": []\n\(indent)}"))
    }

    @Test(.tags(.`section 10`), arguments: ["--", "x", " - ", "\u{B}", "\u{A0}"])
    func `an indent holds only the whitespace of section 2`(_ text: String) {
        #expect(IETF.RFC.`8259`.Encode.Options.Indent(text) == nil)
    }

    @Test
    func `an indent of tabs, spaces and line ends is written`() throws {
        let indent = try #require(IETF.RFC.`8259`.Encode.Options.Indent("\t"))
        #expect(`IETF.RFC.8259.Encode Tests`.text([1], .init(prettyPrint: true, indent: indent)) == "[\n\t1\n]")
        #expect(IETF.RFC.`8259`.Encode.Options.Indent(" \t\r\n") != nil)
    }

    @Test(.tags(.`rule false`, .`rule null`, .`rule true`, .`section 7`, .`rule string`, .`rule char`, .`rule escape`, .`section 8.1`, .`section 10`))
    func `whatever the options, what is written is read back as the same value`() throws {
        let every = String(String.UnicodeScalarView((0..<0x100 as Range<UInt32>).compactMap(Unicode.Scalar.init)))
        let value: IETF.RFC.`8259`.Value = [
            nil, true, false, 0, -1, 1.5, 1e300, 2.5e-308, .number(.init(UInt64.max)), .string(every + "\u{2028}\u{FEFF}\u{10FFFF}"), "", [], [:],
            .object(.init([(key: every, value: [1, ["": nil]]), (key: "a", value: 1), (key: "a", value: 2)])),
        ]
        for bits in 0..<16 {
            let options = IETF.RFC.`8259`.Encode.Options(
                prettyPrint: bits & 1 != 0,
                sortKeys: bits & 2 != 0,
                escapeSlashes: bits & 4 != 0,
                escapeNonASCII: bits & 8 != 0
            )
            let bytes = IETF.RFC.`8259`.Encode.encode(value, options: options)
            #expect(bytes.first == ASCII.Code.leftBracket.byte)
            #expect(try IETF.RFC.`8259`.Decode.parse(bytes) == value)
        }
    }
}
