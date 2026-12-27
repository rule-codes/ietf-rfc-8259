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
    func `a value that is no array or number gives neither`() {
        let value: IETF.RFC.`8259`.Value = "x"
        #expect(value.number == nil)
        #expect(value.array == nil)
        #expect(value.object == nil)
        #expect(value[Ordinal(0)] == nil)
    }

    @Test
    func `values of different kinds differ, and equal ones are one in a set`() {
        let values: [IETF.RFC.`8259`.Value] = [nil, true, false, 1, "1", [1], ["a": 1], [], [:]]
        #expect(Set(values + values).count == values.count)
        #expect(values.allSatisfy { value in values.count(where: { $0 == value }) == 1 })
    }

    @Test
    func `a value is described as JSON text`() {
        let value: IETF.RFC.`8259`.Value = ["a": [nil, true, false, 1.5, "b"], "c": [:]]
        #expect(value.description == #"{"a": [null, true, false, 1.5, "b"], "c": {}}"#)
    }

    @Test
    func `an absent optional is null`() {
        #expect(IETF.RFC.`8259`.Value.from("x", transform: { .string($0) }) == "x")
        #expect(IETF.RFC.`8259`.Value.from(nil as String?, transform: { .string($0) }) == .null)
    }
}
