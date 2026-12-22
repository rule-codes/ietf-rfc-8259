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
            Self.record("IETF.RFC.`8259`.Object.init(dictionaryLiteral:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`8259`.Object(dictionaryLiteral: ("a", value)))
            }
            Self.record("IETF.RFC.`8259`.Value.init(dictionaryLiteral:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`8259`.Value(dictionaryLiteral: ("a", value)))
            }
        }
    }
#endif
