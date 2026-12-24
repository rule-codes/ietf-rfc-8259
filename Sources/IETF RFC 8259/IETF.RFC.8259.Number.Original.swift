public import Byte
import Lexer
public import Ordinal

extension IETF.RFC.`8259`.Number {

    @frozen public struct Original: Hashable {
        @usableFromInline
        internal let storage: Storage

        @usableFromInline
        internal init(storage: Storage) {
            self.storage = storage
        }
    }
}

extension IETF.RFC.`8259`.Number.Original {

    public init?<Bytes: Swift::Collection>(_ bytes: Bytes) where Bytes.Element == Byte {
        let bytes = Swift::Array(bytes)
        guard Self.isNumber(bytes.span) else { return nil }
        self.init(unchecked: bytes.span)
    }

    public init?(utf8 text: Swift::String) {
        let bytes = text.utf8.map(Byte.init(bitPattern:))
        guard Self.isNumber(bytes.span) else { return nil }
        self.init(unchecked: bytes.span)
    }

    public init?(_ bytes: borrowing Swift::Span<Byte>) {
        guard Self.isNumber(bytes) else { return nil }
        self.init(unchecked: bytes)
    }

    private static func isNumber(_ bytes: borrowing Swift::Span<Byte>) -> Bool {
        var scanner = Lexer::Lexer.Scanner(bytes)
        do throws(IETF.RFC.`8259`.Pull.Tokens.Error) {
            try IETF.RFC.`8259`.Pull.Tokens.skipNumber(scanner: &scanner)
        } catch {
            return false
        }
        let rest: Byte? = scanner.peek()
        return rest == nil
    }

    @inlinable
    public init(unchecked bytes: borrowing Swift::Span<Byte>) {
        if bytes.count <= 23 {
            self.init(storage: .inline(Inline(bytes)))
        } else {

            var heap: [Byte] = []
            heap.reserveCapacity(bytes.count)
            for element in bytes.indices { heap.append(bytes[element]) }
            self.init(storage: .heap(heap))
        }
    }

    internal init(unchecked text: Swift::String) {
        let utf8 = text.utf8
        guard utf8.count <= 23 else {
            self.init(storage: .heap(utf8.map(Byte.init(bitPattern:))))
            return
        }
        var inline = Inline()
        for unit in utf8 { inline.append(Byte(bitPattern: unit)) }
        self.init(storage: .inline(inline))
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
            preconditionFailure()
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
