import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// The balance history of an account unit is the balance on each day from its opening date to today. Every
/// expected value below is calculated by hand from the amounts of the test, not taken from the mockup fixture.
struct NativeBalanceHistoryTests {
    @Test func oneMonthOfBalancesHasADailyPointAndTheOpeningLowestAndLatestRows() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "2000.00", on: (9, 1), events: [try fixture.expense("50.00", 9, 10)])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.state == .history)
        #expect(history.currency == .eur)
        #expect(history.points.count == 24)
        #expect(history.points.map(\.day) == (try (1...24).map { try fixture.day(9, $0) }))
        #expect(try history.points.prefix(9).allSatisfy { $0.balance == (try fixture.eur("2000.00")) })
        #expect(try history.points.suffix(15).allSatisfy { $0.balance == (try fixture.eur("1950.00")) })
        #expect(history.points.prefix(9).allSatisfy { abs($0.plotted - 2000) < 1e-9 })
        #expect(history.points.suffix(15).allSatisfy { abs($0.plotted - 1950) < 1e-9 })
        #expect(history.points.allSatisfy { $0.isCurrent })
        #expect(history.opening?.day == (try fixture.day(9, 1)))
        #expect(history.opening?.balance == (try fixture.eur("2000.00")))
        #expect(history.lowest?.day == (try fixture.day(9, 10)))
        #expect(history.lowest?.balance == (try fixture.eur("1950.00")))
        #expect(history.latest?.day == (try fixture.day(9, 24)))
        #expect(history.latest?.balance == (try fixture.eur("1950.00")))
        #expect(!history.hasNegativeBalance)
    }

    @Test func theLastPointEqualsTheBalanceOfTheLedger() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(
            opening: "2000.00", on: (9, 1),
            events: [
                try fixture.expense("50.00", 9, 10), try fixture.income("100.00", 9, 15),
                try fixture.expense("12.34", 9, 20), try fixture.expense("0.66", 9, 20),
            ])
        let today = try fixture.day(9, 24)
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: today)
        let read = try book.balance(for: fixture.reference, asOf: today)
        guard case .anchored(let money) = read.basis else {
            Issue.record("The ledger has no anchored balance")
            return
        }
        #expect(history.latest?.balance == money)
        #expect(history.points.last?.balance == money)
        #expect(money == (try fixture.eur("2037.00")))
    }

    @Test func aDayWithSeveralMovementsIsOnePointWithTheirSum() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(
            opening: "100.00", on: (9, 1),
            events: [try fixture.expense("12.34", 9, 3), try fixture.expense("0.66", 9, 3)]
        )
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 4))
        #expect(history.points.count == 4)
        #expect(try history.points.map(\.balance) == ["100.00", "100.00", "87.00", "87.00"].map(fixture.eur))
        #expect(history.lowest?.day == (try fixture.day(9, 3)))
    }

    @Test func anIncomeAfterTheExpenseKeepsTheLowestAndRaisesTheLatest() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(
            opening: "2000.00", on: (9, 1),
            events: [try fixture.expense("50.00", 9, 10), try fixture.income("100.00", 9, 15)])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.points.count == 24)
        #expect(history.points[13].balance == (try fixture.eur("1950.00")))
        #expect(history.points[14].balance == (try fixture.eur("2050.00")))
        #expect(history.lowest?.day == (try fixture.day(9, 10)))
        #expect(history.lowest?.balance == (try fixture.eur("1950.00")))
        #expect(history.latest?.day == (try fixture.day(9, 24)))
        #expect(history.latest?.balance == (try fixture.eur("2050.00")))
        #expect(history.opening?.balance == (try fixture.eur("2000.00")))
    }

    @Test func theLowestBalanceIsOnTheFirstDayThatReachesIt() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(
            opening: "2000.00", on: (9, 1),
            events: [
                try fixture.expense("100.00", 9, 5), try fixture.income("100.00", 9, 8),
                try fixture.expense("100.00", 9, 12),
            ])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.lowest?.balance == (try fixture.eur("1900.00")))
        #expect(history.lowest?.day == (try fixture.day(9, 5)))
        #expect(history.latest?.balance == (try fixture.eur("1900.00")))
    }

    @Test func aNegativeBalanceIsPlottedBelowZeroAndIsTheLowest() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "100.00", on: (9, 1), events: [try fixture.expense("150.00", 9, 3)])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 5))
        #expect(history.points.count == 5)
        #expect(history.points[2].balance == (try fixture.eur("-50.00")))
        #expect(abs(history.points[2].plotted - -50) < 1e-9)
        #expect(history.lowest?.balance == (try fixture.eur("-50.00")))
        #expect(history.lowest?.day == (try fixture.day(9, 3)))
        #expect(history.hasNegativeBalance)
    }

    @Test func aBalanceOfZeroIsNotNegativeAndAnEmptyHistoryHasNoNegativeBalance() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "100.00", on: (9, 1), events: [try fixture.expense("100.00", 9, 3)])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 5))
        #expect(history.lowest?.balance.isZero == true)
        #expect(!history.hasNegativeBalance)
        #expect(!NativeBalanceHistory(points: []).hasNegativeBalance)
    }

    @Test func onlyTheMonthOfTodayIsTheCurrentPeriod() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "500.00", on: (8, 20), events: [])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.points.count == 36)
        #expect(history.points.filter { !$0.isCurrent }.count == 12)
        #expect(history.points.filter(\.isCurrent).count == 24)
        #expect(history.points.first { $0.isCurrent }?.day == (try fixture.day(9, 1)))
        #expect(history.points.last { !$0.isCurrent }?.day == (try fixture.day(8, 31)))
        #expect(history.points.first?.day == (try fixture.day(8, 20)))
    }

    @Test func theSameMonthOfAnEarlierYearIsNotTheCurrentPeriod() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "500.00", on: (9, 30), events: [], year: 2025)
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 2))
        #expect(history.points.first?.day == (try FinancialDate(year: 2025, month: 9, day: 30)))
        #expect(history.points.first?.isCurrent == false)
        #expect(history.points.count == 338)
        #expect(history.points.filter(\.isCurrent).map(\.day) == (try [1, 2].map { try fixture.day(9, $0) }))
        #expect(history.points.last { !$0.isCurrent }?.day == (try fixture.day(8, 31)))
    }

    @Test func aUnitOpenedTodayHasOnePointAndNoHistory() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "2000.00", on: (9, 24), events: [])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.points.count == 1)
        #expect(history.state == .noHistory)
        #expect(history.points.first?.balance == (try fixture.eur("2000.00")))
        #expect(history.points.first?.isCurrent == true)
    }

    @Test func aUnitThatOpensAfterTodayHasNoPointsAndNoHistory() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "2000.00", on: (9, 25), events: [])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.points.isEmpty)
        #expect(history.state == .noHistory)
        #expect(history.opening == nil)
        #expect(history.lowest == nil)
        #expect(history.latest == nil)
        #expect(history.currency == nil)
    }

    @Test func aUnitWithoutAnOpeningHasNoPointsAndNoHistory() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try LedgerBook(spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.points.isEmpty)
        #expect(history.state == .noHistory)
    }

    @Test func aTrashedExpenseDoesNotChangeTheSeries() throws {
        let fixture = try BalanceHistoryFixture()
        let kept = try fixture.expense("50.00", 9, 10)
        let removed = try fixture.expense("300.00", 9, 12)
        let without = try fixture.book(opening: "2000.00", on: (9, 1), events: [kept])
        let before = try fixture.book(opening: "2000.00", on: (9, 1), events: [kept, removed])
        let today = try fixture.day(9, 24)
        let withRemoved = try NativeBalanceHistory.make(book: before, unit: fixture.reference, today: today)
        #expect(withRemoved.latest?.balance == (try fixture.eur("1650.00")))
        let after = try fixture.trashing(removed, in: before)
        #expect(after.events.contains { !$0.metadata.state.hasFinancialEffect })
        let expected = try NativeBalanceHistory.make(book: without, unit: fixture.reference, today: today)
        let actual = try NativeBalanceHistory.make(book: after, unit: fixture.reference, today: today)
        #expect(actual == expected)
        #expect(actual.lowest?.balance == (try fixture.eur("1950.00")))
        #expect(actual.latest?.balance == (try fixture.eur("1950.00")))
    }

    @Test func recordsOutsideTheWindowAndOfOtherUnitsDoNotChangeTheSeries() throws {
        let fixture = try BalanceHistoryFixture()
        let events = [
            try fixture.expense("50.00", 9, 10), try fixture.expense("999.00", 8, 31),
            try fixture.expense("777.00", 9, 25), try fixture.expense("33.00", 9, 5, other: true),
        ]
        let book = try fixture.book(opening: "2000.00", on: (9, 1), events: events, withOtherUnit: true)
        let today = try fixture.day(9, 24)
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: today)
        #expect(history.points.count == 24)
        #expect(history.opening?.balance == (try fixture.eur("2000.00")))
        #expect(history.latest?.balance == (try fixture.eur("1950.00")))
        let other = try NativeBalanceHistory.make(book: book, unit: fixture.otherReference, today: today)
        #expect(other.opening?.balance == (try fixture.eur("700.00")))
        #expect(other.latest?.balance == (try fixture.eur("667.00")))
        #expect(other.lowest?.day == (try fixture.day(9, 5)))
    }

    @Test func aTrashedOpeningLeavesNoHistory() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "2000.00", on: (9, 1), events: [], trashedOpening: true)
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.points.isEmpty)
        #expect(history.state == .noHistory)
    }

    @Test func anExpenseOnTheOpeningDateMovesTheFirstPointButNotTheOpeningRow() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "2000.00", on: (9, 1), events: [try fixture.expense("30.00", 9, 1)])
        let today = try fixture.day(9, 3)
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: today)
        #expect(history.points.count == 3)
        #expect(try history.points.map(\.balance) == ["1970.00", "1970.00", "1970.00"].map(fixture.eur))
        // The opening balance belongs to the start of its day, before any movement of that day.
        #expect(history.opening?.day == (try fixture.day(9, 1)))
        #expect(history.opening?.balance == (try fixture.eur("2000.00")))
        #expect(history.lowest?.day == (try fixture.day(9, 1)))
        #expect(history.lowest?.balance == (try fixture.eur("1970.00")))
        let read = try book.balance(for: fixture.reference, asOf: today)
        guard case .anchored(let money) = read.basis else {
            Issue.record("The ledger has no anchored balance")
            return
        }
        #expect(history.latest?.balance == money)
        #expect(history.latest?.day == today)
    }

    @Test func aDepositOnTheOpeningDateRaisesTheFirstPointButNotTheOpeningRow() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "2000.00", on: (9, 1), events: [try fixture.income("100.00", 9, 1)])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 3))
        #expect(try history.points.map(\.balance) == ["2100.00", "2100.00", "2100.00"].map(fixture.eur))
        #expect(history.opening?.balance == (try fixture.eur("2000.00")))
        #expect(history.opening?.day == (try fixture.day(9, 1)))
        #expect(history.lowest?.balance == (try fixture.eur("2100.00")))
        #expect(history.latest?.balance == (try fixture.eur("2100.00")))
    }

    @Test func aHundredYearsHaveOnePointForEachDayAndOnlyTheMonthOfTodayIsCurrent() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "500.00", on: (9, 24), events: [], year: 1926)
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        // 100 years of 365 days and the 25 leap days of 1928 through 2024, and the day of the opening itself.
        #expect(history.points.count == 36_526)
        #expect(history.points.first?.day == (try FinancialDate(year: 1926, month: 9, day: 24)))
        #expect(history.points.filter(\.isCurrent).count == 24)
        #expect(history.latest?.balance == (try fixture.eur("500.00")))
    }

    @Test func anExpenseOnTodayIsInTheLatestPointOnly() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "2000.00", on: (9, 1), events: [try fixture.expense("50.00", 9, 24)])
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: try fixture.day(9, 24))
        #expect(history.points.count == 24)
        #expect(history.points[22].balance == (try fixture.eur("2000.00")))
        #expect(history.points[23].balance == (try fixture.eur("1950.00")))
        #expect(history.lowest?.day == (try fixture.day(9, 24)))
        #expect(history.latest?.balance == (try fixture.eur("1950.00")))
    }

    @Test func aTrashedFirstOpeningGivesWayToTheEffectiveOne() throws {
        let fixture = try BalanceHistoryFixture()
        let trashed = try fixture.opening("1000.00", on: (8, 20), trashed: true)
        let effective = try fixture.opening("2000.00", on: (9, 1))
        let book = try fixture.book(openings: [trashed, effective], events: [try fixture.expense("50.00", 9, 10)])
        let today = try fixture.day(9, 24)
        let history = try NativeBalanceHistory.make(book: book, unit: fixture.reference, today: today)
        #expect(history.points.count == 24)
        #expect(history.points.first?.day == (try fixture.day(9, 1)))
        #expect(history.opening?.balance == (try fixture.eur("2000.00")))
        #expect(history.opening?.day == (try fixture.day(9, 1)))
        let read = try book.balance(for: fixture.reference, asOf: today)
        guard case .anchored(let money) = read.basis else {
            Issue.record("The ledger has no anchored balance")
            return
        }
        #expect(history.latest?.balance == money)
        #expect(money == (try fixture.eur("1950.00")))
    }

    @Test func aUnitThatIsNotInTheBookFailsLikeTheBalanceDoes() throws {
        let fixture = try BalanceHistoryFixture()
        let book = try fixture.book(opening: "2000.00", on: (9, 1), events: [])
        let missing = ScopedReference<AccountUnit>(spaceID: fixture.space, id: EntityID())
        #expect(throws: DomainValidationError.self) {
            try NativeBalanceHistory.make(book: book, unit: missing, today: try fixture.day(9, 24))
        }
    }

    @Test func pointsThatAreGivenDirectlyAreOrderedAndDeriveTheSameRows() throws {
        let fixture = try BalanceHistoryFixture()
        let points = try [(9, 3, "30.00"), (9, 1, "10.00"), (9, 2, "5.00")].map { month, day, amount in
            NativeBalanceHistoryPoint(
                day: try fixture.day(month, day), balance: try fixture.eur(amount), isCurrent: true)
        }
        let history = NativeBalanceHistory(points: points)
        #expect(history.points.map(\.day) == (try [1, 2, 3].map { try fixture.day(9, $0) }))
        #expect(history.state == .history)
        #expect(history.opening?.balance == (try fixture.eur("10.00")))
        #expect(history.lowest?.balance == (try fixture.eur("5.00")))
        #expect(history.latest?.balance == (try fixture.eur("30.00")))
        #expect(NativeBalanceHistory(points: []).state == .noHistory)
    }
}

