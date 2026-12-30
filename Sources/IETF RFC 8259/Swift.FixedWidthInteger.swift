extension Swift.FixedWidthInteger {

    @inlinable
    public init?(exactly number: IETF.RFC.`8259`.Number) {
        switch number.parsed {
        case .integer(let value):
            self.init(exactly: value)

        case .unsigned(let value):
            self.init(exactly: value)

        case .float:
            self.init(digits: number.original)
        }
    }

    @usableFromInline
    internal init?(digits original: IETF.RFC.`8259`.Number.Original) {
        let digits = IETF.RFC.`8259`.Number.Original.Digits(original)
        guard digits.isWhole else { return nil }
        let isNegative = original.byte(at: 0).underlying == UInt8(ascii: "-")
        var value: Self = 0
        for offset in 0..<digits.end {
            let byte = original.byte(at: offset).underlying
            guard byte >= UInt8(ascii: "0") else { continue }
            let digit = Self(truncatingIfNeeded: byte - UInt8(ascii: "0"))
            let scaled = value.multipliedReportingOverflow(by: 10)
            let sum =
                isNegative
                ? scaled.partialValue.subtractingReportingOverflow(digit) : scaled.partialValue.addingReportingOverflow(digit)
            guard !scaled.overflow, !sum.overflow else { return nil }
            value = sum.partialValue
        }
        var power = digits.power
        while power > 0 {
            let scaled = value.multipliedReportingOverflow(by: 10)
            guard !scaled.overflow else { return nil }
            value = scaled.partialValue
            power -= 1
        }
        self = value
    }
}
