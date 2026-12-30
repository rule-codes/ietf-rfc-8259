internal import Foundation
import IETF_RFC_8259
internal import IETF_RFC_9923

extension IETF.RFC.`8259`.Value {

    struct Apple {
        private let octets: [UInt8]
        private let options: JSONSerialization.ReadingOptions
        private var position = 0
        private var recent: [UInt8: [UInt8]] = [:]

        init(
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
            throw IETF.RFC.`8259`.Value.refusal("Unable to parse empty data.")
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
        } else if head == [0xFE, 0xFF, 0, 0xFF] {
            encoding = (4, false)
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
        let whole = text.count & (width == 4 ? ~3 : ~1)
        if whole > 0 {
            let units = text.prefix(whole)
            if let octets = IETF.RFC.`8259`.Value.utf8(units, width: width, bigEndian: bigEndian) {
                return [UInt8](octets)
            }
            if width == 2 { return [] }
        }
        throw IETF.RFC.`8259`.Value.refusal(
            "Unable to convert data to a string using the detected encoding. The data may be corrupt."
        )
    }

    private static func unmarked(_ head: [UInt8], count: Int) -> (width: Int, bigEndian: Bool)? {
        guard count > 4, head.count == 4 else { return nil }
        if head == [0, 0, 0, 0] { return nil }
        if head[0] == 0, head[1] == 0, head[2] == 0 { return (4, true) }
        if head[1] == 0, head[2] == 0, head[3] == 0 { return (4, false) }
        if head[0] == 0, head[2] == 0 { return head[3] == 0 ? nil : (2, true) }
        if head[1] == 0, head[3] == 0 { return (2, false) }
        return nil
    }

    private static func failure(
        _ message: Swift.String,
        in octets: [UInt8],
        at index: Int,
        countingLinesTo end: Int? = nil
    ) -> NSError {
        var line = 1
        var start = 0
        for offset in 0..<min(end ?? index, octets.count) {
            let octet = octets[offset]
            let isJoined = octet == 0x0D && offset + 1 < octets.count && octets[offset + 1] == 0x0A
            if (octet == 0x0A || octet == 0x0D) && !isJoined {
                line += 1
                start = offset + 1
            }
        }
        return failure(
            describedAs: "\(message) around line \(line), column \(index &- start).",
            at: index
        )
    }

    private static func failure(describedAs description: Swift.String, at index: Int) -> NSError {
        let code = CocoaError.propertyListReadCorrupt.rawValue
        #if canImport(Darwin)
            let details = NSMutableDictionary()
            details[NSDebugDescriptionErrorKey] = description
            details["NSJSONSerializationErrorIndex"] = index
            let error: CFError = CFErrorCreate(
                nil,
                NSCocoaErrorDomain as CFString,
                code,
                details as NSDictionary as CFDictionary
            )
            return error as any Swift.Error as NSError
        #else
            return NSError(
                domain: NSCocoaErrorDomain,
                code: code,
                userInfo: [
                    NSDebugDescriptionErrorKey: description,
                    "NSJSONSerializationErrorIndex": index,
                ]
            )
        #endif
    }

    private func failure(_ message: Swift.String, at index: Int) -> NSError {
        Self.failure(message, in: octets, at: index)
    }

    private static let digits = UInt8(0x30)...0x39

    private var current: UInt8? { octet(at: position) }

    private func octet(at index: Int) -> UInt8? {
        octets.indices.contains(index) ? octets[index] : nil
    }

    private func part(from start: Int, to end: Int) -> ArraySlice<UInt8> {
        octets[start..<end]
    }
}

extension IETF.RFC.`8259`.Value.Apple {

    private struct Container {
        let isObject: Bool
        let elements: NSMutableArray
        let members: NSMutableDictionary
        var name: NSString

        init(isObject: Bool) {
            self.isObject = isObject
            elements = NSMutableArray()
            members = NSMutableDictionary()
            name = ""
        }
    }

