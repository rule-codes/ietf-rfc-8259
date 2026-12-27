import Foundation
import IETF_RFC_8259
import Testing

@testable import IETF_RFC_8259_Foundation_Integration

@Suite struct `IETF.RFC.8259.Value.Writing Tests` {

    private static func written(
        _ value: Any,
        _ options: JSONSerialization.WritingOptions = [.sortedKeys, .fragmentsAllowed]
    ) -> String {
        var writing = IETF.RFC.`8259`.Value.Writing(options: options)
        do throws(NSError) {
            try writing.write(apple: value)
        } catch {
            return "\(error.userInfo[NSDebugDescriptionErrorKey] ?? "")"
        }
        return String(decoding: writing.octets, as: UTF8.self)
    }

    @Test
    func `Foundation objects are written as Apple's writer writes them`() {
        let numbers: [Any] = [
            NSNumber(value: 7), NSNumber(value: 1.5), NSNumber(value: true), NSNumber(value: false),
            NSDecimalNumber(string: "1.25"), NSNull(), "a/b" as NSString,
        ]
        #expect(Self.written(numbers as NSArray) == #"[7,1.5,true,false,1.25,null,"a\/b"]"#)
        #expect(Self.written(["b": 2, "a": [1] as NSArray] as NSDictionary) == #"{"a":[1],"b":2}"#)
        #expect(Self.written([:] as NSDictionary) == "{}")
        #expect(Self.written([1, 2] as NSArray, .prettyPrinted) == "[\n  1,\n  2\n]")
    }

    @Test
    func `an object that stands alone is written as Apple's writer writes it`() {
        let objects: [(Any, String)] = [
            (NSString(string: "\u{01}\""), #""\u0001\"""#), (NSNumber(value: 0.1), "0.10000000000000001"),
            (NSNumber(value: Float(0.5)), "0.5"), (NSArray(), "[]"), (NSDictionary(dictionary: ["a": 1]), #"{"a":1}"#),
        ]
        for (object, expected) in objects { #expect(Self.written(object, []) == expected) }
    }

    @Test
    func `pretty printing indents by two and sorting orders the names`() {
        let object = NSDictionary(dictionary: ["b": NSArray(array: [1, 2]), "a10": NSNull(), "a2": NSDictionary()])
        let expected = """
            {
              "a2" : {

              },
              "a10" : null,
              "b" : [
                1,
                2
              ]
            }
            """
        #expect(Self.written(object, [.prettyPrinted, .sortedKeys]) == expected)
        #expect(Self.written(object, .sortedKeys) == #"{"a2":{},"a10":null,"b":[1,2]}"#)
    }

    @Test
    func `an object Apple's writer refuses is refused`() {
        #expect(
            Self.written([NSNumber(value: Double.infinity)] as NSArray)
                == "Invalid number value (inf) in JSON write"
        )
        #expect(Self.written([1: 2] as NSDictionary) == "NSDictionary key must be NSString")
        #expect(Self.written([Date(timeIntervalSince1970: 0)] as NSArray) == "Invalid type in JSON write")
    }
}
