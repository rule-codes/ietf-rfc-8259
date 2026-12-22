import IETF_RFC_8259
import Testing

enum `IETF.RFC.8259.Token Tests` {}

extension `IETF.RFC.8259.Token Tests` {
    @Suite struct Test {}
}

extension `IETF.RFC.8259.Token Tests`.Test {

    @Test
    func `each token is of its kind`() {
        let tokens: [IETF.RFC.`8259`.Token] = [
            .objectStart, .objectEnd, .arrayStart, .arrayEnd, .colon, .comma, .null, .true, .false, .string("a"), .number(.init(1)),
        ]
        #expect(
            tokens.map(\.kind) == [
                .objectStart, .objectEnd, .arrayStart, .arrayEnd, .colon, .comma, .null, .true, .false, .string, .number,
            ]
        )
    }
}
