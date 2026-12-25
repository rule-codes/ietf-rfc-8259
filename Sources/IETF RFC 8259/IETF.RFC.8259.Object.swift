extension IETF.RFC.`8259` {

    @frozen public struct Object: Sendable, Hashable {

        @usableFromInline
        internal var _storage: [(key: String, value: Value)]

        public init() {
            _storage = []
        }

        public init(_ elements: [(key: String, value: Value)]) {
            _storage = elements
        }
    }
}

extension IETF.RFC.`8259`.Object {

    public var count: Int {
        _storage.count
    }

    public var isEmpty: Bool {
        _storage.isEmpty
    }

    public var keys: [String] {
        _storage.map { $0.key }
    }

    public var values: [Value] {
        _storage.map { $0.value }
    }
}

extension IETF.RFC.`8259`.Object {

    @usableFromInline
    internal var membersInNameOrder: [(key: String, value: IETF.RFC.`8259`.Value)] {
        let precedes = { (lhs: Element, rhs: Element) in
            lhs.key.utf8.lexicographicallyPrecedes(rhs.key.utf8)
        }
        let isOrdered = !zip(_storage.dropFirst(), _storage).contains { precedes($0, $1) }
        return isOrdered ? _storage : _storage.sorted(by: precedes)
    }
}

extension IETF.RFC.`8259`.Object {

    public var repeatedNames: [String] {
        var reported: [Name: Bool] = [:]
        var repeated: [String] = []
        for (key, _) in _storage {
            let name = Name(key)
            switch reported[name] {
            case nil:
                reported[name] = false

            case false?:
                reported[name] = true
                repeated.append(key)

            case true?:
                break
            }
        }
        return repeated
    }
}

extension IETF.RFC.`8259`.Object {

    public subscript(_ key: String) -> IETF.RFC.`8259`.Value? {
        get {
            _storage.first { IETF.RFC.`8259`.equal($0.key, key) }?.value
        }
        set {
            guard let newValue else {
                _storage.removeAll { IETF.RFC.`8259`.equal($0.key, key) }
                return
            }
            guard let first = _storage.firstIndex(where: { IETF.RFC.`8259`.equal($0.key, key) }) else {
                _storage.append((key, newValue))
                return
            }
            _storage[first] = (key, newValue)
            for index in _storage.indices.dropFirst(first + 1).reversed()
            where IETF.RFC.`8259`.equal(_storage[index].key, key) {
                _storage.remove(at: index)
            }
        }
    }
}

extension IETF.RFC.`8259`.Object: Swift::Sequence {
    public typealias Element = (key: String, value: IETF.RFC.`8259`.Value)

    @inlinable
    public func makeIterator() -> Iterator {
        Iterator(_storage)
    }
}

extension IETF.RFC.`8259`.Object: Swift::Collection {
    public typealias Index = Int

    public var startIndex: Int { _storage.startIndex }
    public var endIndex: Int { _storage.endIndex }

    public func index(after i: Int) -> Int {
        _storage.index(after: i)
    }

    public subscript(position: Int) -> Element {
        _storage[position]
    }
}

extension IETF.RFC.`8259`.Object: ExpressibleByDictionaryLiteral {
    public init(dictionaryLiteral elements: (String, IETF.RFC.`8259`.Value)...) {
        _storage = elements.map { (key: $0.0, value: $0.1) }
    }
}

extension IETF.RFC.`8259`.Object: CustomStringConvertible {
    public var description: String {
        let pairs = _storage.map { "\(IETF.RFC.`8259`.quoted($0.key)): \($0.value)" }
        return "{\(pairs.joined(separator: ", "))}"
    }
}

extension IETF.RFC.`8259`.Object {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(_storage.count)
        for (key, value) in _storage {
            hasher.combine(Name(key))
            hasher.combine(value)
        }
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        guard lhs._storage.count == rhs._storage.count else { return false }
        for i in lhs._storage.indices {
            guard IETF.RFC.`8259`.equal(lhs._storage[i].key, rhs._storage[i].key),
                lhs._storage[i].value == rhs._storage[i].value
            else {
                return false
            }
        }
        return true
    }
}
