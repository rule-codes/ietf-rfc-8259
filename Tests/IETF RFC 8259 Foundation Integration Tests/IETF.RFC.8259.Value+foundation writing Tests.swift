import Foundation
import IETF_RFC_8259
import IETF_RFC_8259_Foundation_Integration
import Testing

extension IETF.RFC.`8259`.Value {
    @Suite struct `Foundation writing` {

        private static let options: [JSONSerialization.WritingOptions] = (0..<16).map {
            JSONSerialization.WritingOptions(rawValue: $0)
        }

        private static func outcome(_ write: () throws -> Data) -> String {
            do throws(any Swift.Error) {
                return String(decoding: try write(), as: UTF8.self)
            } catch {
                let error = error as NSError
                return "\(error.domain) \(error.code) \(error.userInfo[NSDebugDescriptionErrorKey] ?? "")"
            }
        }

        private static func disagreements(_ object: Any, sorting: Bool = false) -> [String] {
            options.compactMap { options in
                if sorting && !options.contains(.sortedKeys) { return nil }
                if !options.contains(.fragmentsAllowed) && !(object is [Any]) && !(object is [String: Any]) {
                    return nil
                }
                let expected = outcome { try JSONSerialization.data(withJSONObject: object, options: options) }
                let given = outcome { try IETF.RFC.`8259`.Value.data(foundation: object, options: options) }
                return expected == given
                    ? nil : "\(object) \(options.rawValue): Foundation \(expected), here \(given)"
            }
        }

        @Test func `numbers are written as Foundation writes them`() {
            let numbers: [Any] = [
                true, false, NSNumber(value: true), NSNumber(value: false), 0, 1, -1, Int.min, Int.max,
                UInt64.max, Int8(1), UInt8(0), Int16(-2), UInt32.max, Int32.min, Int64.min, UInt.max, UInt16.max, 1.0, -0.0, 0.1, 1e100, 1e-7,
                3.141592653589793, Float(0.1), Float(3), NSNumber(value: Int8(1)), NSNumber(value: 0 as Int8),
                NSNumber(value: UInt64.max), NSNumber(value: Int64.min), NSNumber(value: Float(0.1)),
                NSNumber(value: 2.0), NSNumber(value: 1e300), Decimal(string: "12345678901234567890.5")!,
                NSDecimalNumber(string: "0.00000000000000000001"), CGFloat(2.5), 100.0, 1e21, 12345678.9,
                Float(1e30), Double.leastNonzeroMagnitude, Double.greatestFiniteMagnitude,
            ]
            #if canImport(Darwin)
                let refused: [Any] = []
            #else
                let refused: [Any] = [Double.nan, Double.infinity, NSNumber(value: -Double.infinity)]
            #endif
            for number in numbers + refused {
                #expect(Self.disagreements(number) == [])
                #expect(Self.disagreements([number]) == [])
                #expect(Self.disagreements(["a": number]) == [])
            }
        }

        @Test(arguments: [1, "a", true] as [any Sendable])
        func `an object at the top that is no array or dictionary is refused`(_ object: any Sendable) {
            let refused = "NSCocoaErrorDomain 3840 Top-level object was not NSArray or NSDictionary"
            #expect(Self.outcome { try IETF.RFC.`8259`.Value.data(foundation: object) } == refused)
            #expect(Self.outcome { try IETF.RFC.`8259`.Value.data(foundation: object, options: .fragmentsAllowed) } != refused)
        }

        @Test func `strings are escaped as Foundation escapes them`() {
            let every = String(String.UnicodeScalarView((0..<0x100).map { Unicode.Scalar(UInt8($0)) }))
            for string in [every, "", "a/b", "😀\u{2028}\u{2029}\u{FEFF}"] {
                #expect(Self.disagreements(string) == [])
                #expect(Self.disagreements(NSString(string: string)) == [])
                #expect(Self.disagreements([string: string]) == [])
            }
        }

        @Test func `containers are laid out as Foundation lays them out`() {
            let empty: [Any] = [[Any](), [String: Any](), NSArray(), NSDictionary(), NSNull()]
            for object in empty {
                #expect(Self.disagreements(object) == [])
                #expect(Self.disagreements([object]) == [])
                #expect(Self.disagreements(["a": object]) == [])
            }
            #expect(Self.disagreements([1, [2, ["a": [3, [String: Any]()]]], NSNull()] as [Any]) == [])
            #expect(Self.disagreements(NSMutableArray(array: [1, "a", true])) == [])
            #expect(Self.disagreements([nil, 1] as [Int?]) == [])
        }

        @Test func `names are sorted as Foundation sorts them`() {
            let names = ["b", "a", "B", "A", "a10", "a2", "é", "e", "f", "", "_", "1", "01", "Z", "ä", "😀"]
            let object = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })
            #expect(Self.disagreements(object, sorting: true) == [])
            #expect(Self.disagreements(NSDictionary(dictionary: object), sorting: true) == [])
        }

        #if !canImport(Darwin)
            @Test func `equal objects built in different orders are written alike`() throws {
                let names = (0..<12).map { "name \($0)" }
                var texts: Set<Data> = []
                for round in 0..<200 {
                    var object: [String: Any] = Dictionary(minimumCapacity: round % 3 * 20)
                    let turned = names[(round % names.count)...] + names[..<(round % names.count)]
                    for name in turned { object[name] = ["b": 1, "a": 2, "c": 3] }
                    texts.insert(try IETF.RFC.`8259`.Value.data(foundation: [object]))
                }
                #expect(texts.count == 1)
            }

            @Test func `what is no JSON is refused with Foundation's error`() {
                #expect(Self.disagreements([Date(timeIntervalSince1970: 0)]) == [])
                #expect(Self.disagreements([[1: 2]]) == [])
            }
        #endif

        @Test func `the objects read from the RFC 8259 examples are written back alike`() throws {
            let examples = [
                #"{"Image":{"Width":800,"Height":600,"Title":"View from 15th Floor","Thumbnail":{"Url":"http://www.example.com/image/481989943","Height":125,"Width":100},"Animated":false,"IDs":[116,943,234,38793]}}"#,
                #"[{"precision":"zip","Latitude":37.7668,"Longitude":-122.3959,"Address":"","City":"SAN FRANCISCO","State":"CA","Zip":"94107","Country":"US"}]"#,
            ]
            for example in examples {
                let object = try JSONSerialization.jsonObject(with: Data(example.utf8))
                #expect(Self.disagreements(object, sorting: true) == [])
            }
        }
    }
}
