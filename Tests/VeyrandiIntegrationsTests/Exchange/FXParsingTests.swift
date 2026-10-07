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
}
