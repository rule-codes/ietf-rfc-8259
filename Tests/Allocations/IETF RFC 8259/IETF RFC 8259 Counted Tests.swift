#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_8259
    import Testing

    extension Allocations {
        @Test
        func `JSON encoding into a buffer and object literals`() throws {
            let value: IETF.RFC.`8259`.Value = .bool(true)
            var buffer: [UInt8] = []
            buffer.reserveCapacity(64)
            var encoder = IETF.RFC.`8259`.Encode.Encoder(options: IETF.RFC.`8259`.Encode.Options())
            Self.record("IETF.RFC.`8259`.Encode.encode(_:into:options:)", expected: 0) {
                buffer.removeAll(keepingCapacity: true)
                IETF.RFC.`8259`.Encode.encode(value, into: &buffer)
                Benchmark.consume(buffer.count)
            }
            Self.record("IETF.RFC.`8259`.Encode.Encoder.encode(_:into:)", expected: 0) {
                buffer.removeAll(keepingCapacity: true)
                do { try encoder.encode(value, into: &buffer) } catch {}
                Benchmark.consume(buffer.count)
            }
            let object: IETF.RFC.`8259`.Value = ["a": [1, true, false, nil, "b"], "c": .string(String(repeating: "d", count: 200))]
            // CEILING: the encoder fills the one array it returns.
            Self.record("IETF.RFC.`8259`.Encode.encode(_:options:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`8259`.Encode.encode(object))
            }
            let ordered: IETF.RFC.`8259`.Value = ["a": [1, true], "b": [:], "c": "d"]
            // CEILING: the one array the encoder returns, reserved at the indented size.
            Self.record("IETF.RFC.`8259`.Encode.encode(_:options:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`8259`.Encode.encode(ordered, options: .init(prettyPrint: true, sortKeys: true)))
            }
            let unordered: IETF.RFC.`8259`.Value = ["c": "d", "b": [:], "a": [1, true]]
            // CEILING: the array the encoder returns, and the members it puts in the order of their names.
            Self.record("IETF.RFC.`8259`.Encode.encode(_:options:)", expected: 2) {
                Benchmark.consume(IETF.RFC.`8259`.Encode.encode(unordered, options: .init(prettyPrint: true, sortKeys: true)))
            }
            Self.record("IETF.RFC.`8259`.Object.init(dictionaryLiteral:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`8259`.Object(dictionaryLiteral: ("a", value)))
            }
            Self.record("IETF.RFC.`8259`.Value.init(dictionaryLiteral:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`8259`.Value(dictionaryLiteral: ("a", value)))
            }
        }

        @Test
        func `the description of a JSON reading error`() throws {
            let failure = try #require(throws: IETF.RFC.`8259`.Error.self) {
                try IETF.RFC.`8259`.Decode.parse([.init(bitPattern: 0x7D)])
            }
            // CEILING: the position writes its own string, and the message takes new storage as its parts join it.
            Self.record("IETF.RFC.`8259`.Error.description", expected: 5) {
                Benchmark.consume(failure.description)
            }
        }
    }
#endif
