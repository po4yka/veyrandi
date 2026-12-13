import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger activity classification and manifest")
struct LedgerActivityTests {
    @Test("Report exclusion preserves the gross expense and its missing booking date")
    func excludedExpense() throws {
        let setup = try ActivitySetup()
        let day = setup.day(3)
        let event = try setup.event(.expense, "12.50", legs: [(setup.eur, "-12.50")], dates: setup.dates(day))
        let excluded = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(
                components: event.components, movements: event.movements,
                annotations: .init(excludedFromReports: true)))
        let book = try setup.book([excluded])
        let range = try FinancialDateRange(start: day, end: day)
        #expect(try book.grossActivity(in: range).totals.first?.expenses == Money("12.50", currency: .eur))
        #expect(try book.grossActivity(in: range, dateBasis: .bankBooking).missingDateEvents.map(\.id) == [event.id])
    }

    @Test("A component purpose and direction fall into one activity total", arguments: ClassificationRow.table)
    func classification(_ row: ClassificationRow) throws {
        let setup = try ActivitySetup()
        let day = setup.day(3)
        let amount = row.component ?? (row.signed.hasPrefix("-") ? String(row.signed.dropFirst()) : row.signed)
        let event = try setup.event(row.purpose, amount, legs: [(setup.eur, row.signed)], dates: setup.dates(day))
        let activity = try setup.book([event]).grossActivity(in: .init(start: day, end: day))
        let total = try #require(activity.totals.first)
        #expect(activity.totals.count == 1)
        #expect(total.currency == .eur)
        #expect(total.expenses == (try Money(row.expenses, currency: .eur)))
        #expect(total.refunds == (try Money(row.refunds, currency: .eur)))
        #expect(total.income == (try Money(row.income, currency: .eur)))
        #expect(
            total.netSpending
                == (try Money(row.expenses, currency: .eur).subtracting(Money(row.refunds, currency: .eur))))
        #expect(activity.includedEvents.map(\.id) == [event.id])
    }

    @Test("Deposit, reconciliation, asset and transfer principal add no consumption or income")
    func nonConsumingPurposes() throws {
        let setup = try ActivitySetup()
        let day = setup.day(3)
        let events = [
            try setup.event(.depositExposure, "50", legs: [(setup.eur, "-50")], dates: setup.dates(day)),
            try setup.event(.depositReturn, "30", legs: [(setup.eur, "30")], dates: setup.dates(day)),
            try setup.event(.reconciliation, "9", legs: [(setup.eur, "-9")], dates: setup.dates(day)),
            try setup.event(.assetPrincipal, "15", legs: [(setup.eur, "-15")], dates: setup.dates(day)),
            try setup.event(
                .transferPrincipal, "20", legs: [(setup.eur, "-20"), (setup.otherEur, "20")], dates: setup.dates(day)),
        ]
        let activity = try setup.book(events).grossActivity(in: .init(start: day, end: day))
        let zero = try Money("0", currency: .eur)
        for total in activity.totals {
            #expect(total.expenses == zero)
            #expect(total.refunds == zero)
            #expect(total.income == zero)
        }
    }

    @Test("Each date basis selects its own day and ignores the others", arguments: LedgerDateBasis.allCases)
    func dateBases(_ basis: LedgerDateBasis) throws {
        let setup = try ActivitySetup()
        let event = try setup.event(
            .expense, "10", legs: [(setup.eur, "-10")], dates: setup.dates(setup.day(3), local: 4, booking: 5, value: 6)
        )
        let book = try setup.book([event])
        let selected = [LedgerDateBasis.financial: 3, .eventLocal: 4, .bankBooking: 5, .bankValue: 6][basis] ?? 0
        for day in 3...6 {
            let range = try FinancialDateRange(start: setup.day(day), end: setup.day(day))
            let activity = try book.grossActivity(in: range, dateBasis: basis)
            #expect(activity.includedEvents.map(\.id) == (day == selected ? [event.id] : []))
            #expect(activity.isComplete)
        }
    }

    @Test("A multi-day period includes both boundary days and excludes the days just outside")
    func periodBoundaries() throws {
        let setup = try ActivitySetup()
        let events = try (9...13).map {
            try setup.event(.expense, "\($0)", legs: [(setup.eur, "-\($0)")], dates: setup.dates(setup.day($0)))
        }
        let range = try FinancialDateRange(start: setup.day(10), end: setup.day(12))
        let activity = try setup.book(events).grossActivity(in: range)
        #expect(Set(activity.includedEvents.map(\.id)) == Set(events[1...3].map(\.id)))
        #expect(activity.totals.first?.expenses == (try Money("33", currency: .eur)))
    }

    @Test("Two currencies keep separate totals in currency order")
    func twoCurrencies() throws {
        let setup = try ActivitySetup()
        let day = setup.day(3)
        let events = [
            try setup.event(.expense, "20", legs: [(setup.usd, "-20")], dates: setup.dates(day), currency: .usd),
            try setup.event(.expense, "10", legs: [(setup.eur, "-10")], dates: setup.dates(day)),
        ]
        let activity = try setup.book(events).grossActivity(in: .init(start: day, end: day))
        #expect(activity.totals.map(\.currency) == [.eur, .usd])
        #expect(activity.totals.map(\.expenses) == [try Money("10", currency: .eur), try Money("20", currency: .usd)])
    }

    @Test("An archived event counts and a trashed event does not but stays in the manifest")
    func lifecycle() throws {
        let setup = try ActivitySetup()
        let day = setup.day(3)
        let archived = try setup.event(
            .expense, "10", legs: [(setup.eur, "-10")], dates: setup.dates(day), state: .archived)
        let trashed = try setup.event(.expense, "40", legs: [(setup.eur, "-40")], dates: setup.dates(day))
        let book = try setup.book([archived, trashed])
        let target = LedgerEntityReference.event(.init(spaceID: setup.fixture.metadata.spaceID, id: trashed.id))
        let removal = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "trash", expectedRevisions: [.init(target: target, revision: .initial)]),
            operations: [.trashEvents([trashed.id])], authorDeviceID: UUID())
        let removed = try book.applying(removal, at: Date(timeIntervalSince1970: 100)).book
        let activity = try removed.grossActivity(in: .init(start: day, end: day))
        #expect(activity.includedEvents.map(\.id) == [archived.id])
        #expect(activity.totals.first?.expenses == (try Money("10", currency: .eur)))
        #expect(Set(activity.inputs.map(\.reference.rawValue)) == Set([archived.id.rawValue, trashed.id.rawValue]))
    }

    @Test("An event without the selected date makes the activity incomplete for any period")
    func missingDateIsGlobalDisclosure() throws {
        let setup = try ActivitySetup()
        let event = try setup.event(.expense, "10", legs: [(setup.eur, "-10")], dates: setup.dates(setup.day(3)))
        let book = try setup.book([event])
        for period in [(3, 3), (20, 25)] {
            let range = try FinancialDateRange(start: setup.day(period.0), end: setup.day(period.1))
            let booking = try book.grossActivity(in: range, dateBasis: .bankBooking)
            #expect(!booking.isComplete)
            #expect(booking.missingDateEvents.map(\.id) == [event.id])
            #expect(try book.grossActivity(in: range).isComplete)
        }
    }

    @Test("The input manifest records the selected basis date or a missing marker", arguments: LedgerDateBasis.allCases)
    func manifestDates(_ basis: LedgerDateBasis) throws {
        let setup = try ActivitySetup()
        let full = try setup.event(
            .expense, "10", legs: [(setup.eur, "-10")], dates: setup.dates(setup.day(3), local: 4, booking: 5, value: 6)
        )
        let bare = try setup.event(.expense, "20", legs: [(setup.eur, "-20")], dates: setup.dates(setup.day(3)))
        let range = try FinancialDateRange(start: setup.day(1), end: setup.day(30))
        let activity = try setup.book([full, bare]).grossActivity(in: range, dateBasis: basis)
        let name = "\(basis.rawValue)Date"
        let fullDay = [LedgerDateBasis.financial: 3, .eventLocal: 4, .bankBooking: 5, .bankValue: 6][basis] ?? 0
        #expect(try manifestValues(activity, full) == [.date(name: name, value: setup.day(fullDay))])
        if basis == .financial {
            #expect(try manifestValues(activity, bare) == [.date(name: name, value: setup.day(3))])
        } else {
            let values = try manifestValues(activity, bare)
            #expect(values.count == 1)
            guard case .missing(let missingName, _) = values[0] else {
                Issue.record("expected a missing marker, got \(values)")
                return
            }
            #expect(missingName == name)
        }
    }

    private func manifestValues(_ activity: LedgerActivity, _ event: LedgerEvent) throws -> [CalculationInputValue] {
        let pointer = EntityPointer(ScopedReference<LedgerEvent>(spaceID: activity.spaceID, id: event.id))
        return try #require(activity.inputs.first { $0.reference == pointer }).values
    }
}

