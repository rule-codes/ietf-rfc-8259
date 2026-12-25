#if YAML
    import YAML

    extension IETF.RFC.`8259` {

        struct Translation {

            let graph: YAML.Representation.Graph

            let limits: YAML.Limits

            private var open: Set<YAML.Representation.Node.Identifier> = []

            private var count: UInt = 0

            init(graph: YAML.Representation.Graph, limits: YAML.Limits) {
                self.graph = graph
                self.limits = limits
            }
        }
    }

    extension IETF.RFC.`8259`.Translation {

        mutating func value(
            of identifier: YAML.Representation.Node.Identifier
        ) throws(IETF.RFC.`8259`.Value.Error) -> IETF.RFC.`8259`.Value {
            count += 1
            guard count <= limits.nodes, let node = graph[identifier] else { throw .size }
            switch node.kind {
            case .scalar(let content):
                return try Self.scalar(content, tag: node.tag)

            case .sequence(let items):
                guard node.tag == .sequence else { throw .tag(node.tag) }
                try enter(identifier)
                defer { open.remove(identifier) }
                var values: [IETF.RFC.`8259`.Value] = []
                values.reserveCapacity(items.count)
                for item in items { values.append(try value(of: item)) }
                return .array(IETF.RFC.`8259`.Array(values))

            case .mapping(let entries):
                guard node.tag == .mapping else { throw .tag(node.tag) }
                try enter(identifier)
                defer { open.remove(identifier) }
                var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []
                members.reserveCapacity(entries.count)
                var names: Set<String> = []
                for entry in entries {
                    let name = try name(of: entry.key)
                    guard names.insert(name).inserted else { throw .key }
                    members.append((key: name, value: try value(of: entry.value)))
                }
                return .object(IETF.RFC.`8259`.Object(members))
            }
        }

        private mutating func enter(_ identifier: YAML.Representation.Node.Identifier) throws(IETF.RFC.`8259`.Value.Error) {
            guard open.insert(identifier).inserted else { throw .recursion }
            guard UInt(open.count) <= limits.depth else { throw .size }
        }

        private func name(of identifier: YAML.Representation.Node.Identifier) throws(IETF.RFC.`8259`.Value.Error) -> String {
            guard let node = graph[identifier], case .scalar(let content) = node.kind else { throw .key }
            switch node.tag {
            case .string, .integer, .boolean, .null: return content
            case .nonSpecific, .sequence, .mapping, .floating, .local, .global: throw .key
            }
        }

        private static func scalar(
            _ content: String,
            tag: YAML.Tag
        ) throws(IETF.RFC.`8259`.Value.Error) -> IETF.RFC.`8259`.Value {
            switch tag {
            case .string:
                return .string(content)

            case .null:
                return .null

            case .boolean:
                return .bool(content == "true")

            case .integer, .floating:
                guard let original = IETF.RFC.`8259`.Number.Original(utf8: content),
                    let number = IETF.RFC.`8259`.Number(original)
                else { throw .number(content) }
                return .number(number)

            case .nonSpecific, .sequence, .mapping, .local, .global:
                throw .tag(tag)
            }
        }
    }
#endif
