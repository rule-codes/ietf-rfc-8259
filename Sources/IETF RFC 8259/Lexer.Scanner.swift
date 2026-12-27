public import Byte

extension Lexer.Scanner {

    @inlinable
    package func upcoming() -> ASCII.Code? {
        guard let byte: Byte = peek() else { return nil }
        do throws(ASCII.Code.Error) {
            return try ASCII.Code(byte)
        } catch {
            return nil
        }
    }
}
