import IETF_RFC_8259
import Testing

enum `IETF.RFC.8259.Number Tests` {}

extension `IETF.RFC.8259.Number Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Number Tests`.Test {

    @Test(arguments: [
        (IETF.RFC.`8259`.Number(7), 7, true),
        (IETF.RFC.`8259`.Number(2.0), 2, true),
        (IETF.RFC.`8259`.Number(2.5), nil, false),
        (IETF.RFC.`8259`.Number(1e300), nil, true),
        (IETF.RFC.`8259`.Number(UInt64.max, original: .init(utf8: "18446744073709551615")), nil, true),
    ])
    func `a number is an Int when it is whole and fits`(_ number: IETF.RFC.`8259`.Number, _ int: Int?, _ whole: Bool) {
        #expect(number.int == int)
        #expect(number.isInteger == whole)
    }
}
