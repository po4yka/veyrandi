import Testing
import VeyrandiApplication
import VeyrandiCore

struct FXQueryTests {
    @Test func invalidCurrency() {
        #expect(throws: (any Error).self) { try FXQuery(source: .nbg, currencies: ["BTC"]) }
    }
}

extension FXQueryTests {
    @Test func providerNameCaseDoesNotChangeIdentity() throws {
        let lower = try FXQuery(source: .frankfurter, variant: .provider("ecb"))
        let upper = try FXQuery(source: .frankfurter, variant: .provider("ECB"))
        #expect(lower.variant == .provider("ECB"))
        #expect(lower == upper)
        #expect(lower.cacheKey == upper.cacheKey)
    }

    @Test func providerNameStillRejectsDigitsAndSpaces() {
        #expect(throws: FXError.invalidRequest) { try FXQuery(source: .frankfurter, variant: .provider("ECB1")) }
        #expect(throws: FXError.invalidRequest) { try FXQuery(source: .frankfurter, variant: .provider("E CB")) }
    }
}

extension FXQueryTests {
    static var start: FinancialDate { get throws { try FinancialDate(year: 2026, month: 1, day: 1) } }

    @Test func rangeOf365DaysIsAccepted() throws {
        let range = try FinancialDateRange(start: Self.start, end: Self.start.adding(days: 365))
        #expect(throws: Never.self) { try FXQuery(source: .nbg, period: .range(range)) }
    }

    @Test func rangeOf366DaysIsRejectedAsAResourceLimit() throws {
        let range = try FinancialDateRange(start: Self.start, end: Self.start.adding(days: 366))
        #expect(throws: FXError.resourceLimit) { try FXQuery(source: .nbg, period: .range(range)) }
    }

    @Test func emptyCurrencySetIsRejected() {
        #expect(throws: FXError.invalidRequest) { try FXQuery(source: .nbg, currencies: []) }
    }

    @Test func currencySetsOf200AreAcceptedAndOf201AreRejected() throws {
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        let valid = letters.flatMap { first in
            letters.flatMap { second in letters.map { String([first, second, $0]) } }
        }.filter { (try? Currency(code: $0)) != nil }
        #expect(valid.count > 200)
        #expect(throws: Never.self) { try FXQuery(source: .nbg, currencies: Set(valid.prefix(200))) }
        #expect(throws: FXError.invalidRequest) { try FXQuery(source: .nbg, currencies: Set(valid.prefix(201))) }
    }

    @Test(arguments: [FXSource.nbg, .tbc, .ecb])
    func providerVariantIsOnlyForFrankfurter(source: FXSource) {
        #expect(throws: FXError.invalidRequest) { try FXQuery(source: source, variant: .provider("ECB")) }
    }

    @Test(arguments: [FXSource.nbg, .frankfurter, .cbr])
    func tbcOfficialVariantIsOnlyForTbc(source: FXSource) {
        #expect(throws: FXError.invalidRequest) { try FXQuery(source: source, variant: .tbcOfficial) }
    }

    @Test func tbcOfficialVariantIsAcceptedForTbc() throws {
        #expect(try FXQuery(source: .tbc, variant: .tbcOfficial).variant == .tbcOfficial)
    }
}
