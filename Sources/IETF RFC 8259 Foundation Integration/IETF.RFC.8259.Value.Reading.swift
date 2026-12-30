#if !canImport(Darwin)
    internal import Foundation
    import IETF_RFC_8259

    extension IETF.RFC.`8259`.Value {

        struct Reading {
            private let octets: [UInt8]
            private let options: JSONSerialization.ReadingOptions
            private var position = 0
            private var hasUnrepresentableNumber = false

            init(_ octets: [UInt8], options: JSONSerialization.ReadingOptions) {
                self.octets = octets
                self.options = options
            }
        }
    }

    extension IETF.RFC.`8259`.Value.Reading {

        static func error(_ description: Swift.String) -> NSError {
            IETF.RFC.`8259`.Value.refusal(description)
        }

        private static var end: NSError { error("Unexpected end of file during JSON parse.") }

        private static func unexpected(at position: Int) -> NSError {
            error("Invalid value around character \(position).")
        }

        private struct Unrepresentable {
            let text: Swift.String
        }

        private struct Container {
            let isObject: Bool
            var elements: [Any] = []
            var members: [Swift.String: Any] = [:]
            var name = ""
        }

        mutating func value() throws(NSError) -> Any {
            let value = try whole()

            let isContainer = value is [Any] || value is [Swift.String: Any]
            guard isContainer || options.contains(.fragmentsAllowed) else {
                throw Self.error(
                    "JSON text did not start with array or object and option to allow fragments not set."
                )
            }
            if hasUnrepresentableNumber, let text = Self.unrepresentable(in: value) {
                throw Self.error("Number \(text) is not representable in Swift.")
            }
            return finished(value)
        }

        private mutating func whole() throws(NSError) -> Any {
            var open: [Container] = []
            _ = try next()

            while true {
                var value: Any
                switch octets[position] {
                case UInt8(ascii: "["), UInt8(ascii: "{"):
                    let isObject = octets[position] == UInt8(ascii: "{")
                    position &+= 1
                    guard open.count < 512 else {
                        throw Self.error(
                            "Too many nested arrays or dictionaries around character \(position)."
                        )
                    }
                    var container = Container(isObject: isObject)
                    guard try next() == (isObject ? UInt8(ascii: "}") : UInt8(ascii: "]")) else {
                        if isObject { container.name = try name() }
                        open.append(container)
                        continue
                    }
                    position &+= 1
                    value = isObject ? container.members : container.elements

                case UInt8(ascii: "\""):
                    value = try string()

                case UInt8(ascii: "t"):
                    try literal("true")
                    value = IETF.RFC.`8259`.Value.foundation(true)

                case UInt8(ascii: "f"):
                    try literal("false")
                    value = IETF.RFC.`8259`.Value.foundation(false)

                case UInt8(ascii: "n"):
                    try literal("null")
                    value = IETF.RFC.`8259`.Value.foundationNull

                case UInt8(ascii: "-"), UInt8(ascii: "0")...UInt8(ascii: "9"):
                    value = try number()

                default:
                    throw Self.unexpected(at: position)
                }

                while true {
                    guard var container = open.popLast() else {
                        try trailing()
                        return value
                    }
                    let isObject = container.isObject
                    if isObject {
                        container.members[container.name] = value
                    } else {
                        container.elements.append(value)
                    }

                    let close = isObject ? UInt8(ascii: "}") : UInt8(ascii: "]")
                    let octet = try next()
                    if octet == UInt8(ascii: ",") {
                        position &+= 1
                        if try next() != close {
                            if isObject { container.name = try name() }
                            open.append(container)
                            break
                        }
                    } else if octet != close {
                        throw Self.unexpected(at: position)
                    }
                    position &+= 1
                    value = isObject ? container.members : container.elements
                }
            }
        }

        private mutating func trailing() throws(NSError) {
            while position < octets.count {
                guard Self.isWhitespace(octets[position]) else {
                    throw Self.unexpected(at: position)
                }
                position &+= 1
            }
        }

        private static func isWhitespace(_ octet: UInt8) -> Bool {
            octet == 0x20 || octet == 0x09 || octet == 0x0A || octet == 0x0D
        }

        private mutating func next() throws(NSError) -> UInt8 {
            while position < octets.count {
                let octet = octets[position]
                guard Self.isWhitespace(octet) else { return octet }
                position &+= 1
            }
            throw Self.end
        }

        private mutating func read() -> UInt8? {
            guard position < octets.count else { return nil }
            defer { position &+= 1 }
            return octets[position]
        }

        private mutating func name() throws(NSError) -> Swift.String {
            let name = try string()
            guard try next() == UInt8(ascii: ":") else { throw Self.unexpected(at: position) }
            position &+= 1
            _ = try next()
            return name
        }

        private mutating func literal(_ literal: Swift.String) throws(NSError) {
            for expected in literal.utf8 {
                guard let octet = read(), octet == expected else {
                    throw position >= octets.count ? Self.end : Self.unexpected(at: position &- 1)
                }
            }
        }

        private func part(from start: Int, to end: Int) -> ArraySlice<UInt8> {
            octets[start..<end]
        }

        private func text(from start: Int, to end: Int) throws(NSError) -> Swift.String {
            let raw = part(from: start, to: end)
            guard let text = Swift.String(bytes: raw, encoding: .utf8) else {
                throw Self.error(
                    "Invalid UTF-8 sequence \(Data(raw)) starting from character \(start)."
                )
            }
            return text
        }

        private mutating func string() throws(NSError) -> Swift.String {
            guard read() == UInt8(ascii: "\"") else { throw Self.unexpected(at: position &- 1) }

            var result = ""
            var start = position
            while position < octets.count {
                switch octets[position] {
                case UInt8(ascii: "\""):
                    result += try text(from: start, to: position)
                    position &+= 1
                    return result

                case 0...31:
                    _ = try text(from: start, to: position &+ 1)
                    throw Self.error("Unescaped control character around character \(position).")

                case UInt8(ascii: "\\"):
                    result += try text(from: start, to: position)
                    result.unicodeScalars.append(try escape())
                    start = position

                default:
                    position &+= 1
                }
            }
            throw Self.end
        }

        private mutating func escape() throws(NSError) -> Unicode.Scalar {
            let start = position
            position &+= 1
            guard let octet = read() else { throw Self.end }

            switch octet {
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
                    guard let backslash = read(), let letter = read() else { throw Self.end }
                    var low: UInt32 = 0
                    if backslash == UInt8(ascii: "\\"), letter == UInt8(ascii: "u") {
                        low = try hexadecimal()
                    }
                    guard low & 0xFC00 == 0xDC00 else {
                        _ = try text(from: start, to: position)
                        throw Self.error(
                            "Unexpected end of file during string parse (expected low-surrogate code point but did not find one)."
                        )
                    }
                    value = IETF.RFC.`8259`.scalar(high: value, low: low)
                }
                guard let scalar = Unicode.Scalar(value) else {
                    _ = try text(from: start, to: position)
                    throw Self.error(
                        "Unable to convert hex escape sequence (no high character) to UTF8-encoded character."
                    )
                }
                return scalar

            default:
                _ = try text(from: start, to: position)
                throw Self.error("Invalid escape sequence around character \(start).")
            }
        }

        private mutating func hexadecimal() throws(NSError) -> UInt32 {
            let start = position
            guard octets.count &- position >= 4 else { throw Self.end }
            let digits = part(from: position, to: position &+ 4)
            position &+= 4

            var value: UInt32 = 0
            for digit in digits {
                guard let bits = Character(Unicode.Scalar(digit)).hexDigitValue else {
                    let shown = Swift.String(decoding: digits, as: UTF8.self)
                    throw Self.error("Invalid hex encoded sequence in \"\(shown)\" at \(start).")
                }
                value = value << 4 | UInt32(bits)
            }
            return value
        }

        private enum Part {
            case integer
            case fraction
            case exponent
            case exponentSign
        }

        private mutating func number() throws(NSError) -> Any {
            let start = position
            var part = Part.integer
            var digits = octets[position] == UInt8(ascii: "-") ? 0 : 1
            var hasLeadingZero = octets[position] == UInt8(ascii: "0")
            position &+= 1

            scan: while position < octets.count {
                let octet = octets[position]
                switch octet {
                case UInt8(ascii: "0")...UInt8(ascii: "9"):
                    guard !hasLeadingZero else {
                        throw Self.error("Number with leading zero around character \(position).")
                    }
                    if octet == UInt8(ascii: "0"), digits == 0, part == .integer {
                        hasLeadingZero = true
                    }
                    digits &+= 1

                case UInt8(ascii: "."):
                    guard digits > 0, part == .integer else { throw Self.unexpected(at: position) }
                    hasLeadingZero = false
                    part = .fraction
                    digits = 0

                case UInt8(ascii: "e"), UInt8(ascii: "E"):
                    guard digits > 0, part == .integer || part == .fraction else {
                        throw Self.unexpected(at: position)
                    }
                    hasLeadingZero = false
                    part = .exponent
                    digits = 0

                case UInt8(ascii: "+"), UInt8(ascii: "-"):
                    guard digits == 0, part == .exponent else {
                        throw Self.unexpected(at: position)
                    }
                    part = .exponentSign

                case 0x20, 0x09, 0x0A, 0x0D,
                    UInt8(ascii: ","), UInt8(ascii: "]"), UInt8(ascii: "}"):
                    guard digits > 0 else { throw Self.unexpected(at: position) }
                    break scan

                default:
                    throw Self.unexpected(at: position)
                }
                position &+= 1
            }
            guard digits > 0 else { throw Self.end }

            let text = Swift.String(decoding: self.part(from: start, to: position), as: UTF8.self)
            guard let number = Self.number(text) else {
                hasUnrepresentableNumber = true
                return Unrepresentable(text: text)
            }
            return number
        }

        private static func number(_ text: Swift.String) -> NSNumber? {
            let exponentMark = text.firstIndex(of: "e")
            let isInteger = exponentMark == nil && !text.contains(".")
            let count = text[..<(exponentMark ?? text.endIndex)].count

            if isInteger {
                if text.hasPrefix("-") {
                    if count <= 19, let value = Int64(text) { return IETF.RFC.`8259`.Number.Parsed.integer(value).foundation }
                } else {
                    if count <= 20, let value = UInt64(text) {
                        return IETF.RFC.`8259`.Number.Parsed.unsigned(value).foundation
                    }
                }
            }

            let exponent = exponentMark.flatMap { Int(text[text.index(after: $0)...]) } ?? 0
            if count > 17, exponent >= -128, exponent <= 127,
                let decimal = IETF.RFC.`8259`.Value.foundation(decimal: text)
            {
                return decimal
            }

            if let value = Double(json: text), value.isFinite {
                return IETF.RFC.`8259`.Number.Parsed.float(value).foundation
            }
            return nil
        }

        private static func unrepresentable(in value: Any) -> Swift.String? {
            var pending = [value]
            while let value = pending.popLast() {
                if let found = value as? Unrepresentable { return found.text }
                if let elements = value as? [Any] { pending.append(contentsOf: elements.reversed()) }
                if let members = value as? [Swift.String: Any] {
                    pending.append(contentsOf: members.values)
                }
            }
            return nil
        }

        private func finished(_ value: Any) -> Any {
            let containers = options.contains(.mutableContainers)
            let leaves = options.contains(.mutableLeaves)
            guard containers || leaves else { return value }

            if let elements = value as? [Any] {
                let finished = elements.map { self.finished($0) }
                return containers ? NSMutableArray(array: finished, copyItems: false) : finished
            }
            if let members = value as? [Swift.String: Any] {
                let finished = members.mapValues { self.finished($0) }
                return containers
                    ? NSMutableDictionary(dictionary: finished, copyItems: false) : finished
            }
            if leaves, type(of: value) == Swift.String.self, let string = value as? Swift.String {
                return NSMutableString(string: string)
            }
            return value
        }
    }
#endif
