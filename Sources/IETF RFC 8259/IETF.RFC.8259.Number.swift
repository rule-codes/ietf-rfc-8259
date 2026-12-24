import Byte

extension IETF.RFC.`8259` {

    @frozen public struct Number: Hashable {

        public let parsed: Parsed

        public let original: Original

        @inlinable
        public init(unchecked parsed: Parsed, original: Original) {
            self.parsed = parsed
            self.original = original
        }
    }
}

extension IETF.RFC.`8259`.Number {

    public var int64: Int64? {
        guard case .integer(let v) = parsed else { return nil }
        return v
    }

    public var uint64: UInt64? {
        guard case .unsigned(let v) = parsed else { return nil }
        return v
    }

    public var int: Int? {
        switch parsed {
        case .integer(let v):
            return Int(exactly: v)

        case .unsigned(let v):
            return Int(exactly: v)

        case .float(let v):
            guard v == v.rounded() else { return nil }
            return Int(exactly: v)
        }
    }

    public var double: Double {
        switch parsed {
        case .integer(let v): return Double(v)
        case .unsigned(let v): return Double(v)
        case .float(let v): return v
        }
    }

    public var isFloatingPoint: Bool {
        guard case .float = parsed else { return false }
        return true
    }

    public var isInteger: Bool {
        switch parsed {
        case .integer, .unsigned:
            return true

        case .float(let v):
            return v == v.rounded() && v.isFinite
        }
    }
}

extension IETF.RFC.`8259`.Number: CustomStringConvertible {
    public var description: String {
        original.string
    }
}

extension IETF.RFC.`8259`.Number {

    public init?(_ original: Original) {
        let text = original.string
        if let value = Int64(text) {
            self.init(unchecked: .integer(value), original: original)
        } else if let value = UInt64(text) {
            self.init(unchecked: .unsigned(value), original: original)
        } else if let value = Double(text), value.isFinite {
            self.init(unchecked: .float(value), original: original)
        } else {
            return nil
        }
    }

    public init(_ value: some BinaryInteger) {
        let original = Original(unchecked: String(value))
        if let signed = Int64(exactly: value) {
            self.init(unchecked: .integer(signed), original: original)
        } else if let unsigned = UInt64(exactly: value) {
            self.init(unchecked: .unsigned(unsigned), original: original)
        } else {
            self.init(unchecked: .float(Double(value)), original: original)
        }
    }

    public init?(_ value: Double) {
        guard value.isFinite else { return nil }
        self.init(unchecked: .float(value), original: Original(unchecked: String(value)))
    }
}
