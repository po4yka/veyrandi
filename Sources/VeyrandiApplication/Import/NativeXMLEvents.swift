import Foundation

/// The element events of one XML part, without namespace prefixes. External entities are never resolved.
enum NativeXMLEvent {
    case start(String, [String: String])
    case end(String)
    case text(String)
}

enum NativeXMLEvents {
    static func read(_ data: Data) throws -> [NativeXMLEvent] {
        let collector = Collector()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = collector
        guard parser.parse() else { throw NativeBankFileError.unreadable }
        return collector.events
    }

    static func local(_ name: String) -> String {
        name.split(separator: ":").last.map(String.init) ?? name
    }

    private final class Collector: NSObject, XMLParserDelegate {
        var events: [NativeXMLEvent] = []

        func parser(
            _ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
            qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]
        ) {
            var attributes: [String: String] = [:]
            for (key, value) in attributeDict { attributes[key] = value }
            events.append(.start(NativeXMLEvents.local(elementName), attributes))
        }

        func parser(
            _ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?
        ) {
            events.append(.end(NativeXMLEvents.local(elementName)))
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            events.append(.text(string))
        }
    }
}
