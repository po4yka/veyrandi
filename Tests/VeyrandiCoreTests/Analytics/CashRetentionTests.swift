import Foundation
import Testing
import VeyrandiCore

struct CashRetentionTests {
    @Test func sevenDayReceiptAgeIsMeasured() throws {
        let fixture = try FinancialEngineFixture()
        let income = try receipt(fixture, "100", on: fixture.day)
        let spendDay = try fixture.day.adding(days: 7)
        let expense = try fixture.expense("60", on: spendDay)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit,
            amount: Money("0", currency: .usd), date: fixture.day)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [opening], events: [income, expense])
        let context = try FinancialCalculationContext(basis: fixture.basis, cutoff: spendDay, reportingCurrency: .usd)
        let result = try CashRetentionEngine.evaluate(
            read: CashRetentionRead(context: context, ledger: book),
            current: fixture.basis,
            request: CashRetentionRequest(window: FinancialDateRange(start: fixture.day, end: spendDay)))
        #expect(try result.value?.summaries.first?.weightedAgeDays == ExactRational(ExactDecimal("7")))
        #expect(try result.value?.summaries.first?.retained.value == ExactRational(ExactDecimal("40")))
    }

    func receipt(_ fixture: FinancialEngineFixture, _ amount: String, on date: FinancialDate) throws -> LedgerEvent {
        let money = try Money(amount, currency: fixture.unit.currency)
        let component = try EventComponent(metadata: fixture.metadata, purpose: .income, amount: money)
        let movement = try AccountMovement(
            metadata: fixture.metadata,
            component: .init(spaceID: fixture.metadata.spaceID, id: component.id), unit: fixture.unit, amount: money)
        return try LedgerEvent(
            metadata: fixture.metadata,
            dates: DateRoles(financialDate: date, recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [component], movements: [movement]))
    }
    @Test(arguments: [Currency.usd, .eur])
    func transferPreservesReceiptAgeInsteadOfResettingIt(currency: Currency) throws {
        let fixture = try FinancialEngineFixture()
        let otherAccount = try Account(metadata: fixture.metadata, name: "Savings", type: .savings)
        let otherUnit = try AccountUnit(
            metadata: fixture.metadata,
            account: .init(spaceID: fixture.metadata.spaceID, id: otherAccount.id), currency: currency)
        let principal = try EventComponent(
            metadata: fixture.metadata, purpose: .transferPrincipal, amount: Money("100", currency: .usd))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: principal.id)
        let acceptedRate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur),
            rate: ExactDecimal("0.9"), provenance: RateProvenance(source: "accepted", date: fixture.day.adding(days: 5))
        )
        let transfer = try LedgerEvent(
            metadata: fixture.metadata,
            dates: DateRoles(financialDate: fixture.day.adding(days: 5), recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(
                components: [principal],
                movements: [
                    AccountMovement(
                        metadata: fixture.metadata, component: reference, unit: fixture.unit,
                        amount: Money("-100", currency: .usd)),
                    AccountMovement(
                        metadata: fixture.metadata, component: reference, unit: otherUnit,
                        amount: Money(currency == .usd ? "100" : "90", currency: currency)),
                ],
                annotations: LedgerEventAnnotations(conversionRates: currency == .usd ? [] : [acceptedRate])))
        let expenseComponent = try EventComponent(
            metadata: fixture.metadata, purpose: .expense, amount: Money("60", currency: currency))
        let expenseMovement = try AccountMovement(
            metadata: fixture.metadata,
            component: .init(spaceID: fixture.metadata.spaceID, id: expenseComponent.id), unit: otherUnit,
            amount: Money("-60", currency: currency))
        let expense = try LedgerEvent(
            metadata: fixture.metadata,
            dates: DateRoles(financialDate: fixture.day.adding(days: 7), recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [expenseComponent], movements: [expenseMovement]))
        let openings = try [fixture.unit, otherUnit].map {
            try AccountOpening(
                metadata: fixture.metadata, unit: $0, amount: Money("0", currency: $0.currency), date: fixture.day)
        }
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account, otherAccount],
            units: [fixture.unit, otherUnit], openings: openings,
            events: [receipt(fixture, "100", on: fixture.day), transfer, expense])
        let cutoff = try fixture.day.adding(days: 7)
        let context = try FinancialCalculationContext(basis: fixture.basis, cutoff: cutoff, reportingCurrency: .usd)
        let result = try CashRetentionEngine.evaluate(
            read: CashRetentionRead(context: context, ledger: book),
            current: fixture.basis,
            request: CashRetentionRequest(window: FinancialDateRange(start: fixture.day, end: cutoff)))
        #expect(try result.value?.summaries.first?.weightedAgeDays == ExactRational(ExactDecimal("7")))
        #expect(result.value?.consumed.count == 1)
        #expect(result.gaps.isEmpty)
    }

    @Test func fifoWeightsEachReceiptFragmentExactly() throws {
        let fixture = try FinancialEngineFixture()
        let cutoff = try fixture.day.adding(days: 7)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit,
            amount: Money("0", currency: .usd), date: fixture.day)
        let events = try [
            receipt(fixture, "100", on: fixture.day), receipt(fixture, "50", on: fixture.day.adding(days: 5)),
            fixture.expense("120", on: cutoff),
        ]
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [opening], events: events)
        let context = try FinancialCalculationContext(basis: fixture.basis, cutoff: cutoff, reportingCurrency: .usd)
        let result = try CashRetentionEngine.evaluate(
            read: CashRetentionRead(context: context, ledger: book),
            current: fixture.basis,
            request: CashRetentionRequest(window: FinancialDateRange(start: fixture.day, end: cutoff)))
        #expect(
            try result.value?.summaries.first?.weightedAgeDays
                == ExactRational(
                    numerator: ExactDecimal("37"), denominator: ExactDecimal("6")))
        #expect(try result.value?.summaries.first?.retained.value == ExactRational(ExactDecimal("30")))
        #expect(result.value?.consumed.map(\.ageDays) == [7, 2])
    }

    @Test func openingOriginIsUnknownAndAnotherAccountCannotSupplyReceipt() throws {
        let fixture = try FinancialEngineFixture()
        let otherAccount = try Account(metadata: fixture.metadata, name: "Other", type: .bank)
        let other = try AccountUnit(
            metadata: fixture.metadata,
            account: .init(spaceID: fixture.metadata.spaceID, id: otherAccount.id), currency: .usd)
        let openings = try [
            fixture.opening,
            AccountOpening(
                metadata: fixture.metadata, unit: other, amount: Money("0", currency: .usd), date: fixture.day),
        ]
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .expense, amount: Money("100", currency: .usd))
        let expenseMovement = try AccountMovement(
            metadata: fixture.metadata,
            component: .init(spaceID: fixture.metadata.spaceID, id: component.id), unit: other,
            amount: Money("-100", currency: .usd))
        let expense = try LedgerEvent(
            metadata: fixture.metadata,
            dates: DateRoles(financialDate: fixture.day.adding(days: 7), recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [component], movements: [expenseMovement]))
        let cutoff = try fixture.day.adding(days: 7)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account, otherAccount],
            units: [fixture.unit, other], openings: openings,
            events: [receipt(fixture, "100", on: fixture.day), expense])
        let context = try FinancialCalculationContext(basis: fixture.basis, cutoff: cutoff, reportingCurrency: .usd)
        let result = try CashRetentionEngine.evaluate(
            read: CashRetentionRead(context: context, ledger: book),
            current: fixture.basis,
            request: CashRetentionRequest(window: FinancialDateRange(start: fixture.day, end: cutoff)))
        #expect(result.value?.summaries.first?.weightedAgeDays == nil)
        #expect(try result.value?.summaries.first?.unmatchedConsumed.value == ExactRational(ExactDecimal("100")))
        #expect(try result.value?.summaries.first?.retained.value == ExactRational(ExactDecimal("1100")))
        #expect(try result.value?.deficits.first?.amount.value == ExactRational(ExactDecimal("100")))
        #expect(!result.gaps.isEmpty)
    }

    @Test func eventCapAndStaleReadFailBeforeResult() throws {
        let fixture = try FinancialEngineFixture()
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [receipt(fixture, "100", on: fixture.day), fixture.expense("10")])
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let read = try CashRetentionRead(context: context, ledger: book)
        #expect(throws: DomainValidationError.self) {
            try CashRetentionEngine.evaluate(
                read: read, current: fixture.basis,
                request: CashRetentionRequest(
                    window: FinancialDateRange(start: fixture.day, end: fixture.day), maximumEvents: 1))
        }
        let stale = try CalculationReadBasis(
            spaceID: fixture.basis.spaceID, principal: fixture.basis.principal,
            storeID: fixture.basis.storeID, storeGeneration: Revision(1), accessRevision: fixture.basis.accessRevision)
        #expect(throws: DomainValidationError.self) {
            try CashRetentionEngine.evaluate(
                read: read, current: stale,
                request: CashRetentionRequest(window: FinancialDateRange(start: fixture.day, end: fixture.day)))
        }
    }

    @Test func eventsAfterTheWindowEndDoNotChangeTheResult() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit()
        book.events = try [
            book.event(.income, "100", unit: unit, day: 2),
            book.event(.expense, "-40", unit: unit, day: 10),
        ]
        let january = try book.evaluate(window: 0...30, cutoff: 364)
        book.events.append(try book.event(.expense, "-30", unit: unit, day: 305))
        let withNovember = try book.evaluate(window: 0...30, cutoff: 364)
        #expect(try withNovember.value?.summaries.first?.retained.value == .decimal("60"))
        #expect(withNovember.value?.summaries == january.value?.summaries)
        #expect(withNovember.value?.deficits == january.value?.deficits)
        #expect(withNovember.value?.remaining == january.value?.remaining)
        #expect(withNovember.gaps == january.gaps)
    }

    @Test func anOpeningAfterTheWindowEndIsNotApplied() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: "500", openingDay: 50)
        let opening = try #require(book.openings.first)
        book.events = try [book.event(.income, "100", unit: unit, day: 2)]
        let result = try book.evaluate(window: 0...30, cutoff: 60)
        #expect(result.gaps.contains("opening after window end: " + opening.id.rawValue.uuidString))
        #expect(try result.value?.summaries.first?.retained.value == .decimal("0"))
    }

    @Test func creditAccountSpendingIsOutsideTheCashSystem() throws {
        var book = try CashRetentionBook()
        let card = try book.addUnit(type: .credit, opening: nil)
        book.events = try [book.event(.expense, "-50", unit: card, day: 3)]
        let result = try book.evaluate(window: 0...10)
        #expect(result.value?.summaries.isEmpty == true)
        #expect(result.value?.deficits.isEmpty == true)
        #expect(result.value?.consumed.isEmpty == true)
        #expect(result.gaps.isEmpty)
    }

    @Test func aCreditAccountWithAnExplicitLiquidFundingPolicyStaysOutsideTheCashSystem() throws {
        var book = try CashRetentionBook()
        let card = try book.addUnit(
            type: .credit, opening: nil, inclusion: AccountInclusionPolicy(liquidFunding: true))
        book.events = try [book.event(.expense, "-50", unit: card, day: 3)]
        let result = try book.evaluate(window: 0...10)
        #expect(result.value?.summaries.isEmpty == true)
        #expect(result.value?.deficits.isEmpty == true)
        #expect(result.value?.consumed.isEmpty == true)
        #expect(result.gaps.isEmpty)
    }

    @Test func aTrashedUnitAddsNoGapAndNoSummary() throws {
        var book = try CashRetentionBook()
        try book.addUnit(opening: nil, unitState: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        let result = try book.evaluate(window: 0...10)
        #expect(result.value?.summaries.isEmpty == true)
        #expect(result.gaps.isEmpty)
    }

    @Test func aTrashedIncomeCreatesNoLotWhileAnArchivedOneDoes() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit()
        book.events = try [
            book.event(.income, "100", unit: unit, day: 1, state: .archived),
            book.event(.income, "70", unit: unit, day: 2, state: .trashed(removedAt: Date(timeIntervalSince1970: 10))),
        ]
        let result = try book.evaluate(window: 0...10)
        let summary = try #require(result.value?.summaries.first)
        #expect(try summary.retained.value == .decimal("100"))
        #expect(result.value?.remaining.count == 1)
        #expect(result.gaps.isEmpty)
    }

    @Test func anEventBeforeTheOpeningAnchorIsIgnored() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: "50", openingDay: 5)
        book.events = try [
            book.event(.income, "100", unit: unit, day: 2),
            book.event(.expense, "-20", unit: unit, day: 3),
        ]
        let result = try book.evaluate(window: 0...10)
        let summary = try #require(result.value?.summaries.first)
        #expect(try summary.retained.value == .decimal("50"))
        #expect(result.value?.consumed.isEmpty == true)
        #expect(result.gaps.isEmpty)
    }

    @Test func aMovementOnAnotherKindOfUnitDoesNotConsumeCash() throws {
        var book = try CashRetentionBook()
        let bank = try book.addUnit()
        let card = try book.addUnit(type: .credit, opening: nil)
        book.events = try [
            book.event(.income, "100", unit: bank, day: 1),
            book.event(.expense, "-30", unit: card, day: 2),
            book.event(.expense, "-20", unit: bank, day: 3),
        ]
        let result = try book.evaluate(window: 0...10)
        let summary = try #require(result.value?.summaries.first)
        #expect(result.value?.summaries.count == 1)
        #expect(try summary.knownConsumed.value == .decimal("20"))
        #expect(try summary.retained.value == .decimal("80"))
        #expect(result.value?.consumed.count == 1)
        #expect(result.gaps.isEmpty)
    }

    @Test func aCardRepaymentLeavesTheCashSystemWithoutAnUnknownGap() throws {
        var book = try CashRetentionBook()
        let bank = try book.addUnit()
        let card = try book.addUnit(type: .credit, opening: nil)
        book.events = try [
            book.event(.income, "100", unit: bank, day: 1),
            book.transfer([(bank, "-60", UUID()), (card, "60", UUID())], day: 4),
        ]
        let result = try book.evaluate(window: 0...10)
        let summary = try #require(result.value?.summaries.first)
        #expect(try summary.retained.value == .decimal("40"))
        #expect(result.gaps.isEmpty)
    }

    @Test func gapsOutsideTheWindowAreNotReported() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: "100")
        book.events = try [
            book.event(.expense, "-100", unit: unit, day: 3),
            book.event(.income, "50", unit: unit, day: 5),
            book.event(.expense, "-30", unit: unit, day: 40),
        ]
        let february = try book.evaluate(window: 31...58)
        #expect(february.gaps.isEmpty)
        #expect(try february.value?.summaries.first?.weightedAgeDays == .decimal("35"))
    }

    @Test func anUnknownLotConsumedBeforeTheWindowAddsNoGap() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: "100")
        book.events = try [book.event(.expense, "-40", unit: unit, day: 3)]
        let february = try book.evaluate(window: 31...58)
        #expect(february.gaps.isEmpty)
        #expect(try february.value?.summaries.first?.retained.value == .decimal("60"))
    }

    @Test func anUnknownConsumptionInsideTheWindowKeepsItsGap() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: "100")
        let movementID = UUID()
        book.events = try [book.event(.expense, "-40", unit: unit, day: 40, movementID: movementID)]
        let february = try book.evaluate(window: 31...58)
        #expect(february.gaps == ["unknown consumption origin: " + movementID.uuidString])
    }

    @Test func aMissingOpeningIsABalanceFactForAUnitThatHoldsOrOwesCash() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: nil)
        let gap = "missing opening: " + unit.id.rawValue.uuidString
        // A unit without any movement holds nothing, so an unknown opening hides nothing.
        #expect(try book.evaluate(window: 31...58).gaps.isEmpty)
        // A unit that only receives cash retains a balance that lacks the unknown opening.
        book.events = try [book.event(.income, "100", unit: unit, day: 3)]
        #expect(try book.evaluate(window: 31...58).gaps.contains(gap))
        // Spending in the window that uses the unit keeps the consumption-based gap.
        book.events.append(try book.event(.expense, "-40", unit: unit, day: 40))
        #expect(try book.evaluate(window: 31...58).gaps.contains(gap))
    }

    @Test func aUnitWithoutAnOpeningThatOwesCashReportsTheMissingOpening() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: nil)
        book.events = try [book.event(.expense, "-40", unit: unit, day: 3)]
        // The spend is before the window, so only the balance fact reports the missing opening.
        let result = try book.evaluate(window: 31...58)
        #expect(result.value?.deficits.count == 1)
        #expect(result.gaps.contains("missing opening: " + unit.id.rawValue.uuidString))
    }

    @Test func aConsumptionForANonSpendingPurposeAddsNoGap() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: "100")
        book.events = try [book.event(.assetPrincipal, "-40", unit: unit, day: 40)]
        let february = try book.evaluate(window: 31...58)
        #expect(february.gaps.isEmpty)
        #expect(try february.value?.summaries.first?.unknownConsumed.value == .decimal("0"))
    }

    @Test func emptyPurposeSetsAreRejected() throws {
        let range = try FinancialDateRange(start: CashRetentionBook().date(0), end: CashRetentionBook().date(10))
        #expect(throws: DomainValidationError.invalidValue("cash retention policy")) {
            try CashRetentionRequest(window: range, spendingPurposes: [])
        }
        #expect(throws: DomainValidationError.invalidValue("cash retention policy")) {
            try CashRetentionRequest(window: range, receiptPurposes: [])
        }
        let shared = try CashRetentionRequest(
            window: range, receiptPurposes: [.interest], spendingPurposes: [.interest])
        #expect(shared.receiptPurposes == shared.spendingPurposes)
    }

    @Test func spendingWithoutAnyCashIsUnmatchedNotUnknown() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: nil)
        let spendID = UUID()
        book.events = try [
            book.event(.expense, "-50", unit: unit, day: 3, movementID: spendID),
            book.event(.income, "200", unit: unit, day: 10),
        ]
        let result = try book.evaluate(window: 0...30)
        let summary = try #require(result.value?.summaries.first)
        #expect(try summary.unmatchedConsumed.value == .decimal("50"))
        #expect(try summary.unknownConsumed.value == .decimal("0"))
        #expect(try summary.retained.value == .decimal("150"))
        #expect(result.value?.deficits.isEmpty == true)
        #expect(result.gaps.contains("unmatched consumption: " + spendID.uuidString))
        #expect(!result.gaps.contains("unknown consumption origin: " + spendID.uuidString))
    }

    @Test func spendingFromAnUnknownOpeningIsUnknownNotUnmatched() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit(opening: "100")
        book.events = try [book.event(.expense, "-60", unit: unit, day: 3)]
        let summary = try #require(book.evaluate(window: 0...30).value?.summaries.first)
        #expect(try summary.unknownConsumed.value == .decimal("60"))
        #expect(try summary.unmatchedConsumed.value == .decimal("0"))
    }
}
