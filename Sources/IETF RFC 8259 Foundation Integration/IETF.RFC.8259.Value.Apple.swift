internal import Foundation
import IETF_RFC_8259

extension IETF.RFC.`8259`.Value {

    struct Apple {
        private let octets: [UInt8]
        private let options: JSONSerialization.ReadingOptions
        private var position = 0
        private var seen: Set<[UInt8]> = []

        private init(
            _ octets: [UInt8],
            from position: Int,
            options: JSONSerialization.ReadingOptions
        ) {
            self.octets = octets
            self.position = position
            self.options = options
        }
    }
}

extension IETF.RFC.`8259`.Value.Apple {

    static func object(
        of text: Data,
        options: JSONSerialization.ReadingOptions
    ) throws(NSError) -> Any {
        guard !text.isEmpty else {
            throw NSError(
                domain: NSCocoaErrorDomain,
                code: CocoaError.propertyListReadCorrupt.rawValue,
                userInfo: [NSDebugDescriptionErrorKey: "Unable to parse empty data."]
            )
        }
        let head = [UInt8](text.prefix(4))
        let encoding: (width: Int, bigEndian: Bool)?
        var mark = 0
        if head.starts(with: [0xEF, 0xBB, 0xBF]) {
            encoding = nil
            mark = 3
        } else if head == [0, 0, 0xFE, 0xFF] {
            encoding = (4, true)
            mark = 4
        } else if head.starts(with: [0xFE, 0xFF]) {
            encoding = (2, true)
            mark = 2
        } else if head.starts(with: [0xFF, 0xFE]) {
            encoding = (2, false)
            mark = 2
        } else {
            encoding = unmarked(head, count: text.count)
        }
        if mark > 0, text.count == mark {
            throw failure(
                options.contains(.fragmentsAllowed)
                    ? "Invalid value"
                    : "JSON text did not start with array or object and option to allow fragments not set.",
                in: [],
                at: 0
            )
        }

        guard let encoding else {
            var reading = Self([UInt8](text), from: mark, options: options)
            return try reading.value()
        }
        var reading = Self(
            try decoded(text.dropFirst(mark), width: encoding.width, bigEndian: encoding.bigEndian),
            from: 0,
            options: options
        )
        return try reading.value()
    }

    private static func decoded(
        _ text: Data,
        width: Int,
        bigEndian: Bool
    ) throws(NSError) -> [UInt8] {
        let whole = text.count - text.count % width
        if whole > 0 {
            let units = text.prefix(whole)
            if let octets = IETF.RFC.`8259`.Value.utf8(units, width: width, bigEndian: bigEndian) {
                return [UInt8](octets)
            }
            if width == 2 { return [] }
        }
        throw NSError(
            domain: NSCocoaErrorDomain,
            code: CocoaError.propertyListReadCorrupt.rawValue,
            userInfo: [
                NSDebugDescriptionErrorKey:
                    "Unable to convert data to a string using the detected encoding. The data may be corrupt."
            ]
        )
    }

    private static func unmarked(_ head: [UInt8], count: Int) -> (width: Int, bigEndian: Bool)? {
        guard count > 4 else { return nil }
        if head[0] == 0, head[1] == 0, head[2] == 0 { return (4, true) }
        if head[1] == 0, head[2] == 0, head[3] == 0 { return (4, false) }
        if head[0] == 0, head[2] == 0 { return (2, true) }
        if head[1] == 0, head[3] == 0 { return (2, false) }
        return nil
    }

    private static func failure(
        _ message: Swift.String,
        in octets: [UInt8],
        at index: Int
    ) -> NSError {
        var line = 1
        var start = 0
        for offset in 0..<min(index, octets.count) {
            let octet = octets[offset]
            let isJoined = octet == 0x0D && offset + 1 < octets.count && octets[offset + 1] == 0x0A
            if (octet == 0x0A || octet == 0x0D) && !isJoined {
                line += 1
                start = offset + 1
            }
        }
        return NSError(
            domain: NSCocoaErrorDomain,
            code: CocoaError.propertyListReadCorrupt.rawValue,
            userInfo: [
                NSDebugDescriptionErrorKey: "\(message) around line \(line), column \(index - start).",
                "NSJSONSerializationErrorIndex": index,
            ]
        )
    }

    private func failure(_ message: Swift.String, at index: Int) -> NSError {
        Self.failure(message, in: octets, at: index)
    }
}

extension IETF.RFC.`8259`.Value.Apple {

    private struct Container {
        let isObject: Bool
        let elements = NSMutableArray()
        let members = NSMutableDictionary()
        var name: NSString = ""
    }

    private mutating func value() throws(NSError) -> Any {
        skip()
        guard position < octets.count else {
            throw failure("JSON text did not have any content", at: position)
        }
        let first = octets[position]
        guard
            first == UInt8(ascii: "[") || first == UInt8(ascii: "{")
                || options.contains(.fragmentsAllowed)
        else {
            throw failure(
                "JSON text did not start with array or object and option to allow fragments not set.",
                at: position
            )
        }
        let value = try whole()
        skip()
        guard position == octets.count else { throw failure("Garbage at end", at: position) }
        return value
    }

