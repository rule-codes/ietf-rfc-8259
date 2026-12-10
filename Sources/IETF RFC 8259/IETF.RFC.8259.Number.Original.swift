public import Byte

extension IETF.RFC.`8259`.Number {

    public struct Original: Sendable, Hashable {
        @usableFromInline
        internal let storage: Storage

        @usableFromInline
        internal init(storage: Storage) {
            self.storage = storage
        }
    }
}

extension IETF.RFC.`8259`.Number.Original {

    public init<Bytes: Swift::Collection>(_ bytes: Bytes) where Bytes.Element == Byte {
        let array = Swift::Array(bytes)
        if array.count <= 23 {
            self.init(storage: .inline(Inline(array)))
        } else {
            self.init(storage: .heap(array))
        }
    }

    @inlinable
    public init(_ bytes: borrowing Swift::Span<Byte>) {
        if bytes.count <= 23 {
            self.init(storage: .inline(Inline(bytes)))
        } else {

            var heap: [Byte] = []
            heap.reserveCapacity(bytes.count)
            for element in bytes.indices { heap.append(bytes[element]) }
            self.init(storage: .heap(heap))
        }
    }

    public var bytes: [Byte] {
        switch storage {
        case .inline(let inline):
            return inline.bytes

        case .heap(let array):
            return array
        }
    }

    @inlinable
    public var count: Int {
        switch storage {
        case .inline(let inline): return Int(inline.count)
        case .heap(let array): return array.count
        }
    }

    @inlinable
    public var indices: Range<Int> { 0..<count }

    @inlinable
    public subscript(index: Int) -> Byte {
        switch storage {
        case .inline(let inline): return inline[index]
        case .heap(let array): return array[index]
        }
    }

    public var string: String {
        let count = count
        return String(unsafeUninitializedCapacity: count) { buffer in
            for index in 0..<count { unsafe buffer[index] = self[index].underlying }
            return count
        }
    }
}
