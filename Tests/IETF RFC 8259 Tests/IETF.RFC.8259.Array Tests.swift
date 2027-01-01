import IETF_RFC_8259
import Standard_Library_Extensions_Test_Support
import Testing

enum `IETF.RFC.8259.Array Tests` {}

extension `IETF.RFC.8259.Array Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Array Tests`.Test {

    @Test
    func `elements are added, replaced and read from the end`() {
        var array = IETF.RFC.`8259`.Array()
        array.append(contentsOf: [1, 2, 3])
        array[0] = "a"
        #expect(array == ["a", 2, 3])
        #expect(array.last == 3)
        #expect(array.description == #"["a", 2, 3]"#)
    }

    @Test
    func `equal arrays are one member of a set, in whatever way they were made`() {
        var appended = IETF.RFC.`8259`.Array()
        appended.append(contentsOf: [1, [2]])
        let literal: IETF.RFC.`8259`.Array = [1, [2]]
        #expect(Swift::Set([appended, literal]).count == 1)
        #expect(!Swift::Set([literal]).contains([[2], 1]))
    }

    #if os(macOS) || os(Linux) || os(Windows)
        @Test(.hang)
        func `a position past the end stops the program`() async {
            await #expect(processExitsWith: .failure) {
                let array: IETF.RFC.`8259`.Array = [1, 2]
                print(array[2])
            }
            await #expect(processExitsWith: .failure) {
                var array: IETF.RFC.`8259`.Array = [1, 2]
                array[2] = 3
            }
            await #expect(processExitsWith: .failure) {
                var array: IETF.RFC.`8259`.Array = [1, 2]
                array.replaceSubrange(2..<3, with: [])
            }
        }
    #endif

    #if os(macOS) || os(Linux) || os(Windows)
        @Test(.hang)
        func `no position follows the largest or stands before the smallest Int`() async {
            await #expect(processExitsWith: .failure) {
                let array: IETF.RFC.`8259`.Array = []
                print(array.index(after: .max))
            }
            await #expect(processExitsWith: .failure) {
                let array: IETF.RFC.`8259`.Array = []
                print(array.index(before: .min))
            }
        }
    #endif
}
