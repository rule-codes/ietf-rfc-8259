import Byte
import Foundation
import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {

    struct Writing {
        private(set) var octets: [Byte] = []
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
        case let string as String: write(string: string)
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
            throw Self.error("Invalid object cannot be serialized")
        }
    }

    mutating func write(apple value: Any) throws(NSError) {
        let object = value as AnyObject

        switch object {
        case let string as NSString: write(string: string as String)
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
            var members: [(name: String, value: Any)] = []
            members.reserveCapacity(dictionary.count)
            for (key, value) in dictionary {
                guard let name = key as? String else { throw Self.error("NSDictionary key must be NSString") }
                members.append((name, value))
            }
            open("{")
            if !members.isEmpty { writeIndent() }
            var first = true
            for (name, value) in sorted ? Self.ordered(members) : members {
                if !first {
                    put(pretty ? ",\n" : ",")
                    writeIndent()
                }
                first = false
                write(string: name)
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
        if number === IETF.RFC.`8259`.Value.foundation(true) { return put("true") }
        if number === IETF.RFC.`8259`.Value.foundation(false) { return put("false") }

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
        if number === IETF.RFC.`8259`.Value.foundation(true) { return put("true") }
        if number === IETF.RFC.`8259`.Value.foundation(false) { return put("false") }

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

    private mutating func write(string: String) {
        strings.encodeString(string, into: &octets)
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
        var all: [(name: String, value: Any?)] = []
        all.reserveCapacity(members.count)
        for (key, value) in members {
            guard let name = key as? String else { throw Self.error("NSDictionary key must be NSString") }
            all.append((name, value))
        }
        open("{")
        if !all.isEmpty { writeIndent() }

        var first = true
        for (name, value) in sorted ? Self.ordered(all) : Self.steadied(all) {
            if !first {
                put(pretty ? ",\n" : ",")
                writeIndent()
            }
            first = false
            write(string: name)
            put(pretty ? " : " : ":")
            try write(value)
        }
        close("}")
    }

    private static func steadied(_ all: [(name: String, value: Any?)]) -> [(name: String, value: Any?)] {
        all.sorted { $0.name.utf8.lexicographicallyPrecedes($1.name.utf8) }
    }

    private static func ordered<Value>(_ all: [(name: String, value: Value)]) -> [(name: String, value: Value)] {
        all.sorted {
            $0.name.compare(
                $1.name,
                options: [.numeric, .caseInsensitive, .forcedOrdering],
                locale: NSLocale.system
            ) == .orderedAscending
        }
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
        octets.append(contentsOf: repeatElement(ASCII.Code.sp.byte, count: indent))
    }

    private mutating func put(_ text: String) {
        octets.append(utf8: text)
    }

    private static func error(_ description: String) -> NSError {
        IETF.RFC.`8259`.Value.refusal(description)
    }
}
