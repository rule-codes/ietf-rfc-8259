import Byte
import Testing

@testable import IETF_RFC_8259

@Suite struct `IETF.RFC.8259.Encode.Bytes Tests` {

    typealias Bytes = IETF.RFC.`8259`.Encode.Bytes<[Byte]>

    static func bytes(_ text: String) -> Bytes {
        var bytes = Bytes()
        bytes.append(contentsOf: text.utf8)
        return bytes
    }

    static let value: IETF.RFC.`8259`.Value = ["b": [1, true, nil, -2.5], "a": "x\n\u{E9}/", "c": [:]]

    @Test(arguments: [false, true])
    func `a value written as Byte has the octets of the one written as UInt8`(_ pretty: Bool) {
        let options = IETF.RFC.`8259`.Encode.Options(prettyPrint: pretty, sortKeys: pretty)
        let units: [UInt8] = IETF.RFC.`8259`.Encode.encode(Self.value, options: options)
        let bytes: [Byte] = IETF.RFC.`8259`.Encode.encode(Self.value, options: options)
        #expect(bytes == [Byte](bitPatterns: units))
    }

    @Test
    func `what a buffer of Byte holds stays before what is written into it`() {
        let head = [Byte](bitPatterns: ">".utf8)
        let written: [Byte] = IETF.RFC.`8259`.Encode.encode(Self.value)

        var array = head
        IETF.RFC.`8259`.Encode.encode(Self.value, into: &array)
        #expect(array == head + written)

        var slice = (head + head)[1...]
        IETF.RFC.`8259`.Encode.encode(Self.value, into: &slice)
        #expect(Array(slice) == head + written)
    }

    @Test
    func `without a type the octets are UInt8 until the encoder itself writes Byte`() {
        let octets = IETF.RFC.`8259`.Encode.encode(Self.value)
        #expect(type(of: octets) == [UInt8].self)
    }

    @Test
    func `the bytes are a collection that is read, extended and replaced in part`() {
        var bytes = Self.bytes("abc")
        bytes.append(UInt8(ascii: "d"))
        #expect(bytes[bytes.startIndex] == UInt8(ascii: "a"))
        #expect(bytes[bytes.index(after: 2)] == UInt8(ascii: "d"))
        #expect(bytes.endIndex == 4)
        bytes.replaceSubrange(1..<4, with: "z".utf8)
        #expect(Array(bytes) == Array("az".utf8))
    }

    #if os(macOS) || os(Linux) || os(Windows)
        @Test
        func `a place past the end cannot be read, passed or replaced`() async {
            #expect(Self.bytes("ab")[1] == UInt8(ascii: "b"))
            await #expect(processExitsWith: .failure) {
                print(`IETF.RFC.8259.Encode.Bytes Tests`.bytes("ab")[2])
            }
            await #expect(processExitsWith: .failure) {
                var bytes = `IETF.RFC.8259.Encode.Bytes Tests`.bytes("ab")
                bytes.replaceSubrange(2..<3, with: "z".utf8)
                print(bytes.endIndex)
            }
            await #expect(processExitsWith: .failure) {
                print(`IETF.RFC.8259.Encode.Bytes Tests`.bytes("ab").index(after: .max))
            }
        }
    #endif
}
