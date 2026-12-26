import Foundation
import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {

    struct Writing {
        private(set) var octets: [UInt8] = []
        private var indent = 0
        private let pretty: Bool
        private let sorted: Bool
        private var strings: IETF.RFC.`8259`.Encode.Encoder

        init(options: JSONSerialization.WritingOptions) {
            pretty = options.contains(.prettyPrinted)
            sorted = options.contains(.sortedKeys)
            strings = IETF.RFC.`8259`.Encode.Encoder(
                options: .init(escapeSlashes: !options.contains(.withoutEscapingSlashes))
            )
        }
    }
}

extension IETF.RFC.`8259`.Value.Writing {

    mutating func write(_ value: Any?) throws(NSError) {
        guard let object = value else { return put("null") }

        if type(of: object) is NSNumber.Type, let number = object as? NSNumber {
            return try write(number: number)
        }

        switch object {
        case let string as String: try write(string: string)
        case let bool as Bool: put(bool.description)
        case let number as Int: put(number.description)
        case let number as Int8: put(number.description)
        case let number as Int16: put(number.description)
        case let number as Int32: put(number.description)
        case let number as Int64: put(number.description)
        case let number as UInt: put(number.description)
        case let number as UInt8: put(number.description)
        case let number as UInt16: put(number.description)
        case let number as UInt32: put(number.description)
        case let number as UInt64: put(number.description)
        case let array as [Any?]: try write(array: array)
        case let members as [AnyHashable: Any?]: try write(members: members)
        case let number as Float: try write(floating: number)
        case let number as Double: try write(floating: number)
        case let number as Decimal: put(number.description)
        case is NSNull: put("null")

        default:
            guard let number = (object as AnyObject) as? NSNumber else {
                throw Self.error("Invalid object cannot be serialized")
            }
            put(number.description)
        }
    }

    mutating func write(apple value: Any) throws(NSError) {
        let object = value as AnyObject

        switch object {
        case let string as NSString: try write(string: string as String)
        case let number as NSNumber: try write(apple: number)
        case is NSNull: put("null")

        case let array as NSArray:
            open("[")
            var first = true
            for element in array {
                if !first { put(pretty ? ",\n" : ",") }
                first = false
                writeIndent()
                try write(apple: element)
            }
            close("]")

        case let dictionary as NSDictionary:
            var members: [AnyHashable: Any?] = [:]
            var names: [AnyHashable] = []
            for key in dictionary.allKeys {
                guard let name = key as? String else { throw Self.error("NSDictionary key must be NSString") }
                names.append(name)
                members.updateValue(dictionary[key], forKey: name)
            }
            open("{")
            if !names.isEmpty { writeIndent() }
            let all = names.map { (key: $0, value: members[$0] ?? nil) }
            var first = true
            for (key, value) in try ordered(all) {
                if !first {
                    put(pretty ? ",\n" : ",")
                    writeIndent()
                }
                first = false
                guard let name = key as? String, let value else { throw Self.error("Invalid type in JSON write") }
                try write(string: name)
                put(pretty ? " : " : ":")
                try write(apple: value)
            }
            close("}")

        default:
            throw Self.error("Invalid type in JSON write")
        }
    }

    private mutating func write(apple number: NSNumber) throws(NSError) {
        if number is NSDecimalNumber { return put(number.stringValue) }
        if number === NSNumber(value: true) { return put("true") }
        if number === NSNumber(value: false) { return put("false") }

        switch unsafe String(cString: number.objCType) {
        case "f", "d":
            let value = number.doubleValue
            guard value.isFinite else { throw Self.error("Invalid number value (\(value)) in JSON write") }
            #if canImport(Darwin)
                put(unsafe String(format: "%.17g", value))
            #else
                put(String(format: "%.17g", value))
            #endif

        default: put(number.stringValue)
        }
    }

    private mutating func write(number: NSNumber) throws(NSError) {
        if let decimal = number as? NSDecimalNumber { return put(decimal.decimalValue.description) }
        if number === NSNumber(value: true) { return put("true") }
        if number === NSNumber(value: false) { return put("false") }

        switch unsafe String(cString: number.objCType) {
        case "f": try write(floating: number.floatValue)
        case "d": try write(floating: number.doubleValue)
        default: put(number.stringValue)
        }
    }

    private mutating func write<Number: FloatingPoint & LosslessStringConvertible>(
        floating number: Number
    ) throws(NSError) {
        guard number.isFinite else { throw Self.error("Invalid number value (\(number)) in JSON write") }
        var text = number.description
        if text.hasSuffix(".0") { text.removeLast(2) }
        put(text)
    }

    private mutating func write(string: String) throws(NSError) {
        do throws(IETF.RFC.`8259`.Encode.Error) {
            try strings.encode(.string(string), into: &octets)
        } catch {
            throw Self.error("Invalid object cannot be serialized")
        }
    }

    private mutating func write(array: [Any?]) throws(NSError) {
        open("[")
        var first = true
        for element in array {
            if !first { put(pretty ? ",\n" : ",") }
            first = false
            writeIndent()
            try write(element)
        }
        close("]")
    }

    private mutating func write(members: [AnyHashable: Any?]) throws(NSError) {
        open("{")
        if !members.isEmpty { writeIndent() }

        var first = true
        let all = members.map { (key: $0.key, value: $0.value) }
        for (key, value) in try sorted ? ordered(all) : steadied(all) {
            if !first {
                put(pretty ? ",\n" : ",")
                writeIndent()
            }
            first = false
            guard let name = key as? String else { throw Self.error("NSDictionary key must be NSString") }
            try write(string: name)
            put(pretty ? " : " : ":")
            try write(value)
        }
        close("}")
    }

    private func steadied(_ all: [(key: AnyHashable, value: Any?)]) -> [(key: AnyHashable, value: Any?)] {
        all.map { (name: ($0.key as? String ?? "").utf8, member: $0) }
            .sorted { $0.name.lexicographicallyPrecedes($1.name) }
            .map(\.member)
    }

    private func ordered(_ all: [(key: AnyHashable, value: Any?)]) throws(NSError) -> [(key: AnyHashable, value: Any?)] {
        guard sorted else { return all }

        var named: [(name: String, member: (key: AnyHashable, value: Any?))] = []
        for member in all {
            guard let name = member.key as? String else {
                throw Self.error("NSDictionary key must be NSString")
            }
            named.append((name, member))
        }
        return named.sorted {
            $0.name.compare(
                $1.name,
                options: [.numeric, .caseInsensitive, .forcedOrdering],
                range: $0.name.startIndex..<$0.name.endIndex,
                locale: NSLocale.system
            ) == .orderedAscending
        }.map(\.member)
    }

    private mutating func open(_ bracket: StaticString) {
        put(bracket.description)
        guard pretty else { return }
        put("\n")
        indent += 2
    }

    private mutating func close(_ bracket: StaticString) {
        if pretty {
            put("\n")
            indent -= 2
            writeIndent()
        }
        put(bracket.description)
    }

    private mutating func writeIndent() {
        guard pretty else { return }
        octets.append(contentsOf: repeatElement(0x20, count: indent))
    }

    private mutating func put(_ text: String) {
        octets.append(contentsOf: text.utf8)
    }

    private static func error(_ description: String) -> NSError {
        NSError(
            domain: NSCocoaErrorDomain,
            code: CocoaError.propertyListReadCorrupt.rawValue,
            userInfo: [NSDebugDescriptionErrorKey: description]
        )
    }
}
