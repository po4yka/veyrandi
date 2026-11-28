import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeSubscriptionForeignChargeTests {
    let engine: SubscriptionReviewEngineTests
    var fixture: NativeSubscriptionPlanFixture { engine.fixture }

    init() throws { engine = try SubscriptionReviewEngineTests() }

    private func ledger(payee: String, charges: [(String, Currency, FinancialDate)]) throws -> LedgerBook {
        let space = fixture.space
        let metadata = fixture.metadata
        let account = try Account(metadata: metadata, name: "Everyday", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: fixture.money("1000"), date: fixture.day(2026, 8, 1))
        let counterparty = try Counterparty(metadata: metadata, name: payee)
        var operations: [LedgerCommandOperation] = [.account(account), .unit(unit), .opening(opening)]
        operations.append(.counterparty(counterparty))
        for (amount, currency, date) in charges {
            let money = try fixture.money(amount, currency)
            let component = try EventComponent(
                metadata: metadata, purpose: .expense, amount: money,
                counterparty: .init(spaceID: space, id: counterparty.id))
            let movement = try AccountMovement(
                metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
                amount: fixture.money(amount).negated())
            let rates =
                currency == .eur
                ? []
                : [
                    try ExchangeRateBasis(
                        pair: .init(source: currency, destination: .eur), rate: ExactDecimal("1"),
                        provenance: .init(source: "Accepted", date: date))
                ]
            operations.append(
                .event(
                    try LedgerEvent(
                        metadata: metadata, dates: .init(financialDate: date, recordedAt: metadata.createdAt),
                        content: .init(
                            components: [component], movements: [movement],
                            annotations: .init(conversionRates: rates)))))
        }
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "foreign-charges"), operations: operations,
            authorDeviceID: UUID())
        return try LedgerBook(spaceID: space).applying(command, at: metadata.createdAt).book
    }

    @Test func lastYearChargesInAnotherCurrencyAreCountedNotSummed() throws {
        let plan = try engine.with(
            try engine.monthly("Video", "10.00", day: 5), profile: SubscriptionProfile(kind: .video))
        let projection = try fixture.project([plan])
        let book = try ledger(
            payee: "Video",
            charges: [
                ("10.00", .eur, fixture.day(2026, 8, 5)), ("7.00", .usd, fixture.day(2026, 7, 5)),
                ("7.00", .usd, fixture.day(2026, 6, 5)),
            ])
        let comparison = try #require(
            try NativeSubscriptionTypeCosts.comparison(
                plan: projection, owners: [plan], ledger: book, today: fixture.today))
        #expect(comparison.last == (try fixture.money("10.00")))
        #expect(comparison.lastOtherCurrency == 2)
    }

    @Test func rowsAndMonthsIdentifyThemselvesByTypeAndMonth() throws {
        let plan = try engine.with(
            try engine.monthly("Video", "10.00", day: 5), profile: SubscriptionProfile(kind: .video))
        let projection = try fixture.project([plan])
        let rows = try NativeSubscriptionTypeCosts.make(plan: projection, owners: [plan])
        #expect(rows.map(\.id) == [.video])
        let months = try NativeSubscriptionTypeCosts.monthly(plan: projection, owners: [plan])
        let first = try #require(months.first)
        #expect(first.id == String(format: "%04d-%02d.video", first.month.year, first.month.month))
        #expect(Set(months.map(\.id)).count == months.count)
    }
}
