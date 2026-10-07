import Foundation
import Testing
import VeyrandiCore

struct CashRetentionMixedTransfersTests {
    @Test(arguments: [false, true])
    func mixedExchangeNeedsAnExplicitReviewedAllocation(reviewed: Bool) throws {
        let fixture = try FinancialEngineFixture()
        let metadata = fixture.metadata
        let currencies: [Currency] = [.usd, .eur, try Currency(code: "GBP", minorUnits: 2)]
        let accounts = try currencies.map { try Account(metadata: metadata, name: $0.code, type: .bank) }
        let units = try zip(accounts, currencies).map {
            try AccountUnit(metadata: metadata, account: .init(spaceID: metadata.spaceID, id: $0.id), currency: $1)
        }
        let usd = try #require(units.first)
        let eur = units[1]
        let gbp = units[2]
        let incoming = try [
            credit(fixture, unit: usd, day: fixture.day),
            credit(fixture, unit: eur, day: fixture.day.adding(days: 3)),
        ]
        let components = try currencies.map {
            try EventComponent(
                metadata: metadata, purpose: .transferPrincipal,
                amount: Money("100", currency: $0))
        }
        let movements = try zip(units, components).enumerated().map { index, pair in
            try AccountMovement(
                metadata: metadata, component: .init(spaceID: metadata.spaceID, id: pair.1.id), unit: pair.0,
                amount: Money(index == 2 ? "100" : "-100", currency: pair.0.currency))
        }
        let transfer = try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(financialDate: fixture.day.adding(days: 5), recordedAt: metadata.createdAt),
            content: LedgerEventContent(components: components, movements: movements))
        let expenseComponent = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("100", currency: gbp.currency))
        let expenseMovement = try AccountMovement(
            metadata: metadata,
            component: .init(spaceID: metadata.spaceID, id: expenseComponent.id), unit: gbp,
            amount: Money("-100", currency: gbp.currency))
        let cutoff = try fixture.day.adding(days: 7)
        let expense = try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(financialDate: cutoff, recordedAt: metadata.createdAt),
            content: LedgerEventContent(components: [expenseComponent], movements: [expenseMovement]))
        let openings = try units.map {
            try AccountOpening(
                metadata: metadata, unit: $0,
                amount: Money("0", currency: $0.currency), date: fixture.day)
        }
        let book = try LedgerBook(
            spaceID: metadata.spaceID, accounts: accounts, units: units, openings: openings,
            events: incoming + [transfer, expense])
        let context = try FinancialCalculationContext(basis: fixture.basis, cutoff: cutoff, reportingCurrency: .usd)
        let weights = try Dictionary(
            uniqueKeysWithValues: movements.map {
                ($0.id, try ExactRational(ExactDecimal($0.amount.isPositive ? "2" : "1")))
            })
        let result = try CashRetentionEngine.evaluate(
            read: CashRetentionRead(context: context, ledger: book), current: fixture.basis,
            request: CashRetentionRequest(
                window: FinancialDateRange(start: fixture.day, end: cutoff),
                transferWeights: reviewed ? weights : [:]))
        let summary = try #require(result.value?.summaries.first { $0.currency == gbp.currency })
        if reviewed {
            #expect(try summary.weightedAgeDays == ExactRational(ExactDecimal("5.5")))
            #expect(result.gaps.isEmpty)
        } else {
            #expect(summary.weightedAgeDays == nil)
            #expect(try summary.unknownConsumed.value == ExactRational(ExactDecimal("100")))
            #expect(!result.gaps.isEmpty)
        }
    }

    func credit(_ fixture: FinancialEngineFixture, unit: AccountUnit, day: FinancialDate) throws -> LedgerEvent {
        let money = try Money("100", currency: unit.currency)
        let component = try EventComponent(metadata: fixture.metadata, purpose: .income, amount: money)
        let movement = try AccountMovement(
            metadata: fixture.metadata,
            component: .init(spaceID: fixture.metadata.spaceID, id: component.id), unit: unit, amount: money)
        return try LedgerEvent(
            metadata: fixture.metadata, dates: DateRoles(financialDate: day, recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [component], movements: [movement]))
    }

    /// A cash unit with 100 received on day 1 and a same-currency transfer to a second unit.
    private func weightedBook(
        transferDay: Int = 3, state: LifecycleState = .active
    ) throws -> (book: CashRetentionBook, legs: [UUID]) {
        var book = try CashRetentionBook()
        let source = try book.addUnit()
        let target = try book.addUnit()
        let legs = [UUID(), UUID()]
        let transfer = try book.transfer(
            [(source, "-100", legs[0]), (target, "100", legs[1])], day: transferDay, state: state)
        book.events = try [book.event(.income, "100", unit: source, day: 1), transfer]
        return (book, legs)
    }

    private func evaluate(
        _ book: CashRetentionBook, legs: [UUID], window: ClosedRange<Int> = 0...10, cutoff: Int = 30
    ) throws -> FinancialCalculationResult<CashRetentionResult> {
        let weights = Dictionary(
            uniqueKeysWithValues: try legs.map { (EntityID<AccountMovement>($0), try ExactRational.decimal("1")) })
        return try book.evaluate(window: window, cutoff: cutoff) {
            try CashRetentionRequest(window: $0, transferWeights: weights)
        }
    }

    @Test func aUsedReviewedWeightAddsNoGap() throws {
        let (book, legs) = try weightedBook()
        let result = try evaluate(book, legs: legs)
        #expect(result.gaps.isEmpty)
    }

    @Test func weightsOfATrashedTransferAreReportedUnused() throws {
        let (book, legs) = try weightedBook(state: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        let result = try evaluate(book, legs: legs)
        for leg in legs { #expect(result.gaps.contains("unused transfer weight: " + leg.uuidString)) }
    }

    @Test func weightsOfATransferAfterTheWindowEndAreReportedUnused() throws {
        let (book, legs) = try weightedBook(transferDay: 20)
        let result = try evaluate(book, legs: legs)
        for leg in legs { #expect(result.gaps.contains("unused transfer weight: " + leg.uuidString)) }
    }

    @Test func aWeightForANonPrincipalMovementStillThrows() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit()
        let movementID = UUID()
        book.events = try [book.event(.income, "100", unit: unit, day: 1, movementID: movementID)]
        #expect(throws: DomainValidationError.self) {
            try evaluate(book, legs: [movementID])
        }
    }

    /// Two sources of 100 each (received on days 1 and 2) or one, spread over two destinations on day 3,
    /// then a spend of 60 from the first destination on day 5.
    private func splitBook(sources: Int) throws -> (book: CashRetentionBook, legs: [UUID]) {
        var book = try CashRetentionBook()
        let origins = try (0..<sources).map { _ in try book.addUnit() }
        let first = try book.addUnit()
        let second = try book.addUnit()
        let legs = (0..<(sources + 2)).map { _ in UUID() }
        var transferLegs: [(unit: AccountUnit, amount: String, id: UUID)] = []
        for (index, origin) in origins.enumerated() { transferLegs.append((origin, "-100", legs[index])) }
        let split = sources == 1 ? ["60", "40"] : ["120", "80"]
        transferLegs.append((first, split[0], legs[sources]))
        transferLegs.append((second, split[1], legs[sources + 1]))
        var events = try origins.enumerated().map { index, origin in
            try book.event(.income, "100", unit: origin, day: index + 1)
        }
        events.append(try book.transfer(transferLegs, day: 3))
        events.append(try book.event(.expense, sources == 1 ? "-60" : "-120", unit: first, day: 5))
        book.events = events
        return (book, legs)
    }

    @Test(arguments: [1, 2])
    func multiLegTransfersWithoutWeightsHaveAnUnknownAllocation(sources: Int) throws {
        let (book, _) = try splitBook(sources: sources)
        let result = try book.evaluate(window: 0...10)
        let summary = try #require(result.value?.summaries.first)
        #expect(summary.weightedAgeDays == nil)
        #expect(try summary.unknownConsumed.value == .decimal(sources == 1 ? "60" : "120"))
        #expect(result.gaps.contains { $0.hasPrefix("unavailable transfer origin allocation") })
    }

    @Test func aSplitTransferWithCompleteWeightsKeepsKnownAges() throws {
        let (book, legs) = try splitBook(sources: 1)
        let amounts = ["100", "60", "40"]
        let weights = Dictionary(
            uniqueKeysWithValues: try zip(legs, amounts).map {
                (EntityID<AccountMovement>($0), try ExactRational.decimal($1))
            })
        let result = try book.evaluate(window: 0...10) {
            try CashRetentionRequest(window: $0, transferWeights: weights)
        }
        let summary = try #require(result.value?.summaries.first)
        #expect(try summary.weightedAgeDays == .decimal("4"))
        #expect(try summary.unknownConsumed.value == .decimal("0"))
        #expect(result.gaps.isEmpty)
    }

    /// Two sources received on days 1 and 2, split by reviewed weights over two destinations on day 3, then a
    /// spend of 60 from the first destination on day 5. `order` assigns four sorted identifiers to the legs
    /// in the order source 1, source 2, destination 1, destination 2.
    @Test(arguments: [[0, 1, 2, 3], [1, 0, 3, 2], [2, 3, 0, 1], [3, 2, 1, 0], [0, 3, 1, 2]])
    func weightedLegsShareSourceLotsInProportionWhateverTheirIdentifiers(order: [Int]) throws {
        let identifiers = (1...4).map { UUID(uuidString: "00000000-0000-0000-0000-00000000000\($0)") ?? UUID() }
        let legs = order.map { identifiers[$0] }
        var book = try CashRetentionBook()
        let firstSource = try book.addUnit()
        let secondSource = try book.addUnit()
        let firstTarget = try book.addUnit()
        let secondTarget = try book.addUnit()
        let amounts = ["-100", "-100", "120", "80"]
        let transfer = try book.transfer(
            [
                (firstSource, amounts[0], legs[0]), (secondSource, amounts[1], legs[1]),
                (firstTarget, amounts[2], legs[2]), (secondTarget, amounts[3], legs[3]),
            ], day: 3)
        book.events = try [
            book.event(.income, "100", unit: firstSource, day: 1),
            book.event(.income, "100", unit: secondSource, day: 2),
            transfer,
            book.event(.expense, "-60", unit: firstTarget, day: 5),
        ]
        let weights = Dictionary(
            uniqueKeysWithValues: try zip(legs, amounts).map {
                (EntityID<AccountMovement>($0), try ExactRational.decimal($1.replacingOccurrences(of: "-", with: "")))
            })
        let result = try book.evaluate(window: 0...10) {
            try CashRetentionRequest(window: $0, transferWeights: weights)
        }
        let summary = try #require(result.value?.summaries.first)
        // Each destination gets its share of every source lot, oldest first, so 60 spent is the older lot.
        #expect(try summary.weightedAgeDays == .decimal("4"))
        #expect(try summary.unknownConsumed.value == .decimal("0"))
        #expect(try summary.retained.value == .decimal("140"))
        #expect(result.gaps.isEmpty)
    }
}
