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
