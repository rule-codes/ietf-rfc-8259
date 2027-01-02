internal import ASCII_Grammar
internal import Byte

extension Swift.Double {
    package init?(json number: Swift.String) {
        var number = number
        number.makeContiguousUTF8()
        do throws(ASCII.Decimal.Float.Error) {
            self = try number.utf8Span.span.bytes { (bytes: borrowing Swift.Span<Byte>) throws(ASCII.Decimal.Float.Error) in
                try ASCII.Decimal.Float.parse(bytes)
            }
        } catch {
            return nil
        }
    }
}
