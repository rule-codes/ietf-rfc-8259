public import Byte

extension IETF.RFC.`8259`.Encode {

    @usableFromInline
    struct Bytes<Buffer: Swift.RangeReplaceableCollection> where Buffer.Element == Byte {
        @usableFromInline var storage: Buffer

        @inlinable
        init(_ storage: Buffer) {
            self.storage = storage
        }
    }
}

extension IETF.RFC.`8259`.Encode.Bytes: Swift.RangeReplaceableCollection {

    @inlinable
    init() {
        self.init(Buffer())
    }

    @inlinable var startIndex: Buffer.Index { storage.startIndex }

    @inlinable var endIndex: Buffer.Index { storage.endIndex }

    @inlinable
    subscript(position: Buffer.Index) -> UInt8 { storage[position].bitPattern }

    @inlinable
    func index(after position: Buffer.Index) -> Buffer.Index { storage.index(after: position) }

    @inlinable
    mutating func replaceSubrange<Replacement: Swift.Collection<UInt8>>(
        _ subrange: Range<Buffer.Index>,
        with replacement: Replacement
    ) {
        storage.replaceSubrange(subrange, with: replacement.lazy.map(Byte.init(bitPattern:)))
    }

    @inlinable
    mutating func append(_ unit: UInt8) {
        storage.append(Byte(bitPattern: unit))
    }

    @inlinable
    mutating func append<Units: Swift.Sequence<UInt8>>(contentsOf units: Units) {
        storage.append(contentsOf: units.lazy.map(Byte.init(bitPattern:)))
    }
}
