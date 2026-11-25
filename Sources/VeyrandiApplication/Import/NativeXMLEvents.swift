import Foundation

enum NativeXMLEvent {
    case start(String, [String: String])
    case end(String)
    case text(String)
}

enum NativeXMLEvents {
    static func read(_ data: Data, each: (NativeXMLEvent) -> Bool) throws {
        try read(InputStream(data: data), each: each)
    }

    static func read(_ stream: InputStream, each: (NativeXMLEvent) -> Bool) throws {
        defer { stream.close() }
        try withoutActuallyEscaping(each) { each in
            let collector = Collector(each)
            let parser = XMLParser(stream: stream)
            parser.shouldResolveExternalEntities = false
            parser.delegate = collector
            let parsed = parser.parse() && stream.streamStatus != .error
            guard parsed || collector.stopped else { throw NativeBankFileError.unreadable }
        }
    }

    static func local(_ name: String) -> String {
        name.split(separator: ":").last.map(String.init) ?? name
    }

    private final class Collector: NSObject, XMLParserDelegate {
        let each: (NativeXMLEvent) -> Bool
        var stopped = false

        init(_ each: @escaping (NativeXMLEvent) -> Bool) { self.each = each }

        private func give(_ event: NativeXMLEvent, _ parser: XMLParser) {
            guard !stopped, !each(event) else { return }
            stopped = true
            parser.abortParsing()
        }

        func parser(
            _ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
            qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]
        ) {
            var attributes: [String: String] = [:]
            for (key, value) in attributeDict { attributes[key] = value }
            give(.start(NativeXMLEvents.local(elementName), attributes), parser)
        }

        func parser(
            _ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?
        ) {
            give(.end(NativeXMLEvents.local(elementName)), parser)
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            give(.text(string), parser)
        }
    }
}
