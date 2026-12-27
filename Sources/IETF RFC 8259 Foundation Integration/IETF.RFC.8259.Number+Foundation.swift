public import Foundation
public import IETF_RFC_8259

extension IETF.RFC.`8259`.Number {

    public var foundation: NSNumber? {
        guard original.count < 17 else { return nil }
        return parsed.foundation
    }
}
