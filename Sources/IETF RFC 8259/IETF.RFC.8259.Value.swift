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

    @available(*, deprecated, message: "the position is an Ordinal: write value[Ordinal(UInt(index))]")
    @_disfavoredOverload
    public subscript(_ index: some BinaryInteger) -> IETF.RFC.`8259`.Value? {
        guard let position = UInt(exactly: index) else { return nil }
        return self[Ordinal(position)]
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
        self = .number(IETF.RFC.`8259`.Number(value))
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
        switch self {
        case .null:
            return "null"

        case .bool(let b):
            return b ? "true" : "false"

        case .number(let n):
            return n.description

        case .string(let s):
            return IETF.RFC.`8259`.quoted(s)

        case .array(let a):
            return a.description

        case .object(let o):
            return o.description
        }
    }
}

extension IETF.RFC.`8259`.Value {

    public static func from<T>(_ optional: T?, transform: (T) -> IETF.RFC.`8259`.Value) -> IETF.RFC.`8259`.Value {
        guard let value = optional else { return .null }
        return transform(value)
    }
}
