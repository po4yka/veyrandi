import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct FXCapabilitiesTests {
    @Test func tbcStandardIsLatestOnlyWithBankSides() throws {
        let tbc = FXCapabilities.describe(.tbc)
        #expect(!tbc.supportsHistory(variant: .standard))
        #expect(tbc.rateKinds(variant: .standard) == [.bankBuy, .bankSell])
    }

    @Test func tbcOfficialHasHistoryAndOnlyTheOfficialKind() throws {
        let tbc = FXCapabilities.describe(.tbc)
        #expect(tbc.supportsHistory(variant: .tbcOfficial))
        #expect(tbc.rateKinds(variant: .tbcOfficial) == [.officialReference])
    }

    @Test func frankfurterKindDependsOnTheVariant() throws {
        let frankfurter = FXCapabilities.describe(.frankfurter)
        #expect(frankfurter.rateKinds(variant: .standard) == [.blendedReference])
        #expect(frankfurter.rateKinds(variant: .provider("ECB")) == [.officialReference])
        #expect(frankfurter.supportsHistory(variant: .provider("ECB")))
    }

    @Test func otherSourcesKeepOneKind() throws {
        #expect(FXCapabilities.describe(.nbg).rateKinds(variant: .standard) == [.officialReference])
        #expect(FXCapabilities.describe(.treasury).rateKinds(variant: .standard) == [.reporting])
        #expect(FXCapabilities.describe(.currencyAPI).rateKinds(variant: .standard) == [.unspecified])
        #expect(FXCapabilities.describe(.exchangeRateOpen).rateKinds(variant: .standard) == [.indicativeMidpoint])
        #expect(!FXCapabilities.describe(.exchangeRateOpen).supportsHistory(variant: .standard))
    }

    @Test func validateRejectsTbcStandardDateRead() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 2)
        let query = try FXQuery(source: .tbc, period: .date(day))
        #expect(throws: FXError.unsupported) { try FXCapabilities.describe(.tbc).validate(query) }
    }
}

extension FXCapabilitiesTests {
    @Test func validateRejectsAQueryOfAnotherSource() throws {
        let query = try FXQuery(source: .cbr)
        #expect(throws: FXError.invalidRequest) { try FXCapabilities.describe(.nbg).validate(query) }
    }

    @Test func validateRejectsLatestOnlySourceHistoryReads() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 2)
        let range = try FinancialDateRange(start: day, end: day.adding(days: 3))
        let capabilities = FXCapabilities.describe(.exchangeRateOpen)
        #expect(throws: FXError.unsupported) {
            try capabilities.validate(FXQuery(source: .exchangeRateOpen, period: .date(day)))
        }
        #expect(throws: FXError.unsupported) {
            try capabilities.validate(FXQuery(source: .exchangeRateOpen, period: .range(range)))
        }
        #expect(throws: Never.self) { try capabilities.validate(FXQuery(source: .exchangeRateOpen)) }
    }

    @Test func validateAcceptsTbcOfficialHistoryAndTbcStandardLatest() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 2)
        let tbc = FXCapabilities.describe(.tbc)
        #expect(throws: Never.self) {
            try tbc.validate(FXQuery(source: .tbc, period: .date(day), variant: .tbcOfficial))
        }
        #expect(throws: Never.self) { try tbc.validate(FXQuery(source: .tbc)) }
    }
}

actor CountingProvider: FXRateProvider {
    nonisolated let source: FXSource
    private(set) var calls = 0
    init(source: FXSource) { self.source = source }
    func fetch(_ query: FXQuery) throws -> FXTable {
        calls += 1
        return try FXTable(source: source, observations: [], retrievedAt: Date(timeIntervalSince1970: 0))
    }
}

struct FXServiceCapabilityTests {
    @Test func latestOnlySourceHistoryReadFailsBeforeAnyProviderCall() async throws {
        let provider = CountingProvider(source: .exchangeRateOpen)
        let service = try FXRateService(
            providers: [provider], cache: FXMemoryCache(), enabledSources: [.exchangeRateOpen])
        let day = try FinancialDate(year: 2026, month: 10, day: 2)
        let query = try FXQuery(source: .exchangeRateOpen, period: .date(day))
        await #expect(throws: FXError.unsupported) {
            try await service.read(query, asOf: day, policy: FXReadPolicy())
        }
        #expect(await provider.calls == 0)
    }
}

struct FXUTCStampTests {
    @Test(arguments: [
        FXSource.exchangeRateOpen, .exchangeRatePaid, .openExchangeRates, .currencyAPI, .exchangeRateHost,
    ])
    func utcStampedSources(source: FXSource) {
        #expect(FXCapabilities.describe(source).stampsUTCDay(variant: .standard))
    }

    @Test func tbcStandardStampsTheUTCDayButTheOfficialVariantDoesNot() {
        let tbc = FXCapabilities.describe(.tbc)
        #expect(tbc.stampsUTCDay(variant: .standard))
        #expect(!tbc.stampsUTCDay(variant: .tbcOfficial))
    }

    @Test(arguments: [FXSource.nbg, .cbr, .ecb, .frankfurter, .federalReserve, .treasury])
    func datedSourcesKeepTheirOwnDay(source: FXSource) {
        #expect(!FXCapabilities.describe(source).stampsUTCDay(variant: .standard))
    }
}
