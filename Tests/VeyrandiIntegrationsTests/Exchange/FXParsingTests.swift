import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

struct FXParsingTests {
    private func context(_ source: FXSource) throws -> FXNormalization {
        FXNormalization(source: source, query: try FXQuery(source: source), retrievedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func csvOverTheSharedLimitIsTooLarge() {
        let oversized = Data(repeating: UInt8(ascii: "a"), count: 4_000_001)
        #expect(throws: FXError.responseTooLarge) { try FXCSV.parse(oversized, source: .federalReserve) }
    }

    @Test func jsonOverTheSharedLimitIsTooLarge() {
        let oversized = Data(repeating: UInt8(ascii: " "), count: 4_000_001)
        #expect(throws: FXError.responseTooLarge) { _ = try FXJSONParser(data: oversized, source: .nbg) }
    }

    @Test func xmlOfAnotherSourceUsesTheStandardLimit() throws {
        let oversized = Data(repeating: UInt8(ascii: " "), count: 4_000_001)
        #expect(throws: FXError.responseTooLarge) { try FXXMLRates(context: context(.cbr)).decode(oversized) }
    }

    @Test func ecbXMLAcceptsTheLargerLimit() throws {
        let large = Data(repeating: UInt8(ascii: " "), count: 4_000_001)
        #expect(throws: FXError.invalidResponse) { try FXXMLRates(context: context(.ecb)).decode(large) }
        let tooLarge = Data(repeating: UInt8(ascii: " "), count: 32_000_001)
        #expect(throws: FXError.responseTooLarge) { try FXXMLRates(context: context(.ecb)).decode(tooLarge) }
    }

    @Test func limitIsDefinedOncePerSource() {
        for source in FXSource.allCases {
            #expect(FXResponseLimit.bytes(for: source) == (source == .ecb ? 32_000_000 : 4_000_000))
        }
    }

    @Test(arguments: [(FXSource.nbg, 4_000_001), (.ecb, 32_000_001)])
    func clientRejectsResponsesOverTheSourceLimit(_ source: FXSource, _ size: Int) async throws {
        let client = FXProviderClient(
            source: source,
            dependencies: FXDependencies(transport: FXFixtureTransport(String(repeating: " ", count: size))),
            options: try FXProviderOptions())
        await #expect(throws: FXError.responseTooLarge) { try await client.fetch(FXQuery(source: source)) }
    }

    @Test func clientAcceptsAnEcbResponseOverTheStandardLimit() async throws {
        let client = FXProviderClient(
            source: .ecb,
            dependencies: FXDependencies(transport: FXFixtureTransport(String(repeating: " ", count: 4_000_001))),
            options: try FXProviderOptions())
        await #expect(throws: FXError.invalidResponse) { try await client.fetch(FXQuery(source: .ecb)) }
    }

    @Test func csvFieldLimitIsEnforcedInLinearTime() {
        let line = Data(String(repeating: "\u{E9}", count: 200_000).utf8)
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            #expect(throws: FXError.resourceLimit) { try FXCSV.parse(line, source: .federalReserve) }
        }
        #expect(elapsed < .seconds(2))
    }

    @Test func csvParsesQuotesNewlinesAndRowEndings() throws {
        let text = "a,\"b,\"\"c\"\"\nd\",e\r\nf,g\n\"\u{E9}\",\u{44F}"
        let rows = try FXCSV.parse(Data(text.utf8), source: .federalReserve)
        #expect(rows == [["a", "b,\"c\"\nd", "e"], ["f", "g"], ["\u{E9}", "\u{44F}"]])
    }

    @Test func csvAllowsAFieldAtTheLimit() throws {
        let rows = try FXCSV.parse(Data(String(repeating: "x", count: 100_000).utf8), source: .federalReserve)
        #expect(rows.first?.first?.count == 100_000)
        #expect(throws: FXError.resourceLimit) {
            try FXCSV.parse(Data(String(repeating: "x", count: 100_001).utf8), source: .federalReserve)
        }
    }

    // MARK: Strict numeric and date text (F192)

    @Test func decimalCommaIsOnlyReadForCBR() throws {
        let cbr = try context(.cbr).quote(base: "USD", code: "RUB", value: "80,5000")
        #expect(cbr?.value == (try ExactDecimal("80.5")))
        #expect(throws: (any Error).self) { try context(.nbg).quote(base: "USD", code: "GEL", value: "1,234") }
    }

    @Test(arguments: ["1,2,3", "1,234,5", ",5", "5,", "1,2e1"])
    func malformedCommaFailsForCBR(_ value: String) throws {
        #expect(throws: (any Error).self) { try context(.cbr).quote(base: "USD", code: "RUB", value: value) }
    }

    @Test(arguments: ["1-2e1", "--1e1", "1e+", "1e1e1", "0x1p3", "e5", "1.e2", "1e2.5"])
    func malformedExponentTextFails(_ text: String) {
        #expect(throws: (any Error).self) { try FXNumeric.decimal(text) }
    }

    @Test(arguments: [("1e2", "100"), ("-1.5E-3", "-0.0015"), ("2.5e+1", "25"), ("12", "12"), ("0.25", "0.25")])
    func validDecimalTextIsExact(_ text: String, _ expected: String) throws {
        #expect(try FXNumeric.decimal(text) == (try ExactDecimal(expected)))
    }

    @Test(arguments: ["1-2e1", "--1e1", "1e+", "1e1e1", "0x1.0p31", "-5", "1e9", "1790985600e0", " 1790985600"])
    func malformedTimestampTextFails(_ text: String) throws {
        #expect(throws: FXError.invalidResponse) { try context(.openExchangeRates).stamp(.text(text)) }
    }

    @Test(arguments: ["1790985600", "1790985600.5"])
    func plainTimestampTextIsAccepted(_ text: String) throws {
        _ = try context(.openExchangeRates).stamp(.number(text))
    }

    @Test(arguments: ["2026-10-03Tgarbage", "2026-10-03T", "2026-10-03T25", "2026-10-03T00:00:00Zjunk", "2026-10-03\n"])
    func malformedDateTextFails(_ text: String) {
        #expect(throws: FXError.invalidResponse) { try FXDateText.parse(text) }
    }

    @Test(arguments: [
        "2026-10-03", "2026-10-03T00:00:00.000Z", "2026-10-03T10:00+04:00", "2026-10-03T10:00:05-0330",
        "2026-10-03T10:00",
    ])
    func validDateTextKeepsTheWrittenDay(_ text: String) throws {
        #expect(try FXDateText.parse(text) == (try FinancialDate(year: 2026, month: 10, day: 3)))
    }
}
