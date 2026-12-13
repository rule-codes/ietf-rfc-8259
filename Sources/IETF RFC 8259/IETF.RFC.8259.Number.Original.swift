public import Byte
public import Ordinal

extension IETF.RFC.`8259`.Number {

    @frozen public struct Original: Sendable, Hashable {
        @usableFromInline
        internal let storage: Storage

        @usableFromInline
        internal init(storage: Storage) {
            self.storage = storage
        }
    }
}

extension IETF.RFC.`8259`.Number.Original {

    @inlinable
    public init<Bytes: Swift::Collection>(_ bytes: Bytes) where Bytes.Element == Byte {
        guard bytes.count <= 23 else {
            self.init(storage: .heap(Swift::Array(bytes)))
            return
        }
        var inline = Inline()
        for byte in bytes { inline.append(byte) }
        self.init(storage: .inline(inline))
    }

    public init(utf8 text: Swift::String) {
        let utf8 = text.utf8
        guard utf8.count <= 23 else {
            self.init(storage: .heap(utf8.map(Byte.init(bitPattern:))))
            return
        }
        var inline = Inline()
        for unit in utf8 { inline.append(Byte(bitPattern: unit)) }
        self.init(storage: .inline(inline))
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
    public subscript(index: Ordinal) -> Byte {
        guard let offset = Int(exactly: index) else {
            preconditionFailure("The position is past the end of the number's text")
        }
        return byte(at: offset)
    }

    @usableFromInline
    internal func byte(at offset: Int) -> Byte {
        switch storage {
        case .inline(let inline): return inline[offset]
        case .heap(let array): return array[offset]
        }
    }

    public var string: String {
        let count = count
        return String(unsafeUninitializedCapacity: count) { buffer in
            for offset in 0..<count { unsafe buffer[offset] = byte(at: offset).underlying }
            return count
        }
    }
}
