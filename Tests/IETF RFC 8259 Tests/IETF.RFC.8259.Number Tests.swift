import Byte
import IETF_RFC_8259
import Testing

enum `IETF.RFC.8259.Number Tests` {}

extension `IETF.RFC.8259.Number Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Number Tests`.Test {

    @Test(arguments: [
        (IETF.RFC.`8259`.Number(7), 7, true),
        (IETF.RFC.`8259`.Number(2.0)!, 2, true),
        (IETF.RFC.`8259`.Number(2.5)!, nil, false),
        (IETF.RFC.`8259`.Number(1e300)!, nil, true),
        (IETF.RFC.`8259`.Number(UInt64.max), nil, true),
    ])
    func `a number is an Int when it is whole and fits`(_ number: IETF.RFC.`8259`.Number, _ int: Int?, _ whole: Bool) {
        #expect(number.int == int)
        #expect(number.isInteger == whole)
    }
}

extension `IETF.RFC.8259.Number Tests`.Test {

    @Test
    func `a number is read in the form it was parsed as`() throws {
        let signed = IETF.RFC.`8259`.Number(-7)
        let unsigned = IETF.RFC.`8259`.Number(UInt64.max)
        let floating = try #require(IETF.RFC.`8259`.Number(2.5))
        #expect([signed.int64, unsigned.int64, floating.int64] == [-7, nil, nil])
        #expect([signed.uint64, unsigned.uint64, floating.uint64] == [nil, .max, nil])
        #expect([signed.double, unsigned.double, floating.double] == [-7, 18_446_744_073_709_551_616, 2.5])
        #expect(IETF.RFC.`8259`.Number(unchecked: .unsigned(7), original: signed.original).int == 7)
        #expect([signed.isFloatingPoint, unsigned.isFloatingPoint, floating.isFloatingPoint] == [false, false, true])
    }

    @Test(
        arguments: [
            ("1.0", 1, true), ("1e2", 100, true), ("-1.50E+1", -15, true), ("1200e-2", 12, true), ("0.0e-9", 0, true), ("-0", 0, true),
            ("9223372036854775807.0", .max, true), ("9223372036854775808.0", nil, true), ("9007199254740992.5", nil, false),
            ("1e-400", nil, false), ("1e300", nil, true), ("1e-99999999999999999999", nil, false),
        ] as [(String, Int64?, Bool)]
    )
    func `a whole number is an integer however it is written, and never rounded`(_ text: String, _ value: Int64?, _ whole: Bool) throws {
        let original = try #require(IETF.RFC.`8259`.Number.Original(utf8: text))
        let number = try #require(IETF.RFC.`8259`.Number(original))
        #expect(number.int64 == value)
        #expect(Int64(exactly: number) == value)
        #expect(number.isInteger == whole)
    }

    @Test(arguments: ["-0", "-0.0", "-0e1"])
    func `a negative zero keeps its sign as a Double`(_ text: String) throws {
        let value = try IETF.RFC.`8259`.Decode.parse([Byte](utf8: text))
        let number = try #require(value.number)
        #expect(number.double.bitPattern == (-0.0).bitPattern)
        #expect(number.int == 0)
    }

    @Test(.tags(.`section 6`, .`section 10`), arguments: [Double.nan, .infinity, -.infinity])
    func `a Double that is not finite is no number`(_ value: Double) {
        #expect(IETF.RFC.`8259`.Number(value) == nil)
        #expect(IETF.RFC.`8259`.Value(floatLiteral: value) == .null)
    }

    @Test
    func `an integer keeps its digits past Int64 and past UInt64`() {
        #expect(IETF.RFC.`8259`.Number(UInt64.max).uint64 == .max)
        #expect(IETF.RFC.`8259`.Number(UInt64.max).description == "18446744073709551615")
        let wide = IETF.RFC.`8259`.Number(UInt128.max)
        #expect(wide.description == "340282366920938463463374607431768211455")
        #expect(wide.isFloatingPoint)
        #expect(IETF.RFC.`8259`.Number(Int128.min).description == "-170141183460469231731687303715884105728")
    }

    @Test(.tags(.`section 6`, .`rule number`, .`rule int`, .`rule zero`, .`rule digit1-9`, .`rule minus`, .`rule frac`, .`rule decimal-point`, .`rule exp`, .`rule e`, .`rule plus`))
    func `a number made from text is the number a reader makes`() throws {
        for text in ["0", "-0", "7", "18446744073709551615", "99999999999999999999", "1.5", "1e3"] {
            let original = try #require(IETF.RFC.`8259`.Number.Original(utf8: text))
            let made = try #require(IETF.RFC.`8259`.Number(original))
            #expect(try IETF.RFC.`8259`.Decode.parse([Byte](utf8: text)) == .number(made))
        }
        #expect(IETF.RFC.`8259`.Number(try #require(IETF.RFC.`8259`.Number.Original(utf8: "1e400"))) == nil)
    }
}

extension `IETF.RFC.8259.Number Tests`.Test {

    @Test
    func `a long number the standard library stops on is read`() throws {
        let text = "94999388888888888888888888888888388056994880.84880349992399"
        let bits: UInt64 = 0x4911_0A28_731F_D6F4
        let original = try #require(IETF.RFC.`8259`.Number.Original(utf8: text))
        let number = try #require(IETF.RFC.`8259`.Number(original))
        #expect(number.double.bitPattern == bits)
        #expect(try IETF.RFC.`8259`.Decode.parse([Byte](utf8: text)) == .number(number))
    }
}
