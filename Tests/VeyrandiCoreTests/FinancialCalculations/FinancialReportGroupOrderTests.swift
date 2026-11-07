import Foundation
import Testing
import VeyrandiCore

/// Group order is part of the report contract: calendar order for days, code order for currencies,
/// declaration order for purposes, and id order for references with the absent key first.
@Suite struct FinancialReportGroupOrderTests {
    private struct Setup {
        let base: FinancialEngineFixture
        let low: UUID
        let high: UUID

        init() throws {
            base = try FinancialEngineFixture()
            low = try #require(UUID(uuidString: "00000001-0000-0000-0000-000000000000"))
            high = try #require(UUID(uuidString: "ffffffff-0000-0000-0000-000000000000"))
        }

        func event(
            _ purpose: ComponentPurpose = .expense, on date: FinancialDate? = nil,
            unit: AccountUnit? = nil, currency: Currency = .usd,
            counterparty: UUID? = nil, category: UUID? = nil
        ) throws -> LedgerEvent {
            let space = base.metadata.spaceID
            let money = try Money("10", currency: currency)
            let component = try EventComponent(
                metadata: base.metadata, purpose: purpose, amount: money,
                counterparty: counterparty.map { .init(spaceID: space, id: .init($0)) })
            let movement = try AccountMovement(
                metadata: base.metadata, component: .init(spaceID: space, id: component.id),
                unit: unit ?? base.unit, amount: purpose == .income || purpose == .refund ? money : money.negated())
            let split = try category.map {
                try ClassificationSplit(
                    metadata: base.metadata, component: .init(spaceID: space, id: component.id), amount: money,
                    category: .init(spaceID: space, id: .init($0)))
            }
            return try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: date ?? base.day),
                content: .init(
                    components: [component], movements: [movement], classifications: split.map { [$0] } ?? []))
        }

        func groups(
            _ events: [LedgerEvent], by grouping: FinancialReportGrouping, accounts: [(Account, AccountUnit)] = []
        ) throws -> [FinancialReportGroupKey] {
            let space = base.metadata.spaceID
            let categories = try [low, high].map {
                try Category(id: .init($0), metadata: base.metadata, name: "Category", color: .housing)
            }
            let counterparties = try [low, high].map {
                try Counterparty(id: .init($0), metadata: base.metadata, name: "Counterparty")
            }
            let euro = try Account(metadata: base.metadata, name: "Synthetic euro bank", type: .bank)
            let euroUnit = try AccountUnit(
                metadata: base.metadata, account: .init(spaceID: space, id: euro.id), currency: .eur)
            let ledger = try LedgerBook(
                spaceID: space, accounts: [base.account, euro] + accounts.map(\.0),
                units: [base.unit, euroUnit] + accounts.map(\.1), openings: [base.opening], events: events,
                catalog: .init(categories: categories, counterparties: counterparties))
            let context = try FinancialCalculationContext(
                basis: base.basis, cutoff: base.day.adding(days: 60), reportingCurrency: .usd)
            let report = try #require(
                try FinancialReportEngine.calculate(
                    .init(
                        source: .init(context: context, ledger: ledger),
                        query: .init(period: .init(start: base.day.adding(days: -60), end: base.day.adding(days: 60)))),
                    currentReadBasis: base.basis
                ).value)
            return try report.grouped(by: grouping).map(\.key)
        }
    }

    @Test func daysFollowCalendarOrderWithinAMonth() throws {
        let setup = try Setup()
        let ninth = try FinancialDate(year: 2026, month: 10, day: 9)
        let tenth = try FinancialDate(year: 2026, month: 10, day: 10)
        let keys = try setup.groups([setup.event(on: tenth), setup.event(on: ninth)], by: .day)
        #expect(keys == [.day(ninth), .day(tenth)])
    }

    @Test func daysFollowCalendarOrderAcrossMonths() throws {
        let setup = try Setup()
        let september = try FinancialDate(year: 2026, month: 9, day: 9)
        let october = try FinancialDate(year: 2026, month: 10, day: 10)
        let keys = try setup.groups([setup.event(on: october), setup.event(on: september)], by: .day)
        #expect(keys == [.day(september), .day(october)])
    }

    @Test func currenciesFollowTheirCodes() throws {
        let setup = try Setup()
        let euro = try Account(metadata: setup.base.metadata, name: "Synthetic euro bank", type: .bank)
        let euroUnit = try AccountUnit(
            metadata: setup.base.metadata, account: .init(spaceID: setup.base.metadata.spaceID, id: euro.id),
            currency: .eur)
        let events = try [setup.event(), setup.event(unit: euroUnit, currency: .eur)]
        let keys = try setup.groups(events, by: .currency, accounts: [(euro, euroUnit)])
        #expect(keys == [.currency(.eur), .currency(.usd)])
    }

    @Test func purposesFollowTheirDeclarationOrder() throws {
        let setup = try Setup()
        let purposes: [ComponentPurpose] = [.refund, .fee, .income, .expense]
        let events = try purposes.map { try setup.event($0) }
        let keys = try setup.groups(events, by: .purpose)
        // Declaration order is expense, income, fee, refund; the names alone would sort fee before income.
        #expect(keys == [.purpose(.expense), .purpose(.income), .purpose(.fee), .purpose(.refund)])
    }

    @Test func counterpartiesFollowTheirIdsWithTheAbsentKeyFirst() throws {
        let setup = try Setup()
        let space = setup.base.metadata.spaceID
        let events = try [
            setup.event(counterparty: setup.high), setup.event(), setup.event(counterparty: setup.low),
        ]
        let keys = try setup.groups(events, by: .counterparty)
        #expect(
            keys == [
                .counterparty(nil), .counterparty(.init(spaceID: space, id: .init(setup.low))),
                .counterparty(.init(spaceID: space, id: .init(setup.high))),
            ])
    }

    @Test func categoriesFollowTheirIdsWithTheAbsentKeyFirst() throws {
        let setup = try Setup()
        let space = setup.base.metadata.spaceID
        let events = try [setup.event(category: setup.high), setup.event(), setup.event(category: setup.low)]
        let keys = try setup.groups(events, by: .category)
        #expect(
            keys == [
                .category(nil), .category(.init(spaceID: space, id: .init(setup.low))),
                .category(.init(spaceID: space, id: .init(setup.high))),
            ])
    }

    @Test func accountsFollowTheirIds() throws {
        let setup = try Setup()
        let space = setup.base.metadata.spaceID
        let lowAccount = try Account(id: .init(setup.low), metadata: setup.base.metadata, name: "Low", type: .bank)
        let highAccount = try Account(id: .init(setup.high), metadata: setup.base.metadata, name: "High", type: .bank)
        let units = try [lowAccount, highAccount].map {
            try AccountUnit(metadata: setup.base.metadata, account: .init(spaceID: space, id: $0.id), currency: .usd)
        }
        let events = try [setup.event(unit: units[1]), setup.event(unit: units[0])]
        let keys = try setup.groups(
            events, by: .account, accounts: [(lowAccount, units[0]), (highAccount, units[1])]
        )
        #expect(
            keys == [
                .account(.init(spaceID: space, id: .init(setup.low))),
                .account(.init(spaceID: space, id: .init(setup.high))),
            ])
    }
}
