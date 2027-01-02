# ietf-rfc-8259

An independent implementation of IETF RFC 8259. Not affiliated with, endorsed by or certified by the IETF.

Use this package when you need JSON values as Swift data, want to read or write JSON text, or need a low-level tokenizer that checks JSON text against the RFC 8259 grammar as it scans.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main")`
- `.product(name: "IETF RFC 8259", package: "ietf-rfc-8259")`
- `.product(name: "IETF RFC 8259 Foundation Integration", package: "ietf-rfc-8259")`
- `.product(name: "IETF RFC 8259 YAML", package: "ietf-rfc-8259")`, which needs `traits: ["YAML"]` on the `.package` line

## Products

- `IETF RFC 8259` (library)
- `IETF RFC 8259 Foundation Integration` (library), which reads `Data` in UTF-8, UTF-16 or UTF-32 as a JSON value and gives the objects `JSONSerialization` makes of the same text, or reads a text that is an array or an object straight into them. Where Foundation is not Apple's, `Value.foundation(text:options:)` gives what `JSONSerialization.jsonObject(with:options:)` gives, its errors included
- `IETF RFC 8259 YAML` (library), which reads one YAML 1.2 document as a JSON value: `IETF.RFC.8259.Value(yaml:)`. It refuses what a JSON value cannot hold without loss

## Traits

- `YAML`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_8259

- `IETF.RFC.8259` (enum)
- `IETF.RFC.8259.Array` (struct)
- `IETF.RFC.8259.Array.Element` (typealias)
- `IETF.RFC.8259.Array.Index` (typealias)
- `IETF.RFC.8259.Decode` (enum)
- `IETF.RFC.8259.Encode` (enum)
- `IETF.RFC.8259.Encode.Encoder` (struct)
- `IETF.RFC.8259.Encode.Error` (enum)
- `IETF.RFC.8259.Encode.Options` (struct)
- `IETF.RFC.8259.Encode.Options.Indent` (struct)
- `IETF.RFC.8259.Error` (enum)
- `IETF.RFC.8259.Error.Expected` (enum)
- `IETF.RFC.8259.Error.Number` (enum)
- `IETF.RFC.8259.Error.String` (enum)
- `IETF.RFC.8259.Number` (struct)
- `IETF.RFC.8259.Number.Original` (struct)
- `IETF.RFC.8259.Number.Parsed` (enum)
- `IETF.RFC.8259.Object` (struct)
- `IETF.RFC.8259.Object.Element` (typealias)
- `IETF.RFC.8259.Object.Index` (typealias)
- `IETF.RFC.8259.Object.Iterator` (struct)
- `IETF.RFC.8259.Position` (typealias)
- `IETF.RFC.8259.Pull` (enum)
- `IETF.RFC.8259.Pull.Tokens` (enum)
- `IETF.RFC.8259.Pull.Tokens.Error` (typealias)
- `IETF.RFC.8259.Pull.Tokens.Kind` (typealias)
- `IETF.RFC.8259.Pull.Tokens.Scratch` (typealias)
- `IETF.RFC.8259.Token` (enum)
- `IETF.RFC.8259.Token.Kind` (enum)
- `IETF.RFC.8259.Value` (enum)

## Left out

### Writing

The writer makes JSON text only (RFC 8259 section 10). These are left out:

- `NaN` and the infinities: section 6 does not permit them, so `Number(_: Double)` returns `nil` and `Number.Original` takes only text in the grammar of section 6. `Value(floatLiteral:)` of such a value is `null`, because a literal cannot fail.
- Indentation with anything but space, tab, line feed and carriage return (section 2): `Encode.Options.Indent` holds nothing else.
- A nesting limit on `Encode.encode`: every value is written. `Encode.Encoder` refuses a value nested past its `maxDepth` (512) with a typed error.
- A check in `Number(unchecked:original:)` and `Number.Original(unchecked:)`: they are for a reader that has checked the text.

Past `UInt64`, an integer keeps its exact digits and its value is the nearest `Double`.

### Reading

`Decode.parse` reads a JSON text of any value in UTF-8. It sets these limits, which RFC 8259 allows:

- Nesting deeper than 512 is refused.
- A number too large for a `Double`, such as `1E400`, is refused.
- A string with an unpaired surrogate, such as `"\uDEAD"`, is refused.
- A byte order mark at the start of the text is refused (section 8.1 allows ignoring it or refusing it).

`Pull.Tokens.skip` passes over one value without building it, and refuses what `Decode.parse` refuses in that value, under the same limits. It does not recurse.

These are left out:

- The media type `application/json` of section 11: [ietf-rfc-2045](https://github.com/rule-codes/ietf-rfc-2045) has it as `ContentType.applicationJSON`.
- The advice of section 12 against `eval()`: code cannot carry it out.
- The rule of older specifications that a text is an object or an array.
- On Apple platforms, what `JSONSerialization` gives for a text where it chooses or refuses: its Foundation is closed source and reads such texts otherwise.
- Encodings other than UTF-8 in `Decode.parse`; `IETF RFC 8259 Foundation Integration` reads UTF-16 and UTF-32, as Foundation does.
- `Codable` and streaming: [json](https://github.com/rule-codes/json) has them.
