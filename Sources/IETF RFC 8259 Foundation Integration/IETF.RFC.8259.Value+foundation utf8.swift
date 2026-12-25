import Byte
public import Foundation
public import IETF_RFC_8259
import Lexer

extension IETF.RFC.`8259`.Value {

    public static func foundation(utf8 text: Data) -> Any? {
        do {
            _ = try UTF8Span(validating: text.span)
        } catch {
            return nil
        }
        return text.span.bytes { bytes -> Any? in
            do throws(IETF.RFC.`8259`.Error) {
                guard try isFoundationContainer(bytes) else { return nil }
                return try foundationContainer(bytes)
            } catch {
                return nil
            }
        }
    }

    private static func isFoundationContainer(
        _ bytes: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`8259`.Error) -> Bool {
        var events = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>(bytes, limit: 512)
        var objects = InlineArray<8, UInt64>(repeating: 0)
        var level = 0
        var takesValue = true
        var takesName = false
        var takesColon = false
        var takesEnd = false
        while let token = try events.next() {
            switch token {
            case .objectStart, .arrayStart:
                guard takesValue else { return false }
                let isObject = token == .objectStart
                let bit: UInt64 = 1 << (level % 64)
                if isObject { objects[level / 64] |= bit } else { objects[level / 64] &= ~bit }
                level += 1
                takesValue = !isObject
                takesName = isObject
                takesEnd = true

            case .objectEnd, .arrayEnd:
                guard takesEnd, level > 0,
                    (objects[(level - 1) / 64] >> ((level - 1) % 64)) & 1 == (token == .objectEnd ? 1 : 0)
                else { return false }
                level -= 1
                takesValue = false
                takesName = false
                takesEnd = level > 0

            case .comma:
                guard takesEnd, !takesValue, !takesName else { return false }
                takesName = (objects[(level - 1) / 64] >> ((level - 1) % 64)) & 1 == 1
                takesValue = !takesName
                takesEnd = false

            case .colon:
                guard takesColon else { return false }
                takesColon = false
                takesValue = true

            case .string:
                try IETF.RFC.`8259`.Pull.Tokens.skipString(scanner: &events.scanner)
                if takesName {
                    takesName = false
                    takesColon = true
                    takesEnd = false
                } else {
                    guard takesValue, level > 0 else { return false }
                    takesValue = false
                    takesEnd = true
                }

            case .number:
                let start = events.scanner.position
                try IETF.RFC.`8259`.Pull.Tokens.skipNumber(scanner: &events.scanner)
                guard takesValue, level > 0, events.scanner.extract(from: start, to: events.scanner.position).count < 17
                else { return false }
                takesValue = false
                takesEnd = true

            case .null, .true, .false:
                guard takesValue, level > 0 else { return false }
                takesValue = false
                takesEnd = true

            case .unknown:
                return false
            }
        }
        return level == 0 && !takesValue && !takesName
    }

    private static func foundationContainer(
        _ bytes: borrowing Swift.Span<Byte>
    ) throws(IETF.RFC.`8259`.Error) -> Any? {
        var events = Lexer.Pull.Stream<IETF.RFC.`8259`.Pull.Tokens>(bytes, limit: 512)
        var values: [Any] = []
        values.reserveCapacity(16)
        var names: [String] = []
        var open = InlineArray<512, Int>(repeating: 0)
        var level = 0
        var takesName = false
        while let token = try events.next() {
            let value: Any
            switch token {
            case .objectStart, .arrayStart:
                takesName = token == .objectStart
                if takesName, names.capacity == 0 { names.reserveCapacity(16) }
                open[level] = values.count << 1 | (takesName ? 1 : 0)
                level += 1
                continue

            case .comma:
                takesName = open[level - 1] & 1 == 1
                continue

            case .colon:
                takesName = false
                continue

            case .arrayEnd:
                level -= 1
                let start = open[level] >> 1
                if level == 0 { return values }
                value = Swift.Array(values[start...])
                values.removeSubrange(start...)

            case .objectEnd:
                level -= 1
                let start = open[level] >> 1
                let count = values.count - start
                let first = names.count - count
                var members = [String: Any](minimumCapacity: count)
                for offset in 0..<count
                where members.updateValue(values[start + offset], forKey: names[first + offset]) != nil {
                    return nil
                }
                values.removeSubrange(start...)
                names.removeSubrange(first...)
                if level == 0 { return members }
                value = members

            case .string:
                let string = try events.currentString()
                if takesName {
                    names.append(string)
                    continue
                }
                value = string

            case .number:
                guard let number = try events.currentNumber().foundation else { return nil }
                value = number

            case .null:
                value = NSNull()

            case .true:
                value = NSNumber(value: true)

            case .false:
                value = NSNumber(value: false)

            case .unknown:
                return nil
            }
            values.append(value)
        }
        return nil
    }
}