struct ClassificationRow: Sendable {
    let purpose: ComponentPurpose
    let signed: String
    let expenses: String
    let refunds: String
    let income: String
    var component: String?

    static let table: [ClassificationRow] = [
        .init(purpose: .expense, signed: "-10", expenses: "10", refunds: "0", income: "0"),
        .init(purpose: .fee, signed: "-2", expenses: "2", refunds: "0", income: "0"),
        .init(purpose: .retainedDeposit, signed: "0", expenses: "7", refunds: "0", income: "0", component: "7"),
        .init(purpose: .refund, signed: "4", expenses: "0", refunds: "4", income: "0"),
        .init(purpose: .income, signed: "100", expenses: "0", refunds: "0", income: "100"),
        .init(purpose: .interest, signed: "3", expenses: "0", refunds: "0", income: "3"),
        .init(purpose: .interest, signed: "-5", expenses: "5", refunds: "0", income: "0"),
    ]
}

private struct ActivitySetup {
    let fixture: LedgerFixture
    let accounts: [Account]
    let eur: AccountUnit
    let usd: AccountUnit
    let otherEur: AccountUnit

    init() throws {
        fixture = try LedgerFixture()
        let metadata = fixture.metadata
        let first = try Account(id: fixture.unit.account.id, metadata: metadata, name: "Synthetic one", type: .bank)
        let second = try Account(metadata: metadata, name: "Synthetic two", type: .bank)
        accounts = [first, second]
        eur = fixture.unit
        usd = try AccountUnit(
            metadata: metadata, account: .init(spaceID: metadata.spaceID, id: first.id), currency: .usd)
        otherEur = try AccountUnit(
            metadata: metadata, account: .init(spaceID: metadata.spaceID, id: second.id), currency: .eur)
    }

