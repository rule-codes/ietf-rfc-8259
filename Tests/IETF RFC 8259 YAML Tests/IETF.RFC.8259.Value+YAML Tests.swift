#if YAML
    import Byte
    import IETF_RFC_8259_YAML
    import Testing
    import YAML

    @Suite struct `IETF.RFC.8259.Value+YAML Tests` {

        @Test
        func `a document is the value its JSON form is`() throws {
            let yaml = """
                name: Shop
                open: true
                closed: False
                nothing: ~
                count: 0x10
                ratio: 1.5
                big: 18446744073709551615
                version: "1.0"
                200:
                  - &item {id: 1}
                  - *item
                text: |
                  two
                  lines
                """
            let json = #"""
                {"name": "Shop", "open": true, "closed": false, "nothing": null, "count": 16, "ratio": 1.5,
                 "big": 18446744073709551615, "version": "1.0", "200": [{"id": 1}, {"id": 1}], "text": "two\nlines"}
                """#
            #expect(try IETF.RFC.`8259`.Value(yaml: yaml) == IETF.RFC.`8259`.Decode.parse([Byte](utf8: json)))
        }

        @Test(arguments: ["a: .inf", "a: .nan", "? [1]\n: 2", "1.5: a", "a: !custom b", "&a [*a]", "1: a\n\"1\": b"])
        func `what a JSON value cannot hold is refused`(text: String) {
            #expect(throws: IETF.RFC.`8259`.Value.Error.self) { try IETF.RFC.`8259`.Value(yaml: text) }
        }

        @Test
        func `a refusal names what is wrong`() {
            func refusal(_ text: String, limits: YAML.Limits = .default) -> String {
                do throws(IETF.RFC.`8259`.Value.Error) {
                    return "\(try IETF.RFC.`8259`.Value(yaml: text, limits: limits))"
                } catch {
                    switch error {
                    case .parse: return "parse"
                    case .compose: return "compose"
                    case .key: return "key"
                    case .tag: return "tag"
                    case .number(let text): return "number \(text)"
                    case .recursion: return "recursion"
                    case .size: return "size"
                    }
                }
            }
            #expect(refusal("a: [1") == "parse")
            #expect(refusal("a: *missing") == "compose")
            #expect(refusal("a: !custom [1]") == "tag")
            #expect(refusal("a: !custom {b: 1}") == "tag")
            #expect(refusal("a: .inf") == "number inf")
            #expect(refusal("&a [*a]") == "recursion")
            #expect(refusal("&a {b: *a}") == "recursion")
            #expect(refusal("[&a [1], *a]") == "[[1], [1]]")
            let grown = "a: &a [x, x, x, x]\nb: [*a, *a, *a]"
            #expect(refusal(grown, limits: YAML.Limits(nodes: 21)) == "size")
            #expect(refusal(grown, limits: YAML.Limits(nodes: 22)) != "size")
            #expect(refusal("1: a\n\"1\": b") == "key")
            #expect(refusal("a: &a [[x]]\nb: [*a]", limits: YAML.Limits(depth: 3)) == "size")
            #expect(refusal("a: &a [[x]]\nb: [*a]", limits: YAML.Limits(depth: 4)) != "size")
        }

        @Test
        func `aliases cannot grow a document past its node limit`() {
            var lines = ["a0: &a0 [x, x, x, x, x, x, x, x, x, x]"]
            for level in 1...8 {
                lines.append("a\(level): &a\(level) [" + Array(repeating: "*a\(level - 1)", count: 10).joined(separator: ", ") + "]")
            }
            #expect(throws: IETF.RFC.`8259`.Value.Error.self) { try IETF.RFC.`8259`.Value(yaml: lines.joined(separator: "\n")) }
        }
    }
#endif
