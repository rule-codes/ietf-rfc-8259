import Byte
public import Foundation
public import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {

    /// Reads a JSON text in UTF-8, or gives `nil` for octets that are no such text.
    public init?(utf8 text: Data) {
        // The reader takes octets that are no UTF-8, so they are refused first.
        guard (try? UTF8Span(validating: text.span)) != nil,
            let value = try? text.span.bytes({ bytes throws(IETF.RFC.`8259`.Error) in
                try IETF.RFC.`8259`.Decode.parse(bytes)
            })
        else { return nil }
        self = value
    }

    /// The objects `JSONSerialization` makes of the same text, or `nil` where Foundation chooses:
    /// a name given twice, or a number of 17 characters or more.
    public var foundation: Any? {
        switch self {
        case .null: return NSNull()
        case .bool(let bool): return NSNumber(value: bool)
        case .number(let number): return number.foundation
        case .string(let string): return string

        case .array(let array):
            var objects: [Any] = []
            objects.reserveCapacity(array.count)
            for value in array {
                guard let object = value.foundation else { return nil }
                objects.append(object)
            }
            return objects

        case .object(let members):
            var objects: [String: Any] = [:]
            objects.reserveCapacity(members.count)
            for (key, value) in members {
                guard let object = value.foundation, objects.updateValue(object, forKey: key) == nil
                else { return nil }
            }
            return objects
        }
    }
}