    func day(_ value: Int) -> FinancialDate {
        do { return try FinancialDate(year: 2026, month: 10, day: value) } catch { fatalError("invalid synthetic day") }
    }

    func dates(_ base: FinancialDate, local: Int? = nil, booking: Int? = nil, value: Int? = nil) throws -> DateRoles {
        let captured = try local.map { try CapturedLocalEvent(date: day($0), timeZoneIdentifier: "UTC") }
        return try DateRoles(
            financialDate: base, event: captured, bank: BankDateRoles(booking: booking.map(day), value: value.map(day)),
            recordedAt: Date(timeIntervalSince1970: 0))
    }

    func event(
        _ purpose: ComponentPurpose, _ amount: String, legs: [(AccountUnit, String)], dates: DateRoles,
        currency: Currency = .eur, state: LifecycleState = .active
    ) throws -> LedgerEvent {
        let metadata = try RecordMetadata.fixture(
            spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt, state: state)
        let component = try EventComponent(
            metadata: metadata, purpose: purpose, amount: Money(amount, currency: currency))
        let movements = try legs.map {
            try AccountMovement(
                metadata: metadata, component: .init(spaceID: metadata.spaceID, id: component.id), unit: $0.0,
                amount: Money($0.1, currency: currency))
        }
        return try LedgerEvent(
            metadata: metadata, dates: dates, content: .init(components: [component], movements: movements))
    }

    func book(_ events: [LedgerEvent]) throws -> LedgerBook {
        try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: accounts, units: [eur, usd, otherEur], events: events)
    }
}
