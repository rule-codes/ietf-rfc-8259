public import Foundation
public import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {

    public static func foundation(
        text: Data,
        options: JSONSerialization.ReadingOptions
    ) throws(NSError) -> Any {
        #if canImport(Darwin)
            return try Apple.object(of: text, options: options)
        #else
            if options.subtracting(.fragmentsAllowed).isEmpty, let object = foundation(text: text) {
                return object
            }

            let (width, bigEndian, mark) = encoding(of: text)
            var octets = [UInt8](text.dropFirst(mark))
            if width > 1 {
                let encoding: Swift.String.Encoding =
                    switch (width, bigEndian) {
                    case (2, true): .utf16BigEndian
                    case (2, false): .utf16LittleEndian
                    case (4, true): .utf32BigEndian
                    default: .utf32LittleEndian
                    }
                guard let decoded = Swift.String(bytes: octets, encoding: encoding) else {
                    throw Reading.error("Cannot convert input string to valid utf8 input.")
                }
                octets = [UInt8](decoded.utf8)
            }
            var reading = Reading(octets, options: options)
            return try reading.value()
        #endif
    }
}
