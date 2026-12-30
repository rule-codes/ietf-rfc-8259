extension IETF.RFC.`8259` {

    @frozen public struct Array: Sendable, Hashable {

        @usableFromInline
        internal var _storage: [Value]

        public init() {
            _storage = []
        }

        public init(_ elements: [Value]) {
            _storage = elements
        }
    }
}

extension IETF.RFC.`8259`.Array: Swift::RandomAccessCollection, Swift::MutableCollection {
    public typealias Index = Int
    public typealias Element = IETF.RFC.`8259`.Value

    public var startIndex: Int { 0 }
    public var endIndex: Int { _storage.endIndex }

    public func index(after i: Int) -> Int {
        _storage.index(after: i)
    }

    public func index(before i: Int) -> Int {
        _storage.index(before: i)
    }

    public subscript(position: Int) -> IETF.RFC.`8259`.Value {
        get { _storage[position] }
        set { _storage[position] = newValue }
    }
}

extension IETF.RFC.`8259`.Array: Swift::RangeReplaceableCollection {
    public mutating func replaceSubrange<C>(
        _ subrange: Range<Int>,
        with newElements: C
    ) where C: Swift::Collection, C.Element == IETF.RFC.`8259`.Value {
        _storage.replaceSubrange(subrange, with: newElements)
    }
}

extension IETF.RFC.`8259`.Array: ExpressibleByArrayLiteral {
    public init(arrayLiteral elements: IETF.RFC.`8259`.Value...) {
        _storage = elements
    }
}

extension IETF.RFC.`8259`.Array: CustomStringConvertible {
    public var description: String {
        IETF.RFC.`8259`.Value.array(self).description
    }
}

extension IETF.RFC.`8259`.Array {
    public func hash(into hasher: inout Hasher) {
        IETF.RFC.`8259`.Value.array(self).hash(into: &hasher)
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        IETF.RFC.`8259`.Value.array(lhs) == .array(rhs)
    }
}
