import Foundation
import Testing
import VeyrandiCore

@Suite("Cash retention transfer edges")
struct CashRetentionTransferEdgeTests {
    /// One side of a cross-space transfer: a single principal movement on `unit`. `amount` is signed.
    private func side(
        _ book: CashRetentionBook, _ amount: String, unit: AccountUnit, day: Int
    ) throws -> LedgerEvent {
        let metadata = try book.metadata()
        let money = try Money(amount, currency: unit.currency)
        let principal = try EventComponent(
            metadata: metadata, purpose: .transferPrincipal, amount: money.isNegative ? money.negated() : money)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: book.space, id: principal.id), unit: unit, amount: money)
        return try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(financialDate: book.date(day), recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [principal], movements: [movement],
                annotations: .init(
                    transferTopology: .bilateralSide(
                        correlation: .init(), direction: money.isNegative ? .outgoing : .incoming))))
    }

    /// One event with a separate principal component for each pair of legs. Each pair is signed and sums to zero.
    private func pairedTransfer(
        _ book: CashRetentionBook, _ pairs: [(from: AccountUnit, to: AccountUnit, amount: String)], day: Int
    ) throws -> LedgerEvent {
        let metadata = try book.metadata()
        var components: [EventComponent] = []
        var movements: [AccountMovement] = []
        for pair in pairs {
            let money = try Money(pair.amount, currency: pair.from.currency)
            let component = try EventComponent(metadata: metadata, purpose: .transferPrincipal, amount: money)
            let reference = ScopedReference<EventComponent>(spaceID: book.space, id: component.id)
            components.append(component)
            movements.append(
                try AccountMovement(metadata: metadata, component: reference, unit: pair.from, amount: money.negated()))
            movements.append(
                try AccountMovement(metadata: metadata, component: reference, unit: pair.to, amount: money))
        }
        return try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(financialDate: book.date(day), recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: components, movements: movements))
    }

    @Test("Cross-space transfer sides have no origin allocation and move cash with an unknown origin")
    func crossSpaceSides() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit()
        let incoming = try side(book, "30", unit: unit, day: 2)
        let outgoing = try side(book, "-40", unit: unit, day: 3)
        book.events = [
            try book.event(.income, "100", unit: unit, day: 1), incoming, outgoing,
            try book.event(.expense, "-80", unit: unit, day: 5),
        ]
        let result = try book.evaluate(window: 0...10)
        let summary = try #require(result.value?.summaries.first)
        // The outgoing side takes 40 of the day 1 receipt; the spend takes its other 60 and 20 of the incoming side.
        #expect(try summary.knownConsumed.value == .decimal("60"))
        #expect(try summary.weightedAgeDays == .decimal("4"))
        #expect(try summary.unknownConsumed.value == .decimal("20"))
        #expect(try summary.retained.value == .decimal("10"))
        for event in [incoming, outgoing] {
            #expect(result.gaps.contains("unavailable transfer origin allocation: " + event.id.rawValue.uuidString))
        }
    }

    /// A source with 100 received on day 1, split over two destinations (60 and 40) on day 3.
    private func splitBook() throws -> (book: CashRetentionBook, legs: [UUID]) {
        var book = try CashRetentionBook()
        let source = try book.addUnit()
        let first = try book.addUnit()
        let second = try book.addUnit()
        let legs = [UUID(), UUID(), UUID()]
        book.events = [
            try book.event(.income, "100", unit: source, day: 1),
            try book.transfer([(source, "-100", legs[0]), (first, "60", legs[1]), (second, "40", legs[2])], day: 3),
        ]
        return (book, legs)
    }

    private func weights(_ legs: [UUID], _ amounts: [String]) throws -> [EntityID<AccountMovement>: ExactRational] {
        Dictionary(
            uniqueKeysWithValues: try zip(legs, amounts).map { (EntityID<AccountMovement>($0), try .decimal($1)) })
    }

    @Test("Reviewed weights for only some legs of a transfer are refused")
    func incompleteWeights() throws {
        let (book, legs) = try splitBook()
        let partial = try weights(Array(legs.prefix(2)), ["100", "60"])
        #expect(throws: DomainValidationError.invalidValue("incomplete transfer weights")) {
            try book.evaluate(window: 0...10) { try CashRetentionRequest(window: $0, transferWeights: partial) }
        }
    }

    @Test("Reviewed weights that send more or less than they receive are refused")
    func unbalancedWeights() throws {
        let (book, legs) = try splitBook()
        for amounts in [["100", "60", "60"], ["100", "50", "40"]] {
            let reviewed = try weights(legs, amounts)
            #expect(throws: DomainValidationError.invalidValue("unbalanced cash transfer weights")) {
                try book.evaluate(window: 0...10) { try CashRetentionRequest(window: $0, transferWeights: reviewed) }
            }
        }
    }

    @Test("One event with a one-to-one pair in each of two currencies keeps the known receipt ages without weights")
    func samePairInTwoCurrencies() throws {
        var book = try CashRetentionBook()
        let dollars = try book.addUnit()
        let dollarTarget = try book.addUnit()
        let euros = try book.addUnit(currency: .eur)
        let euroTarget = try book.addUnit(currency: .eur)
        let transfer = try pairedTransfer(
            book, [(dollars, dollarTarget, "100"), (euros, euroTarget, "50")], day: 3)
        book.events = [
            try book.event(.income, "100", unit: dollars, day: 1),
            try book.event(.income, "50", unit: euros, day: 2),
            transfer,
            try book.event(.expense, "-70", unit: dollarTarget, day: 5),
            try book.event(.expense, "-50", unit: euroTarget, day: 7),
        ]
        let result = try book.evaluate(window: 0...10)
        let summaries = try #require(result.value?.summaries)
        let usd = try #require(summaries.first { $0.currency == .usd })
        let eur = try #require(summaries.first { $0.currency == .eur })
        #expect(try usd.knownConsumed.value == .decimal("70"))
        #expect(try usd.weightedAgeDays == .decimal("4"))
        #expect(try usd.retained.value == .decimal("30"))
        #expect(try eur.knownConsumed.value == .decimal("50"))
        #expect(try eur.weightedAgeDays == .decimal("5"))
        #expect(try usd.unknownConsumed.value == .decimal("0"))
        #expect(try eur.unknownConsumed.value == .decimal("0"))
        #expect(!result.gaps.contains { $0.hasPrefix("unavailable transfer origin allocation") })
    }

    @Test("Cash moved in from a card account has an unknown origin, and older cash is still spent first")
    func transferFromAnUntrackedAccount() throws {
        var book = try CashRetentionBook()
        let card = try book.addUnit(type: .credit, opening: nil)
        let bank = try book.addUnit()
        let legs = [UUID(), UUID()]
        let spend = UUID()
        book.events = [
            try book.event(.income, "50", unit: bank, day: 1),
            try book.transfer([(card, "-100", legs[0]), (bank, "100", legs[1])], day: 3),
            try book.event(.expense, "-120", unit: bank, day: 5, movementID: spend),
        ]
        let result = try book.evaluate(window: 0...10)
        let summaries = try #require(result.value?.summaries)
        #expect(summaries.count == 1)
        let summary = try #require(summaries.first)
        #expect(try summary.knownConsumed.value == .decimal("50"))
        #expect(try summary.weightedAgeDays == .decimal("4"))
        #expect(try summary.unknownConsumed.value == .decimal("70"))
        #expect(try summary.retained.value == .decimal("30"))
        #expect(result.gaps.contains("unknown consumption origin: " + spend.uuidString))
        #expect(!result.gaps.contains { $0.hasPrefix("unavailable transfer origin allocation") })
        #expect(result.value?.remaining.allSatisfy { $0.unit.id == bank.id } == true)
    }
}
