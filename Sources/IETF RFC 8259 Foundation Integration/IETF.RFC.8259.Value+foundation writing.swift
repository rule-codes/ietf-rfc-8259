public import Foundation
public import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {

    public static func data(
        foundation object: Any,
        options: JSONSerialization.WritingOptions = []
    ) throws(NSError) -> Data {
        guard
            options.contains(.fragmentsAllowed) || object is NSArray || object is NSDictionary
                || object is [Any] || object is [AnyHashable: Any]
        else {
            throw refusal("Top-level object was not NSArray or NSDictionary")
        }
        var writing = Writing(options: options)
        #if canImport(Darwin)
            try writing.write(apple: object)
        #else
            try writing.write(object)
        #endif
        return unsafe writing.octets.withUnsafeBytes { unsafe Data($0) }
    }
}
