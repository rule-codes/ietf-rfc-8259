#if YAML
    public import YAML

    extension IETF.RFC.`8259`.Value {

        public init(yaml text: Swift::String, limits: YAML.Limits = .default) throws(Error) {
            let stream: YAML.Serialization.Stream
            do throws(YAML.Parse.Error) {
                stream = try YAML.Parse.events(text, limits: limits)
            } catch {
                throw .parse(error)
            }
            let graph: YAML.Representation.Graph
            do throws(YAML.Compose.Error) {
                graph = try YAML.Compose.graph(from: stream, limits: limits)
            } catch {
                throw .compose(error)
            }
            var translation = IETF.RFC.`8259`.Translation(graph: graph, limits: limits)
            self = try translation.value(of: graph.root)
        }
    }
#endif