    mutating func value() throws(NSError) -> Any {
        skip()
        guard position < octets.count else {
            throw failure("JSON text did not have any content", at: position)
        }
        let first = current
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
            guard open.count < 513 else {
                throw failure("Too many nested arrays or dictionaries", at: position)
            }
            var value: Any
            switch current {
            case UInt8(ascii: "["), UInt8(ascii: "{"):
                var container = Container(isObject: current == UInt8(ascii: "{"))
                position &+= 1
                try advance()
                guard current == Self.close(container) else {
                    if container.isObject { container.name = try name() }
                    open.append(container)
                    continue
                }
                position &+= 1
                value = finished(container)

            case UInt8(ascii: "\""):
                value = try leaf()

            case UInt8(ascii: "t"):
                try literal("true")
                value = IETF.RFC.`8259`.Value.foundation(true)

            case UInt8(ascii: "f"):
                try literal("false")
                value = IETF.RFC.`8259`.Value.foundation(false)

            case UInt8(ascii: "n"):
                try literal("null")
                value = IETF.RFC.`8259`.Value.foundationNull

            case let octet? where octet == UInt8(ascii: "-") || Self.digits.contains(octet):
                value = try number()

            default:
                throw failure("Invalid value", at: position)
            }

            while true {
                guard var container = open.popLast() else { return value }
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
                if current == UInt8(ascii: ",") {
                    position &+= 1
                    try advance()
                    if current != Self.close(container) {
                        if container.isObject { container.name = try name() }
                        open.append(container)
                        break
                    }
                } else if current != Self.close(container) {
                    throw failure(
                        container.isObject ? "Badly formed object" : "Badly formed array",
                        at: position
                    )
                }
                position &+= 1
                value = finished(container)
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
            position &+= 1
        }
    }

    private mutating func advance() throws(NSError) {
        guard position < octets.count else {
            throw failure("Unexpected end of file during JSON parse.", at: position &- 1)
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
        guard current == UInt8(ascii: "\"") else {
            throw failure("No string key for value in object", at: position)
        }
        let start = position &+ 1
        let (name, _) = try string()
        if options.contains(.mutableLeaves) { _ = isRepeated(start..<position &- 1) }
        try separator()
        guard current == UInt8(ascii: ":") else {
            throw failure("No value for key in object", at: position)
        }
        position &+= 1
        try advance()
        return name as NSString
    }

    private mutating func literal(_ literal: Swift.String) throws(NSError) {
        let expected = literal.utf8
        guard octets.count &- position >= expected.count else {
            throw failure("Unexpected end of file during JSON parse.", at: position)
        }
        guard part(from: position, to: position &+ expected.count).elementsEqual(expected) else {
            throw failure("Something looked like a '\(literal)' but wasn't", at: position)
        }
        position &+= expected.count
    }
}

extension IETF.RFC.`8259`.Value.Apple {

    private mutating func leaf() throws(NSError) -> Any {
        let isMutable = options.contains(.mutableLeaves)
        let start = position &+ 1
        let (text, isEscaped) = try string()
        guard isMutable else { return text }
        let isRepeated = isRepeated(start..<position &- 1)
        return isEscaped || isRepeated ? NSMutableString(string: text) : text
    }

    mutating func isRepeated(_ range: Range<Int>) -> Bool {
        guard !range.isEmpty else { return true }
        let text = [UInt8](part(from: range.lowerBound, to: range.upperBound))
        let slot = UInt8(truncatingIfNeeded: Self.hash(of: text))
        return recent.updateValue(text, forKey: slot) == text
    }

    static func hash(of text: [UInt8]) -> UInt32 {
        var hasher = IETF.RFC.`9923`.`FNV-1a`<UInt32>()
        var index = 0
        while index < text.count {
            hasher.update(with: text[index])
            index += text[index] == UInt8(ascii: "\\") ? Self.escape(at: index, in: text) : 1
        }
        return hasher.value
    }

    private static func escape(at index: Int, in octets: [UInt8]) -> Int {
        index + 1 < octets.count && octets[index + 1] == UInt8(ascii: "u") ? 6 : 2
    }

    private func closing(_ quote: Int) throws(NSError) -> Int {
        guard quote &+ 1 < octets.count else {
            throw failure("Unexpected end of file during string parse", at: quote)
        }
        var index = quote &+ 1
        while index < octets.count {
            switch octets[index] {
            case UInt8(ascii: "\""): return index

            case 0...31:
                throw Self.failure(
                    "Unescaped control character",
                    in: octets,
                    at: index,
                    countingLinesTo: quote
                )

            case UInt8(ascii: "\\"):
                index += Self.escape(at: index, in: octets)

            default: index &+= 1
            }
        }
        throw failure("Unterminated string", at: quote)
    }

    private mutating func string() throws(NSError) -> (text: Swift.String, isEscaped: Bool) {
        let quote = position
        let end = try closing(quote)
        position &+= 1
        var result: [UInt8] = []
        var start = position
        while position < end {
            guard current == UInt8(ascii: "\\") else {
                position &+= 1
                continue
            }
            result += part(from: start, to: position)
            result += Swift.String(try escape(before: end)).utf8
            start = position
        }
        let isEscaped = start > quote &+ 1
        result += part(from: start, to: end)
        guard let text = Self.text(result) else {
            throw failure("Unable to convert data to string", at: quote)
        }
        position = end &+ 1
        return (text, isEscaped)
    }