    private mutating func whole() throws(NSError) -> Any {
        var open: [Container] = []

        while true {
            var value: Any
            switch octets[position] {
            case UInt8(ascii: "["), UInt8(ascii: "{"):
                var container = Container(isObject: octets[position] == UInt8(ascii: "{"))
                position += 1
                try advance()
                guard octets[position] == Self.close(container) else {
                    if container.isObject { container.name = try name() }
                    open.append(container)
                    continue
                }
                position += 1
                value = finished(container)

            case UInt8(ascii: "\""):
                value = try leaf()

            case UInt8(ascii: "t"):
                try literal("true")
                value = NSNumber(value: true)

            case UInt8(ascii: "f"):
                try literal("false")
                value = NSNumber(value: false)

            case UInt8(ascii: "n"):
                try literal("null")
                value = NSNull()

            case UInt8(ascii: "-"), UInt8(ascii: "0")...UInt8(ascii: "9"):
                value = try number()

            default:
                throw failure("Invalid value", at: position)
            }

            while true {
                guard let last = open.indices.last else { return value }
                let container = open[last]
                if container.isObject {
                    if options.contains(.mutableContainers)
                        || container.members.object(forKey: container.name) == nil
                    {
                        container.members.setObject(value, forKey: container.name)
                    }
                } else {
                    container.elements.add(value)
                }

                try separator()
                if octets[position] == UInt8(ascii: ",") {
                    position += 1
                    try advance()
                    if octets[position] != Self.close(container) {
                        if container.isObject { open[last].name = try name() }
                        break
                    }
                } else if octets[position] != Self.close(container) {
                    throw failure(
                        container.isObject ? "Badly formed object" : "Badly formed array",
                        at: position
                    )
                }
                position += 1
                value = finished(open.removeLast())
            }
        }
    }

    private static func close(_ container: Container) -> UInt8 {
        container.isObject ? UInt8(ascii: "}") : UInt8(ascii: "]")
    }

    private func finished(_ container: Container) -> Any {
        let isMutable = options.contains(.mutableContainers)
        if container.isObject {
            return isMutable ? container.members : container.members.copy()
        }
        return isMutable ? container.elements : container.elements.copy()
    }

    private mutating func skip() {
        while position < octets.count {
            let octet = octets[position]
            guard octet == 0x20 || octet == 0x09 || octet == 0x0A || octet == 0x0D else { return }
            position += 1
        }
    }

    private mutating func advance() throws(NSError) {
        guard position < octets.count else {
            throw failure("Unexpected end of file during JSON parse.", at: position - 1)
        }
        try separator()
    }

    private mutating func separator() throws(NSError) {
        skip()
        guard position < octets.count else {
            throw failure("Unexpected end of file", at: position)
        }
    }

    private mutating func name() throws(NSError) -> NSString {
        guard octets[position] == UInt8(ascii: "\"") else {
            throw failure("No string key for value in object", at: position)
        }
        let start = position + 1
        let (name, isEscaped) = try string()
        if options.contains(.mutableLeaves), !isEscaped {
            seen.insert([UInt8](octets[start..<position - 1]))
        }
        try separator()
        guard octets[position] == UInt8(ascii: ":") else {
            throw failure("No value for key in object", at: position)
        }
        position += 1
        try advance()
        return name as NSString
    }

    private mutating func literal(_ literal: Swift.String) throws(NSError) {
        let expected = literal.utf8
        guard octets.count - position >= expected.count else {
            throw failure("Unexpected end of file during JSON parse.", at: position)
        }
        guard octets[position..<position + expected.count].elementsEqual(expected) else {
            throw failure("Something looked like a '\(literal)' but wasn't", at: position)
        }
        position += expected.count
    }
}

extension IETF.RFC.`8259`.Value.Apple {

    private mutating func leaf() throws(NSError) -> Any {
        let isMutable = options.contains(.mutableLeaves)
        let start = position + 1
        let (text, isEscaped) = try string()
        guard isMutable else { return text }
        let isRepeated = !isEscaped && !seen.insert([UInt8](octets[start..<position - 1])).inserted
        return text.isEmpty || isEscaped || isRepeated ? NSMutableString(string: text) : text
    }

    private func closing(_ quote: Int) throws(NSError) -> Int {
        guard quote + 1 < octets.count else {
            throw failure("Unexpected end of file during string parse", at: quote)
        }
        var index = quote + 1
        while index < octets.count {
            switch octets[index] {
            case UInt8(ascii: "\""): return index
            case 0...31: throw failure("Unescaped control character", at: index)
            case UInt8(ascii: "\\"): index += 2
            default: index += 1
            }
        }
        throw failure("Unterminated string", at: quote)
    }

    private mutating func string() throws(NSError) -> (text: Swift.String, isEscaped: Bool) {
        let quote = position
        let end = try closing(quote)
        position += 1
        var result = ""
        var start = position
        var isEscaped = false
        while position < end {
            guard octets[position] == UInt8(ascii: "\\") else {
                position += 1
                continue
            }
            result += try text(start..<position, quote: quote)
            result.unicodeScalars.append(try escape(quote: quote))
            start = position
            isEscaped = true
        }
        result += try text(start..<end, quote: quote)
        position = end + 1
        return (result, isEscaped)
    }

