public import Foundation
public import IETF_RFC_8259

extension IETF.RFC.`8259`.Number {

    /// The number as `JSONSerialization` reads it from the same text, or `nil` where Foundation chooses.
    public var foundation: NSNumber? {
        // From 17 characters on, Foundation may keep a number as a decimal.
        guard original.count < 17 else { return nil }
        return switch parsed {
        case .integer(let value): NSNumber(value: value)
        case .unsigned(let value): NSNumber(value: value)
        case .float(let value): NSNumber(value: value)
        }
    }
}
