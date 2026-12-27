import Foundation
import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {

    static var foundationNull: NSNull { NSNull() }

    static func foundation(_ bool: Bool) -> NSNumber {
        NSNumber(value: bool)
    }

    static func foundation(decimal text: Swift.String) -> NSNumber? {
        guard let decimal = Decimal(string: text), decimal.isFinite else { return nil }
        return NSDecimalNumber(decimal: decimal)
    }

    static func refusal(_ description: Swift.String) -> NSError {
        NSError(
            domain: NSCocoaErrorDomain,
            code: CocoaError.propertyListReadCorrupt.rawValue,
            userInfo: [NSDebugDescriptionErrorKey: description]
        )
    }
}
