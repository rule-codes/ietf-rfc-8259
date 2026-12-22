import IETF_RFC_8259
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
}
