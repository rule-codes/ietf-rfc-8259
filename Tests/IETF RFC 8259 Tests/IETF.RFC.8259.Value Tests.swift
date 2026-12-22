import IETF_RFC_8259
import Ordinal
import Testing

enum `IETF.RFC.8259.Value Tests` {}

extension `IETF.RFC.8259.Value Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Value Tests`.Test {

    @Test
    func `a value is read only as what it is`() {
        let value: IETF.RFC.`8259`.Value = ["on": true, "name": "x", "none": nil, "list": [1.5]]
        #expect(value["on"]?.bool == true)
        #expect(value["on"]?.string == nil)
        #expect(value["name"]?.string == "x")
        #expect(value["name"]?.bool == nil)
        #expect(value["none"]?.isNull == true)
        #expect(value["name"]?.isNull == false)
        #expect(value["list"]?[Ordinal(0)] == 1.5)
        #expect(value["list"]?[Ordinal(1)] == nil)
        #expect(value["missing"] == nil)
    }

    @Test
    func `an absent optional is null`() {
        #expect(IETF.RFC.`8259`.Value.from("x", transform: { .string($0) }) == "x")
        #expect(IETF.RFC.`8259`.Value.from(nil as String?, transform: { .string($0) }) == .null)
    }
}
