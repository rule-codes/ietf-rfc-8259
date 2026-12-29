import Byte
import Foundation
import IETF_RFC_8259
import Lexer
import Testing

@Suite struct `IETF.RFC.8259.Decode+JSONTestSuite Tests` {
    static let differing: [String: String] = [:]

    static let read: [String: [String]] = [
        "the number fits a Double once rounded, and its digits are kept": [
            "i_number_double_huge_neg_exp.json",
            "i_number_real_underflow.json",
            "i_number_too_big_neg_int.json",
            "i_number_too_big_pos_int.json",
            "i_number_very_big_negative_int.json",
        ],
        "500 nested arrays are inside the limit of 512": [
            "i_structure_500_nested_arrays.json"
        ],
    ]

    static let refused: [String: [String]] = [
        "the number is too large for a Double": [
            "i_number_huge_exp.json",
            "i_number_neg_int_huge_exp.json",
            "i_number_pos_double_huge_exp.json",
            "i_number_real_neg_overflow.json",
            "i_number_real_pos_overflow.json",
        ],
        "the string has an unpaired surrogate escape": [
            "i_object_key_lone_2nd_surrogate.json",
            "i_string_1st_surrogate_but_2nd_missing.json",
            "i_string_1st_valid_surrogate_2nd_invalid.json",
            "i_string_incomplete_surrogate_and_escape_valid.json",
            "i_string_incomplete_surrogate_pair.json",
            "i_string_incomplete_surrogates_escape_valid.json",
            "i_string_invalid_lonely_surrogate.json",
            "i_string_invalid_surrogate.json",
            "i_string_inverted_surrogates_U+1D11E.json",
            "i_string_lone_second_surrogate.json",
        ],
        "the string is not UTF-8": [
            "i_string_UTF-8_invalid_sequence.json",
            "i_string_UTF8_surrogate_U+D800.json",
            "i_string_invalid_utf-8.json",
            "i_string_iso_latin_1.json",
            "i_string_lone_utf8_continuation_byte.json",
            "i_string_not_in_unicode_range.json",
            "i_string_overlong_sequence_2_bytes.json",
            "i_string_overlong_sequence_6_bytes.json",
            "i_string_overlong_sequence_6_bytes_null.json",
            "i_string_truncated-utf-8.json",
        ],
        "the text is UTF-16, and only UTF-8 is read": [
            "i_string_UTF-16LE_with_BOM.json",
            "i_string_utf16BE_no_BOM.json",
            "i_string_utf16LE_no_BOM.json",
        ],
        "the text starts with a byte order mark": [
            "i_structure_UTF-8_BOM_empty_object.json"
        ],
    ]

    static var folder: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Fixtures/JSONTestSuite/test_parsing")
    }

    static func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    static func bytes(of name: String) throws -> [Byte] {
        try Data(contentsOf: folder.appendingPathComponent(name)).map { Byte(bitPattern: $0) }
    }

    static func parses(_ bytes: [Byte]) -> Bool {
        do throws(IETF.RFC.`8259`.Error) {
            _ = try IETF.RFC.`8259`.Decode.parse(bytes)
            return true
        } catch {
            return false
        }
    }

    static func skips(_ bytes: borrowing Swift.Span<Byte>) -> Bool {
        var scanner = Lexer.Scanner(bytes)
        var depth: Cardinal = 0
        do throws(IETF.RFC.`8259`.Error) {
            try IETF.RFC.`8259`.Pull.Tokens.skip(value: &scanner, depth: &depth, limit: 512)
        } catch {
            return false
        }
        IETF.RFC.`8259`.Pull.Tokens.skip(whitespace: &scanner)
        return scanner.isAtEnd
    }

    @Test func `the collection holds the cases it held when it was taken`() throws {
        let kinds = Dictionary(grouping: try Self.names()) { String($0.prefix(2)) }.mapValues(\.count)
        #expect(kinds == ["y_": 95, "n_": 188, "i_": 35])
    }

    @Test func `every y_ file is read and every n_ file is refused, except those listed`() throws {
        var differing: Set<String> = []
        for name in try Self.names() where !name.hasPrefix("i_") {
            if Self.parses(try Self.bytes(of: name)) != name.hasPrefix("y_") { differing.insert(name) }
        }
        #expect(differing == Set(Self.differing.keys))
    }

    @Test func `each i_ file is read or refused as listed`() throws {
        var read: Set<String> = []
        var refused: Set<String> = []
        for name in try Self.names() where name.hasPrefix("i_") {
            if Self.parses(try Self.bytes(of: name)) { read.insert(name) } else { refused.insert(name) }
        }
        #expect(read == Set(Self.read.values.joined()))
        #expect(refused == Set(Self.refused.values.joined()))
    }

    @Test func `a value that is passed over is refused where a value that is read is`() throws {
        var apart: [String] = []
        for name in try Self.names() {
            let bytes = try Self.bytes(of: name)
            if Self.skips(bytes.span) != Self.parses(bytes) { apart.append(name) }
        }
        #expect(apart == [])
    }
}
