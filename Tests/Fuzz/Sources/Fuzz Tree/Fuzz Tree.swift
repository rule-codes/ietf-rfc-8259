import Byte
import Foundation
import IETF_RFC_8259

@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    var bytes: [Byte] = []
    bytes.reserveCapacity(size)
    for index in 0..<size {
        // SAFETY: libFuzzer gives `size` bytes at `data`, alive for this call.
        if let byte = unsafe data?[index] { bytes.append(Byte(bitPattern: byte)) }
    }

    let tree = read(bytes)
    precondition(members(of: bytes) == tree.map { $0.object }, "the members are not those of the tree")
    guard let tree else { return 0 }

    check(tree)
    for options in [
        IETF.RFC.`8259`.Encode.Options(),
        IETF.RFC.`8259`.Encode.Options(prettyPrint: true),
        IETF.RFC.`8259`.Encode.Options(escapeSlashes: true, escapeNonASCII: true),
    ] {
        precondition(read(written(tree, options)) == tree, "the written text reads otherwise")
    }
    let ordered = IETF.RFC.`8259`.Encode.Options(sortKeys: true)
    let text = written(tree, ordered)
    guard let again = read(text) else { preconditionFailure("the text in order of names is refused") }
    precondition(written(again, ordered) == text, "the order of names is not settled")
    return 0
}

private func read(_ bytes: [Byte]) -> IETF.RFC.`8259`.Value? {
    do throws(IETF.RFC.`8259`.Error) { return try IETF.RFC.`8259`.Decode.parse(bytes) } catch { return nil }
}

private func members(of bytes: [Byte]) -> IETF.RFC.`8259`.Object?? {
    var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []
    do throws(IETF.RFC.`8259`.Error) {
        let isObject = try IETF.RFC.`8259`.Decode.members(bytes.span) { members.append((key: $0, value: $1)) }
        return .some(isObject ? IETF.RFC.`8259`.Object(members) : nil)
    } catch {
        return nil
    }
}

private func written(_ value: IETF.RFC.`8259`.Value, _ options: IETF.RFC.`8259`.Encode.Options) -> [Byte] {
    IETF.RFC.`8259`.Encode.encode(value, options: options).map(Byte.init(bitPattern:))
}

private func check(_ value: IETF.RFC.`8259`.Value) {
    switch value {
    case .null, .bool, .string: break

    case .number(let number):
        let text = number.original.string
        let value = unsafe strtod(text, nil)
        precondition(number.double.bitPattern == value.bitPattern, "a number has another value as a Double")
        if let exact = Int64(text) { precondition(number.int64 == exact, "a number has another value as an Int64") }
        if let exact = UInt64(text) { precondition(number.uint64 == exact, "a number has another value as a UInt64") }
        if number.int64 != nil || number.uint64 != nil { precondition(number.isInteger, "a whole number is not whole") }

    case .array(let array): for element in array { check(element) }
    case .object(let object): for member in object { check(member.value) }
    }
}
