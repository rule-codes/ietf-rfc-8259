import Foundation
import IETF_RFC_8259

extension IETF.RFC.`8259`.Number.Parsed {

    var foundation: NSNumber {
        switch self {
        case .integer(let value): NSNumber(value: value)
        case .unsigned(let value): NSNumber(value: value)
        case .float(let value): NSNumber(value: value)
        }
    }
}
