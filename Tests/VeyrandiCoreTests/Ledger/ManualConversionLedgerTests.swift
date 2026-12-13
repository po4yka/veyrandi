import Foundation
import Testing
import VeyrandiCore

@Suite("Manual conversion ledger")
struct ManualConversionLedgerTests {
    @Test("Ledger accepts an exactly calculated manual conversion with a long product")
    func exactAcceptance() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        let unit = try AccountUnit(metadata: fixture.metadata, account: fixture.unit.account, currency: .usd)
        let amount = try Money("10000000000000000000000000000000000.02", currency: .eur)
        let basis = try ExchangeRateBasis.manual(
            pair: .init(source: .eur, destination: .usd),
            rate: "1.0000000000000000000000000000000000005", date: day)
        let converted = try MoneyCalculations.converted(amount, using: basis)
        #expect(converted.money == (try Money("10000000000000000000000000000000000.03", currency: .usd)))
        let component = try EventComponent(metadata: fixture.metadata, purpose: .expense, amount: amount)
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            unit: unit, amount: converted.money.negated())
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [component], movements: [movement],
                annotations: .init(conversionRates: [basis])))
        #expect(event.content.conversionRates == [basis])
        #expect(event.movements[0].amount == converted.money.negated())
    }
}

extension ManualConversionLedgerTests {
    @Test("Correction replaces a manual rate once and preserves old accepted evidence")
    func correctionAndReplay() throws {
        let fixture = try LedgerExecutionFixture()
        let usd = try AccountUnit(
            metadata: fixture.ledger.metadata, account: fixture.ledger.unit.account, currency: .usd)
        let zero = try AccountOpening(
            metadata: fixture.ledger.metadata, unit: usd, amount: Money(.zero, currency: .usd), date: fixture.day)
        let original = try transfer(fixture, receiving: usd, rate: "0.9")
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts,
            units: [fixture.ledger.unit, usd], openings: [fixture.opening, zero], events: [original])
        let draft = try transfer(fixture, receiving: usd, rate: "1.1")
        let replacement = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates, content: draft.content)
        let target = LedgerEntityReference.event(.init(spaceID: book.spaceID, id: original.id))
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "manual-correction", expectedRevisions: [.init(target: target, revision: .initial)]),
            operations: [.event(replacement)], authorDeviceID: UUID(), detailedHistory: true)
        let applied = try book.applying(command, at: fixture.instant).book
        #expect(
            try book.balance(for: zero.accountUnit, asOf: fixture.day).basis == .anchored(Money("90", currency: .usd)))
        #expect(
            try applied.balance(for: zero.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("110", currency: .usd)))
        #expect(
            try applied.balance(for: fixture.opening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("0", currency: .eur)))
        #expect(original.content.conversionRates[0].rate == (try ExactDecimal("0.9")))
        #expect(applied.events[0].content.conversionRates == replacement.content.conversionRates)
        #expect(applied.events[0].content.conversionRates[0].provenance.manualOverride)
        #expect(applied.events[0].metadata.revision == Revision(1))
        #expect(applied.revisions.count == 1)
        let rebuilt = try LedgerBook(
            spaceID: applied.spaceID, generation: applied.generation, accounts: applied.accounts,
            units: applied.units, openings: applied.openings, events: applied.events,
            catalog: applied.catalog, execution: applied.execution)
        let replay = try rebuilt.applying(command, at: Date(timeIntervalSince1970: 200))
        #expect(replay.replayed)
        #expect(replay.book == rebuilt)
        #expect(
            try replay.book.grossActivity(in: .init(start: fixture.day, end: fixture.day)).totals.allSatisfy {
                $0.netSpending.isZero
            })
    }

    @Test(
        "Manual conversion applies to income, expense, and refund components",
        arguments: [
            ComponentPurpose.income, .expense, .refund,
        ])
    func convertedComponents(_ purpose: ComponentPurpose) throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2027, month: 1, day: 2)
        let unit = try AccountUnit(metadata: fixture.metadata, account: fixture.unit.account, currency: .gel)
        let amount = try Money("10", currency: .eur)
        let basis = try ExchangeRateBasis.manual(pair: .init(source: .eur, destination: .gel), rate: "3.12", date: day)
        let result = try MoneyCalculations.converted(amount, using: basis)
        let component = try EventComponent(metadata: fixture.metadata, purpose: purpose, amount: amount)
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            unit: unit, amount: purpose == .expense ? result.money.negated() : result.money)
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [movement], annotations: .init(conversionRates: [basis]))
        )
        #expect(event.content.conversionRates == [basis])
        #expect(event.dates.financialDate == day)
        #expect(event.movements[0].amount.amount == (try ExactDecimal(purpose == .expense ? "-31.2" : "31.2")))
    }

    private func transfer(
        _ fixture: LedgerExecutionFixture, receiving: AccountUnit, rate: String
    ) throws -> LedgerEvent {
        let metadata = fixture.ledger.metadata
        let amount = try Money("100", currency: .eur)
        let basis = try ExchangeRateBasis.manual(
            pair: .init(source: .eur, destination: receiving.currency), rate: rate, date: fixture.day)
        let converted = try MoneyCalculations.converted(amount, using: basis)
        let component = try EventComponent(metadata: metadata, purpose: .transferPrincipal, amount: amount)
        let reference = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: component.id)
        let movements = [
            try AccountMovement(
                metadata: metadata, component: reference, unit: fixture.ledger.unit, amount: amount.negated()),
            try AccountMovement(metadata: metadata, component: reference, unit: receiving, amount: converted.money),
        ]
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: movements, annotations: .init(conversionRates: [basis])))
    }
}