/// One EUR unit with an opening and optional EUR records, in the space of a synthetic book. The unit is
/// `unit`; `otherUnit` is a second unit of another account with an opening of EUR 700.00 on 1 September.
private struct BalanceHistoryFixture {
    let space = SpaceID()
    let instant = Date(timeIntervalSince1970: 1_790_208_000)
    let metadata: RecordMetadata
    let account: Account
    let unit: AccountUnit
    let otherAccount: Account
    let otherUnit: AccountUnit

    init() throws {
        metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        account = try Account(metadata: metadata, name: "Everyday", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        otherAccount = try Account(metadata: metadata, name: "Savings", type: .savings)
        otherUnit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: space, id: otherAccount.id), currency: .eur)
    }

    var reference: ScopedReference<AccountUnit> { .init(spaceID: space, id: unit.id) }
    var otherReference: ScopedReference<AccountUnit> { .init(spaceID: space, id: otherUnit.id) }

    func day(_ month: Int, _ day: Int, year: Int = 2026) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    func book(
        opening amount: String, on date: (Int, Int), events: [LedgerEvent], year: Int = 2026,
        withOtherUnit: Bool = false, trashedOpening: Bool = false
    ) throws -> LedgerBook {
        let openingMetadata =
            trashedOpening
            ? try RecordMetadata(
                spaceID: space, createdAt: instant, updatedAt: instant, state: .trashed(removedAt: instant))
            : metadata
        let primary = try AccountOpening(
            metadata: openingMetadata, unit: unit, amount: eur(amount), date: day(date.0, date.1, year: year))
        var openings = [primary]
        if withOtherUnit {
            openings.append(
                try AccountOpening(metadata: metadata, unit: otherUnit, amount: eur("700.00"), date: day(9, 1)))
        }
        return try LedgerBook(
            spaceID: space, accounts: withOtherUnit ? [account, otherAccount] : [account],
            units: withOtherUnit ? [unit, otherUnit] : [unit], openings: openings, events: events)
    }

    /// An opening of the primary unit with EUR `amount` on `date` of 2026, effective or trashed.
    func opening(_ amount: String, on date: (Int, Int), trashed: Bool = false) throws -> AccountOpening {
        let openingMetadata =
            trashed
            ? try RecordMetadata(
                spaceID: space, createdAt: instant, updatedAt: instant, state: .trashed(removedAt: instant))
            : metadata
        return try AccountOpening(
            metadata: openingMetadata, unit: unit, amount: eur(amount), date: day(date.0, date.1))
    }

    /// A book of the primary unit with exactly these openings.
    func book(openings: [AccountOpening], events: [LedgerEvent]) throws -> LedgerBook {
        try LedgerBook(
            spaceID: space, accounts: [account], units: [unit], openings: openings, events: events)
    }

    /// An outgoing expense of EUR `amount` on `month` and `day` of 2026.
    func expense(_ amount: String, _ month: Int, _ day: Int, other: Bool = false) throws -> LedgerEvent {
        try event(amount, month, day, purpose: .expense, sign: -1, other: other)
    }

    /// An incoming income of EUR `amount` on `month` and `day` of 2026.
    func income(_ amount: String, _ month: Int, _ day: Int) throws -> LedgerEvent {
        try event(amount, month, day, purpose: .income, sign: 1, other: false)
    }

    /// The book after the command that moves `event` to the trash, as the app does; the event stays in the
    /// book with its state trashed.
    func trashing(_ event: LedgerEvent, in book: LedgerBook) throws -> LedgerBook {
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "trash-event",
                expectedRevisions: [.init(target: .event(.init(spaceID: space, id: event.id)), revision: .initial)]),
            operations: [.trashEvents([event.id])], authorDeviceID: UUID())
        return try book.applying(command, at: instant.addingTimeInterval(60)).book
    }

    private func event(
        _ amount: String, _ month: Int, _ day: Int, purpose: ComponentPurpose, sign: Int, other: Bool
    ) throws -> LedgerEvent {
        let money = try eur(amount)
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: money)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: space, id: component.id),
            unit: other ? otherUnit : unit, amount: sign < 0 ? money.negated() : money)
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: self.day(month, day), recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
    }
}
