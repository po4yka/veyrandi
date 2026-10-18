import Foundation
import Testing
import VeyrandiCore

struct FinancialDateCodableTests {
    @Test("A financial date and a range survive a Codable round trip")
    func roundTrip() throws {
        let start = try FinancialDate(year: 2026, month: 10, day: 1)
        let end = try FinancialDate(year: 2026, month: 10, day: 31)
        let range = try FinancialDateRange(start: start, end: end)
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        #expect(try decoder.decode(FinancialDate.self, from: encoder.encode(start)) == start)
        #expect(try decoder.decode(FinancialDateRange.self, from: encoder.encode(range)) == range)
    }

    @Test("Decoding validates the date and the range order")
    func decodingValidates() throws {
        let decoder = JSONDecoder()
        let invalidDay = Data(#"{"year":2026,"month":2,"day":30}"#.utf8)
        #expect(throws: (any Error).self) { try decoder.decode(FinancialDate.self, from: invalidDay) }
        let reversed = Data(
            #"{"start":{"year":2026,"month":10,"day":31},"end":{"year":2026,"month":10,"day":1}}"#.utf8)
        #expect(throws: (any Error).self) { try decoder.decode(FinancialDateRange.self, from: reversed) }
    }
}
