import IETF_RFC_8259
import Testing

enum `IETF.RFC.8259.Object Tests` {}

extension `IETF.RFC.8259.Object Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Object Tests`.Test {

    @Test
    func `setting a member adds it, replaces it in its place, and nil removes it`() {
        var object = IETF.RFC.`8259`.Object()
        object["a"] = 1
        object["b"] = 2
        object["a"] = 3
        #expect(object.keys == ["a", "b"])
        #expect(object.values == [3, 2])
        object["a"] = nil
        #expect(object == ["b": 2])
    }

    #if os(macOS) || os(Linux) || os(Windows)
        @Test(.timeLimit(.minutes(1)))
        func `a position past the end stops the program`() async {
            await #expect(processExitsWith: .failure) {
                let object: IETF.RFC.`8259`.Object = ["a": 1]
                print(object[1])
            }
            await #expect(processExitsWith: .failure) {
                let object: IETF.RFC.`8259`.Object = ["a": 1]
                print(object.index(after: .max))
            }
        }
    #endif

    @Test
    func `equal objects have their members in the same order`() {
        let object: IETF.RFC.`8259`.Object = ["a": 1, "b": 2]
        #expect(object != ["b": 2, "a": 1])
        #expect(object != ["a": 1])
        #expect(Set([object, ["a": 1, "b": 2]]).count == 1)
    }
}
