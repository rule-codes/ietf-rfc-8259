extension IETF.RFC.`8259`.Object {
    @frozen public struct Iterator: Swift::IteratorProtocol {
        @usableFromInline
        internal var base: IndexingIterator<[(key: String, value: IETF.RFC.`8259`.Value)]>

        @usableFromInline
        internal init(_ storage: [(key: String, value: IETF.RFC.`8259`.Value)]) {
            self.base = storage.makeIterator()
        }
    }
}

extension IETF.RFC.`8259`.Object.Iterator {
    @inlinable
    public mutating func next() -> (key: String, value: IETF.RFC.`8259`.Value)? {
        base.next()
    }
}
