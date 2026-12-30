internal import ASCII_Grammar
internal import Byte

extension Swift.Double {
    package init?(json number: Swift.String) {
        let bytes = [Byte](utf8: number)
        do throws(ASCII.Decimal.Float.Error) { self = try ASCII.Decimal.Float.parse(bytes.span) } catch { return nil }
    }
}