    private static func text(_ octets: [UInt8]) -> Swift.String? {
        if let text = Swift.String(bytes: octets, encoding: .utf8) { return text }

        var repaired: [UInt8] = []
        var rest = octets.makeIterator()
        var parser = Unicode.UTF8.ForwardParser()
        var index = 0
        while true {
            switch parser.parseScalar(from: &rest) {
            case .valid(let scalar):
                repaired += scalar
                index &+= scalar.count

            case .error(let length):
                guard length == 1, octets[index] == 0xA9 else { return nil }
                repaired += "\u{FFFD}".utf8
                index &+= 1

            case .emptyInput:
                return Swift.String(bytes: repaired, encoding: .utf8)
            }
        }
    }

    private mutating func escape(before end: Int) throws(NSError) -> Unicode.Scalar {
        let start = position
        position &+= 2

        switch octet(at: start &+ 1) {
        case UInt8(ascii: "\""): return "\""
        case UInt8(ascii: "\\"): return "\\"
        case UInt8(ascii: "/"): return "/"
        case UInt8(ascii: "b"): return "\u{08}"
        case UInt8(ascii: "f"): return "\u{0C}"
        case UInt8(ascii: "n"): return "\n"
        case UInt8(ascii: "r"): return "\r"
        case UInt8(ascii: "t"): return "\t"

        case UInt8(ascii: "u"):
            var value = try hexadecimal()
            if value & 0xFC00 == 0xD800 {
                guard current == UInt8(ascii: "\\"), octet(at: position &+ 1) == UInt8(ascii: "u")
                else {
                    throw failure(
                        end &- position < 6
                            ? "Unexpected end of file during string parse (expected low-surrogate code point but did not find one)."
                            : "Missing low code point in surrogate pair",
                        at: start
                    )
                }
                position &+= 2
                let low = try hexadecimal()
                guard low & 0xFC00 == 0xDC00 else {
                    throw failure("Invalid surrogate pair in unicode escape sequence", at: start)
                }
                value = IETF.RFC.`8259`.scalar(high: value, low: low)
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

    private mutating func hexadecimal() throws(NSError) -> UInt32 {
        var value: UInt32 = 0
        for _ in 0..<4 {
            guard let bits = current.flatMap({ Character(Unicode.Scalar($0)).hexDigitValue }) else {
                throw failure("Invalid hex digit in unicode escape sequence", at: position)
            }
            value = value << 4 | UInt32(bits)
            position &+= 1
        }
        return value
    }
}

extension IETF.RFC.`8259`.Value.Apple {

    private var isDigit: Bool {
        current.map(Self.digits.contains) ?? false
    }

    private func isAt(_ expected: Unicode.Scalar) -> Bool {
        current.map { UInt32($0) == expected.value } ?? false
    }

    private func missing(_ message: Swift.String) -> NSError {
        failure(message, at: min(position, octets.count &- 1))
    }

    private mutating func digits() -> Int {
        let start = position
        while isDigit { position &+= 1 }
        return position &- start
    }

    private mutating func number() throws(NSError) -> NSNumber {
        let start = position
        if isAt("-") { position &+= 1 }
        guard isDigit else { throw missing("Number with minus sign but no digits") }

        var count = 0
        if isAt("0") {
            position &+= 1
            guard !isDigit else { throw failure("Number with leading zero", at: position) }
        } else {
            count = digits()
        }

        var isInteger = true
        var isTooLong = false
        if isAt(".") {
            isInteger = false
            position &+= 1
            let fraction = digits()
            guard fraction > 0 else {
                throw missing("Number with decimal point but no additional digits")
            }
            count &+= fraction
        }

        if isAt("e") || isAt("E") {
            isInteger = false
            position &+= 1
            let exponent = position
            var isSigned = false
            if isAt("+") || isAt("-") {
                isSigned = true
                position &+= 1
            }
            guard digits() > 0 else {
                if isSigned {
                    throw missing("Number with '+' or '-' but no additional digits")
                }
                throw position < octets.count
                    ? missing("Number with 'e' but no additional digits")
                    : missing("Number with exponent followed by EoF")
            }
            isTooLong = position &- exponent > 4
        }

        let text = Swift.String(decoding: part(from: start, to: position), as: UTF8.self)
        guard !isTooLong, let number = Self.number(text, isInteger: isInteger, digits: count)
        else {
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
                if let value = Int64(text) { return IETF.RFC.`8259`.Number.Parsed.integer(value).foundation }
            } else {
                if let value = UInt64(text) { return IETF.RFC.`8259`.Number.Parsed.unsigned(value).foundation }
            }
        }
        if digits > 17 {
            return IETF.RFC.`8259`.Value.foundation(decimal: text)
        }
        guard let value = Double(json: text), value != .infinity else { return nil }
        return IETF.RFC.`8259`.Number.Parsed.float(value).foundation
    }
}
