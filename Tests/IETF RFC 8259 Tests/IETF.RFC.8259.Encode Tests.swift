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
    func `sorting orders keys by their UTF-8 bytes`() {
        let value: IETF.RFC.`8259`.Value = ["é": 1, "Z": 2, "a": 3]
        #expect(`IETF.RFC.8259.Encode Tests`.text(value, .init(sortKeys: true)) == #"{"Z":2,"a":3,"é":1}"#)
    }
}

extension `IETF.RFC.8259.Encode Tests`.Test.`Edge Case` {

    @Test
    func `strings escape quotes, backslashes and controls but not slashes or non-ASCII`() {
        let value: IETF.RFC.`8259`.Value = .string("\"\\/\n\u{1}é</")
        #expect(`IETF.RFC.8259.Encode Tests`.text(value) == #""\"\\/\n\u0001é</""#)
        #expect(`IETF.RFC.8259.Encode Tests`.text(value, .init(escapeSlashes: true)) == #""\"\\\/\n\u0001é<\/""#)
    }
}

extension `IETF.RFC.8259.Encode Tests`.Test.Unit {

    @Test
    func `encoding into a buffer appends to what it holds`() {
        var buffer = [UInt8]("data: ".utf8)
        IETF.RFC.`8259`.Encode.encode(["a": 1.5], into: &buffer)
        #expect(String(decoding: buffer, as: UTF8.self) == #"data: {"a":1.5}"#)
    }
}

extension `IETF.RFC.8259.Encode Tests`.Test.`Edge Case` {

    @Test
    func `a value nested past the maximum depth is refused by name`() {
        var options = IETF.RFC.`8259`.Encode.Options()
        options.maxDepth = 1
        var encoder = IETF.RFC.`8259`.Encode.Encoder(options: options)
        var buffer: [UInt8] = []
        let error = #expect(throws: IETF.RFC.`8259`.Encode.Error.self) { try encoder.encode([[[1]]], into: &buffer) }
        #expect(error?.description == "JSON encoding exceeded maximum depth of 1")
    }
}
