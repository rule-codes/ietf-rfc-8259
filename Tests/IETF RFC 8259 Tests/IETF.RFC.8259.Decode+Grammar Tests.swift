import IETF_RFC_8259
import Testing

private typealias Value = IETF.RFC.`8259`.Value

private func parse(_ text: String) throws(IETF.RFC.`8259`.Error) -> Value {
    try IETF.RFC.`8259`.Decode.parse([Byte](utf8: text))
}

@Suite
struct `IETF.RFC.8259.Decode+Grammar Tests` {

    @Test(
        .tags(
            .`section 2`,
            .`rule JSON-text`,
            .`rule begin-array`,
            .`rule begin-object`,
            .`rule end-array`,
            .`rule end-object`,
            .`rule name-separator`,
            .`rule value-separator`,
            .`rule ws`,
            .`rule object`,
            .`rule member`,
            .`section 9`
        )
    )
    func `tab, line feed and carriage return are whitespace around each token`() throws {
        let spaced = "\t\n\r [\t\n\r {\t\n\r \"a\"\t\n\r :\t\n\r 1\t\n\r }\t\n\r ,\t\n\r null\t\n\r ]\t\n\r "

        #expect(try parse(spaced) == parse(#"[{"a":1},null]"#))
    }

    @Test(.tags(.`rule ws`), arguments: ["\u{0B}1", "1\u{0B}", "[1,\u{0B}2]", "\u{A0}1", "1\u{A0}", "[1,\u{A0}2]"])
    func `line tabulation and no-break space are no whitespace`(text: String) {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try parse(text) }
    }

    @Test(.tags(.`section 9`, .`section 13`))
    func `the object of section 13 reads`() throws {
        let value = try parse(
            """
            {
              "Image": {
                  "Width":  800,
                  "Height": 600,
                  "Title":  "View from 15th Floor",
                  "Thumbnail": {
                      "Url":    "http://www.example.com/image/481989943",
                      "Height": 125,
                      "Width":  100
                  },
                  "Animated" : false,
                  "IDs": [116, 943, 234, 38793]
                }
            }
            """
        )
        let image = try #require(value["Image"])

        #expect(image["Width"] == 800)
        #expect(image["Height"] == 600)
        #expect(image["Title"] == "View from 15th Floor")
        #expect(image["Thumbnail"]?["Url"] == "http://www.example.com/image/481989943")
        #expect(image["Thumbnail"]?["Height"] == 125)
        #expect(image["Thumbnail"]?["Width"] == 100)
        #expect(image["Animated"] == false)
        #expect(image["IDs"] == [116, 943, 234, 38793])
    }

    @Test(.tags(.`section 13`))
    func `the array of section 13 reads`() throws {
        let value = try parse(
            """
            [
              {
                 "precision": "zip",
                 "Latitude":  37.7668,
                 "Longitude": -122.3959,
                 "Address":   "",
                 "City":      "SAN FRANCISCO",
                 "State":     "CA",
                 "Zip":       "94107",
                 "Country":   "US"
              },
              {
                 "precision": "zip",
                 "Latitude":  37.371991,
                 "Longitude": -122.026020,
                 "Address":   "",
                 "City":      "SUNNYVALE",
                 "State":     "CA",
                 "Zip":       "94085",
                 "Country":   "US"
              }
            ]
            """
        )
        let places = try #require(value.array)
        #expect(places.count == 2)
        let first = places[0]
        let second = places[1]

        #expect(first["precision"] == "zip")
        #expect(first["Latitude"]?.number?.double == 37.7668)
        #expect(first["Longitude"]?.number?.double == -122.3959)
        #expect(first["Address"]?.string?.isEmpty == true)
        #expect(first["City"] == "SAN FRANCISCO")
        #expect(second["Latitude"]?.number?.double == 37.371991)
        #expect(second["Longitude"]?.number?.double == -122.026020)
        #expect(second["City"] == "SUNNYVALE")
        #expect(second["State"] == "CA")
        #expect(second["Zip"] == "94085")
        #expect(second["Country"] == "US")
    }

    @Test(.tags(.`section 1`, .`section 2`, .`section 13`))
    func `the three small texts of section 13 read`() throws {
        #expect(try parse(#""Hello world!""#) == "Hello world!")
        #expect(try parse("42") == 42)
        #expect(try parse("true") == true)
    }

    @Test(.tags(.`rule frac`, .`rule decimal-point`, .`rule exp`, .`rule e`, .`rule plus`))
    func `a zero before the fraction and a zero in the exponent are no leading zeros`() throws {
        #expect(try parse("0.001").number?.double == 0.001)
        #expect(try parse("1E01").number?.double == 10)
    }

    @Test(.tags(.`section 3`, .`rule value`), arguments: ["NaN", "Infinity", "-Infinity", "[NaN]", "[Infinity]", "[-Infinity]"])
    func `not-a-number and the infinities are refused`(text: String) {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try parse(text) }
    }

    @Test(
        .tags(.`section 7`, .`rule string`, .`rule char`, .`rule escape`),
        arguments: [
            (#""\"""#, "\u{22}"),
            (#""\\""#, "\u{5C}"),
            (#""\/""#, "\u{2F}"),
            (#""\b""#, "\u{08}"),
            (#""\f""#, "\u{0C}"),
            (#""\n""#, "\u{0A}"),
            (#""\r""#, "\u{0D}"),
            (#""\t""#, "\u{09}"),
        ]
    )
    func `each two-character escape has its value`(text: String, expected: String) throws {
        #expect(try parse(text).string?.utf8.elementsEqual(expected.utf8) == true)
    }

    @Test(
        .tags(.`section 7`, .`rule string`, .`rule char`, .`rule escape`, .`section 8.2`),
        arguments: [
            (#""\u005C""#, "\u{5C}"),
            (#""\u005c""#, "\u{5C}"),
            (#""\u00e9""#, "\u{E9}"),
            (#""\uD834\uDD1E""#, "\u{1D11E}"),
            (#""\ud834\udd1e""#, "\u{1D11E}"),
        ]
    )
    func `a hexadecimal escape has its value in either case`(text: String, expected: String) throws {
        #expect(try parse(text).string?.utf8.elementsEqual(expected.utf8) == true)
    }

    @Test(.tags(.`rule quotation-mark`, .`rule unescaped`), arguments: ["\u{7F}", "\u{2028}", "\u{2029}"])
    func `delete and the line and paragraph separators stand unescaped`(scalar: String) throws {
        let value = try parse("\"\(scalar)\"")

        #expect(value.string?.utf8.elementsEqual(scalar.utf8) == true)
    }

    @Test(.tags(.`section 8.1`))
    func `a byte order mark before the text is refused`() {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try parse("\u{FEFF}{}") }
    }

    @Test(.tags(.`section 8.2`, .`section 9`), arguments: [#""\uDEAD""#, #""\uD834""#, #""\uD834\u0041""#, #""\uDD1E\uD834""#])
    func `an unpaired surrogate is refused`(text: String) {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try parse(text) }
    }

    @Test(.tags(.`section 7`, .`rule string`, .`rule char`, .`rule escape`, .`rule quotation-mark`, .`rule unescaped`))
    func `every control character is refused as itself and read when it is escaped`() throws {
        for code in UInt8(0x00)...0x1F {
            let scalar = Character(Unicode.Scalar(code))
            #expect(throws: IETF.RFC.`8259`.Error.self) { try parse("\"\(scalar)\"") }
            let digits = String(code, radix: 16)
            let escaped = "\"\\u" + String(repeating: "0", count: 4 - digits.utf8.count) + digits + "\""
            #expect(try parse(escaped).string?.utf8.elementsEqual([code]) == true)
        }
    }

    @Test(.tags(.`rule quotation-mark`, .`rule unescaped`))
    func `every other ASCII character but the quotation mark and the reverse solidus stands unescaped`() throws {
        for code in UInt8(0x20)...0x7F where code != 0x22 && code != 0x5C {
            #expect(try parse("\"\(Character(Unicode.Scalar(code)))\"").string?.utf8.elementsEqual([code]) == true)
        }
        for text in [#"""""#, #""\""#] {
            #expect(throws: IETF.RFC.`8259`.Error.self) { try parse(text) }
        }
    }

    @Test(.tags(.`section 6`, .`section 9`))
    func `the numbers that section 6 names read exactly, to the nearest double, or not at all`() throws {
        #expect(try parse("9007199254740991").number?.int64 == 9_007_199_254_740_991)
        #expect(try parse("-9007199254740991").number?.int64 == -9_007_199_254_740_991)
        let long = try #require(try parse("3.141592653589793238462643383279").number)
        #expect(long.double == 3.141592653589793)
        #expect(long.description == "3.141592653589793238462643383279")
        #expect(throws: IETF.RFC.`8259`.Error.self) { try parse("1E400") }
    }

    @Test(.tags(.`section 3`, .`rule value`, .`rule false`, .`rule null`, .`rule true`), arguments: ["False", "TRUE", "Null", "nil", "undefined", "tru", "nulll", "'a'", "a"])
    func `no other name is a literal`(text: String) {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try parse(text) }
    }

    @Test(
        .tags(
            .`rule begin-array`,
            .`rule begin-object`,
            .`rule end-array`,
            .`rule end-object`,
            .`rule name-separator`,
            .`rule value-separator`,
            .`section 4`,
            .`rule object`,
            .`rule member`,
            .`section 5`,
            .`rule array`
        ),
        arguments: [
            "[", "]", "[1", "[1,", "[1,]", "[,1]", "[1 2]", "[1;2]", "{", "}", #"{"a""#, #"{"a":"#, #"{"a":1"#, #"{"a":1,}"#, #"{"a" 1}"#, #"{"a":}"#, "{1:1}", "{a:1}", "[1}",
            #"{"a":1]"#,
        ]
    )
    func `an array or object that the grammar does not make is refused`(text: String) {
        #expect(throws: IETF.RFC.`8259`.Error.self) { try parse(text) }
    }
}
