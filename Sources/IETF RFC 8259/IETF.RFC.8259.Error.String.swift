public import ASCII
public import Byte

extension IETF.RFC.`8259`.Error {

    @frozen public enum String: Sendable, Hashable {

        case invalidEscape(ASCII.Code)

        case invalidEscapeOctet(Byte)

        case invalidUnicodeEscape

        case unterminated

        case controlCharacter(ASCII.Code)
    }
}

extension IETF.RFC.`8259`.Error.String: CustomStringConvertible {
    public var description: Swift::String {
        switch self {
        case .invalidEscape(let code):
            return "invalid escape sequence '\\\\' + 0x\(Swift::String(code.underlying, radix: 16))"

        case .invalidEscapeOctet(let byte):
            return "invalid escape sequence '\\\\' + 0x\(Swift::String(byte.bitPattern, radix: 16))"

        case .invalidUnicodeEscape:
            return "invalid \\uXXXX escape sequence"

        case .unterminated:
            return "unterminated string"

        case .controlCharacter(let code):
            return "unescaped control character 0x\(Swift::String(code.underlying, radix: 16))"
        }
    }
}
