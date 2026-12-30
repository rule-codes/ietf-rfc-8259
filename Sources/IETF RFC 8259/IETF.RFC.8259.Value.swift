public import Ordinal

extension IETF.RFC.`8259` {

    @frozen public enum Value: Sendable, Hashable {

        case null

        case bool(Bool)

        case number(Number)

        case string(String)

        case array(Array)

        case object(Object)
    }
}

extension IETF.RFC.`8259`.Value {

    public static func == (lhs: Self, rhs: Self) -> Bool {
        var pending: [(lhs: Self, rhs: Self)] = []
        guard matches(lhs, rhs, pending: &pending) else { return false }
        while let pair = pending.popLast() {
            switch pair {
            case (.array(let lhs), .array(let rhs)):
                guard lhs.count == rhs.count else { return false }
                for (lhs, rhs) in zip(lhs._storage, rhs._storage) {
                    guard matches(lhs, rhs, pending: &pending) else { return false }
                }

            case (.object(let lhs), .object(let rhs)):
                guard lhs.count == rhs.count else { return false }
                for (lhs, rhs) in zip(lhs._storage, rhs._storage) {
                    guard IETF.RFC.`8259`.equal(lhs.key, rhs.key), matches(lhs.value, rhs.value, pending: &pending) else { return false }
                }

            default:
                return false
            }
        }
        return true
    }

    private static func matches(_ lhs: Self, _ rhs: Self, pending: inout [(lhs: Self, rhs: Self)]) -> Bool {
        switch (lhs, rhs) {
        case (.null, .null):
            return true

        case (.bool(let lhs), .bool(let rhs)):
            return lhs == rhs

        case (.number(let lhs), .number(let rhs)):
            return lhs == rhs

        case (.string(let lhs), .string(let rhs)):
            return IETF.RFC.`8259`.equal(lhs, rhs)

        case (.array, .array), (.object, .object):
            pending.append((lhs, rhs))
            return true

        case (.null, _), (.bool, _), (.number, _), (.string, _), (.array, _), (.object, _):
            return false
        }
    }

    public func hash(into hasher: inout Hasher) {
        var pending: [Self] = []
        combine(into: &hasher, pending: &pending)
        while let container = pending.popLast() {
            switch container {
            case .array(let array):
                for element in array._storage {
                    element.combine(into: &hasher, pending: &pending)
                }

            case .object(let object):
                for (key, value) in object._storage {
                    hasher.combine(IETF.RFC.`8259`.Object.Name(key))
                    value.combine(into: &hasher, pending: &pending)
                }

            case .null, .bool, .number, .string:
                break
            }
        }
    }

    private func combine(into hasher: inout Hasher, pending: inout [Self]) {
        switch self {
        case .null:
            hasher.combine(0 as UInt8)

        case .bool(let value):
            hasher.combine(1 as UInt8)
            hasher.combine(value)

        case .number(let value):
            hasher.combine(2 as UInt8)
            hasher.combine(value)

        case .string(let value):
            hasher.combine(3 as UInt8)
            hasher.combine(IETF.RFC.`8259`.Object.Name(value))

        case .array(let value):
            hasher.combine(4 as UInt8)
            hasher.combine(value.count)
            pending.append(self)

        case .object(let value):
            hasher.combine(5 as UInt8)
            hasher.combine(value.count)
            pending.append(self)
        }
    }
}

extension IETF.RFC.`8259`.Value {

    public var isNull: Bool {
        guard case .null = self else { return false }
        return true
    }

    public var bool: Bool? {
        guard case .bool(let b) = self else { return nil }
        return b
    }

    public var number: IETF.RFC.`8259`.Number? {
        guard case .number(let n) = self else { return nil }
        return n
    }

    public var string: String? {
        guard case .string(let s) = self else { return nil }
        return s
    }

    public var array: IETF.RFC.`8259`.Array? {
        guard case .array(let a) = self else { return nil }
        return a
    }

    public var object: IETF.RFC.`8259`.Object? {
        guard case .object(let o) = self else { return nil }
        return o
    }
}

extension IETF.RFC.`8259`.Value {

    public subscript(_ key: String) -> IETF.RFC.`8259`.Value? {
        object?[key]
    }

    public subscript(_ position: Ordinal) -> IETF.RFC.`8259`.Value? {
        guard let array = self.array,
            let index = Int(exactly: position),
            array.indices.contains(index)
        else {
            return nil
        }
        return array[index]
    }
}

extension IETF.RFC.`8259`.Value: ExpressibleByNilLiteral {
    public init(nilLiteral: ()) {
        self = .null
    }
}

extension IETF.RFC.`8259`.Value: ExpressibleByBooleanLiteral {
    public init(booleanLiteral value: Bool) {
        self = .bool(value)
    }
}

extension IETF.RFC.`8259`.Value: ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Int) {
        self = .number(IETF.RFC.`8259`.Number(value))
    }
}

extension IETF.RFC.`8259`.Value: ExpressibleByFloatLiteral {
    public init(floatLiteral value: Double) {
        self = IETF.RFC.`8259`.Number(value).map(Self.number) ?? .null
    }
}

extension IETF.RFC.`8259`.Value: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self = .string(value)
    }
}

extension IETF.RFC.`8259`.Value: ExpressibleByArrayLiteral {
    public init(arrayLiteral elements: IETF.RFC.`8259`.Value...) {
        self = .array(IETF.RFC.`8259`.Array(elements))
    }
}

extension IETF.RFC.`8259`.Value: ExpressibleByDictionaryLiteral {
    public init(dictionaryLiteral elements: (String, IETF.RFC.`8259`.Value)...) {
        self = .object(IETF.RFC.`8259`.Object(elements.map { (key: $0.0, value: $0.1) }))
    }
}

extension IETF.RFC.`8259`.Value: CustomStringConvertible {
    public var description: String {
        var text = ""
        var pending: [(before: String, value: Self?)] = [("", self)]
        while let (before, value) = pending.popLast() {
            text += before
            switch value {
            case nil:
                break

            case .null:
                text += "null"

            case .bool(let value):
                text += value ? "true" : "false"

            case .number(let number):
                text += number.description

            case .string(let string):
                text += IETF.RFC.`8259`.quoted(string)

            case .array(let array):
                text += "["
                pending.append(("]", nil))
                for (offset, element) in array._storage.enumerated().reversed() {
                    pending.append((offset == 0 ? "" : ", ", element))
                }

            case .object(let object):
                text += "{"
                pending.append(("}", nil))
                for (offset, member) in object._storage.enumerated().reversed() {
                    pending.append(((offset == 0 ? "" : ", ") + IETF.RFC.`8259`.quoted(member.key) + ": ", member.value))
                }
            }
        }
        return text
    }
}

extension IETF.RFC.`8259`.Value {

    public static func from<T>(_ optional: T?, transform: (T) -> IETF.RFC.`8259`.Value) -> IETF.RFC.`8259`.Value {
        guard let value = optional else { return .null }
        return transform(value)
    }
}
