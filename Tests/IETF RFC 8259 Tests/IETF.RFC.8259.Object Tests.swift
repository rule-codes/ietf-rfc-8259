import IETF_RFC_8259
import Standard_Library_Extensions_Test_Support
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
        @Test(.hang)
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

extension `IETF.RFC.8259.Object Tests`.Test {

    private struct Refused: Swift.Error {}

    @Test
    func `a string member is read, an absent or null one is nil, and another kind is refused`() throws {
        let object: IETF.RFC.`8259`.Object = ["a": "x", "b": .null, "c": 1]
        #expect(try object.string("a", refusing: Refused()) == "x")
        #expect(try object.string("b", refusing: Refused()) == nil)
        #expect(try object.string("d", refusing: Refused()) == nil)
        #expect(throws: Refused.self) { try object.string("c", refusing: Refused()) }
    }
}
