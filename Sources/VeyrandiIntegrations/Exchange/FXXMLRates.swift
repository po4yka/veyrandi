import Foundation
import VeyrandiApplication
import VeyrandiCore

final class FXXMLRates: NSObject, XMLParserDelegate {
    private let context: FXNormalization
    private var latestIncluded: FinancialDate?
    private var date: FinancialDate?
    private var text = ""
    private var values: [String: String] = [:]
    private var rows: [FXObservation] = []
    private var failure: (any Error)?

    init(context: FXNormalization) { self.context = context }
    func decode(_ data: Data) throws -> FXTable {
        guard data.count <= FXResponseLimit.bytes(for: context.source) else { throw FXError.responseTooLarge }
        for marker in ["<!DOCTYPE", "<!ENTITY"] {
            for encoding in [String.Encoding.utf8, .utf16LittleEndian, .utf16BigEndian] {
                if let token = marker.data(using: encoding), data.range(of: token) != nil {
                    throw FXError.invalidResponse
                }
            }
        }
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = self
        guard parser.parse(), failure == nil, date != nil else { throw failure ?? FXError.invalidResponse }
        return try context.table(rows)
    }
    func parser(
        _ parser: XMLParser, didStartElement elementName: String,
        namespaceURI: String?, qualifiedName: String?, attributes: [String: String]
    ) {
        do { try start(elementName, attributes: attributes) } catch { failure = error; parser.abortParsing() }
    }
    private func start(_ element: String, attributes: [String: String]) throws {
        text = ""
        if element == "ValCurs", let raw = attributes["Date"] {
            let parts = raw.split(separator: ".").compactMap { Int($0) }
            guard parts.count == 3 else { throw FXError.invalidResponse }
            date = try FinancialDate(year: parts[2], month: parts[1], day: parts[0])
        }
        if element == "Valute" { values = [:] }
        if element == "Cube", let raw = attributes["time"] { date = try FXDateText.parse(raw) }
        if element == "Cube", let code = attributes["currency"], let rate = attributes["rate"], let date {
            guard include(date) else { return }
            if let quote = try context.quote(base: "EUR", code: code, value: rate) {
                rows.append(try context.row(quote, date: date, kind: .officialReference))
            }
        }
    }
    private func include(_ date: FinancialDate) -> Bool {
        switch context.query.period {
        case .latest: return true
        case .range(let range): return range.contains(date)
        case .date(let target):
            guard date <= target else { return false }
            if let current = latestIncluded, date < current { return false }
            if latestIncluded != date { rows = []; latestIncluded = date }
            return true
        }
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName: String?) {
        do {
            if ["CharCode", "Nominal", "Value"].contains(elementName) {
                values[elementName] = text.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if elementName == "Valute" {
                guard let code = values["CharCode"], let value = values["Value"],
                    let nominal = values["Nominal"], let date
                else { throw FXError.invalidResponse }
                if let quote = try context.quote(base: code, code: "RUB", value: value, nominal: nominal) {
                    rows.append(try context.row(quote, date: date, kind: .officialReference))
                }
            }
            guard rows.count <= 500_000 else { throw FXError.resourceLimit }
        } catch { failure = error; parser.abortParsing() }
    }
    func parser(
        _ parser: XMLParser, foundExternalEntityDeclarationWithName name: String,
        publicID: String?, systemID: String?
    ) { failure = FXError.invalidResponse; parser.abortParsing() }
    func parser(_ parser: XMLParser, foundInternalEntityDeclarationWithName name: String, value: String?) {
        failure = FXError.invalidResponse; parser.abortParsing()
    }
}