    private func text(_ range: Range<Int>, quote: Int) throws(NSError) -> Swift.String {
        guard let text = Swift.String(bytes: octets[range], encoding: .utf8) else {
            throw failure("Unable to convert data to string", at: quote)
        }
        return text
    }

    private mutating func escape(quote: Int) throws(NSError) -> Unicode.Scalar {
        let start = position
        position += 2

        switch octets[start + 1] {
        case UInt8(ascii: "\""): return "\""
        case UInt8(ascii: "\\"): return "\\"
        case UInt8(ascii: "/"): return "/"
        case UInt8(ascii: "b"): return "\u{08}"
        case UInt8(ascii: "f"): return "\u{0C}"
        case UInt8(ascii: "n"): return "\n"
        case UInt8(ascii: "r"): return "\r"
        case UInt8(ascii: "t"): return "\t"

        case UInt8(ascii: "u"):
            var value = try hexadecimal(quote: quote)
            if value & 0xFC00 == 0xD800 {
                guard position + 1 < octets.count, octets[position] == UInt8(ascii: "\\"),
                    octets[position + 1] == UInt8(ascii: "u")
                else {
                    throw failure(
                        "Unexpected end of file during string parse (expected low-surrogate code point but did not find one).",
                        at: start
                    )
                }
                position += 2
                let low = try hexadecimal(quote: quote)
                guard low & 0xFC00 == 0xDC00 else {
                    throw failure("Invalid surrogate pair in unicode escape sequence", at: start)
                }
                value = (value - 0xD800) * 0x400 + (low - 0xDC00) + 0x10000
            }
            guard let scalar = Unicode.Scalar(value) else {
                throw failure(
                    "Unable to convert hex escape sequence (no high character) to UTF8-encoded character.",
                    at: start
                )
            }
            return scalar

        default:
            throw failure("Invalid escape sequence", at: start)
        }
    }

    private mutating func hexadecimal(quote: Int) throws(NSError) -> UInt32 {
        guard position + 4 < octets.count else { throw failure("Unterminated string", at: quote) }
        var value: UInt32 = 0
        for _ in 0..<4 {
            guard let bits = Character(Unicode.Scalar(octets[position])).hexDigitValue else {
                throw failure("Invalid hex digit in unicode escape sequence", at: position)
            }
            value = value << 4 | UInt32(bits)
            position += 1
        }
        return value
    }
}

extension IETF.RFC.`8259`.Value.Apple {

    private var isDigit: Bool {
        position < octets.count && (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(octets[position])
    }

    private func isAt(_ expected: Unicode.Scalar) -> Bool {
        position < octets.count && octets[position] == UInt8(ascii: expected)
    }

    private func missing(_ message: Swift.String) -> NSError {
        failure(message, at: min(position, octets.indices.last ?? 0))
    }

    private mutating func digits() -> Int {
        let start = position
        while isDigit { position += 1 }
        return position - start
    }

    private mutating func number() throws(NSError) -> NSNumber {
        let start = position
        if isAt("-") { position += 1 }
        guard isDigit else { throw missing("Number with minus sign but no digits") }

        var count = 0
        if isAt("0") {
            position += 1
            guard !isDigit else { throw failure("Number with leading zero", at: position) }
        } else {
            count = digits()
        }

        var isInteger = true
        if isAt(".") {
            isInteger = false
            position += 1
            let fraction = digits()
            guard fraction > 0 else {
                throw missing("Number with decimal point but no additional digits")
            }
            count += fraction
        }

        if isAt("e") || isAt("E") {
            isInteger = false
            position += 1
            var isSigned = false
            if isAt("+") || isAt("-") {
                isSigned = true
                position += 1
            }
            guard digits() > 0 else {
                if isSigned {
                    throw missing("Number with '+' or '-' but no additional digits")
                }
                throw position < octets.count
                    ? missing("Number with 'e' but no additional digits")
                    : missing("Number with exponent followed by EoF")
            }
        }

        let text = Swift.String(decoding: octets[start..<position], as: UTF8.self)
        guard let number = Self.number(text, isInteger: isInteger, digits: count) else {
            throw failure("Number wound up as NaN", at: start)
        }
        return number
    }

    private static func number(
        _ text: Swift.String,
        isInteger: Bool,
        digits: Int
    ) -> NSNumber? {
        if isInteger {
            if text.hasPrefix("-") {
                if let value = Int64(text) { return NSNumber(value: value) }
            } else {
                if let value = UInt64(text) { return NSNumber(value: value) }
            }
        }
        if digits > 17 {
            guard let decimal = Decimal(string: text), decimal.isFinite else { return nil }
            return NSDecimalNumber(decimal: decimal)
        }
        guard let value = Double(text), value != .infinity else { return nil }
        return NSNumber(value: value)
    }
}
