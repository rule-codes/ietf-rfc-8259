internal import Bit_Vector

extension IETF.RFC.`8259`.Pull.Tokens {
    struct Nesting {
        private var head = Bit.Vector.Inline<8>()
        private var tail = Bit.Vector.Dynamic()
    }
}

extension IETF.RFC.`8259`.Pull.Tokens.Nesting {
    mutating func push(isObject: Bool) {
        let bit: Bit = isObject ? .one : .zero
        do throws(Bit.Vector.Inline<8>.Error) {
            try head.append(bit)
        } catch {
            tail.append(bit)
        }
    }

    mutating func popLast() -> Bool? {
        tail.popLast() ?? head.popLast()
    }

    var isEmpty: Bool { head.count == .zero }
}
