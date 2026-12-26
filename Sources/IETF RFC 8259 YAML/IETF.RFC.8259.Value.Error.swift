#if YAML
    public import YAML

    extension IETF.RFC.`8259`.Value {

        public enum Error: Swift::Error, Hashable {

            case parse(YAML.Parse.Error)

            case compose(YAML.Compose.Error)

            case key

            case tag(YAML.Tag)

            case number(Swift::String)

            case recursion

            case size
        }
    }
#endif
