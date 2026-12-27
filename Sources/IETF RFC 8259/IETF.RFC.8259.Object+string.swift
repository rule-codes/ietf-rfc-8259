extension IETF.RFC.`8259`.Object {

    public func string<Refusal: Swift.Error>(
        _ name: Swift.String,
        refusing refusal: @autoclosure () -> Refusal
    ) throws(Refusal) -> Swift.String? {
        guard let value = self[name], !value.isNull else { return nil }
        guard let string = value.string else { throw refusal() }
        return string
    }
}
