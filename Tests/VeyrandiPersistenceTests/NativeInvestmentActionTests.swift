import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInvestmentActionTests {
    @Test func aSplitChangesQuantityAndKeepsBasisCashAndOriginalValues() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .split(numerator: .init("2"), denominator: .init("1")), reason: " Broker notice "
        )
        #expect(prepared.quantityBefore == (try ExactDecimal("10")))
        #expect(prepared.quantityAfter == (try ExactDecimal("20")))
        #expect(prepared.basisAfter?.value == (try ExactRational(ExactDecimal("100"))))
        #expect(prepared.command.reason == "Broker notice")
        #expect(prepared.projection.balances == prepared.projection.beforeBalances)
        // The preview changes nothing.
        #expect(read.ledger.capital.assets[0].actions.isEmpty)
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let holding = book.capital.holdings[0]
        let value = try InvestmentEngine.evaluate(
            holding, read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(value.holding.value?.quantity == (try ExactDecimal("20")))
        #expect(value.holding.value?.currentBasis?.value == (try ExactRational(ExactDecimal("100"))))
        #expect(value.cost.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("20")])
        // The opening stays as entered.
        #expect(holding.position.basis.quantity == (try ExactDecimal("10")))
        #expect(holding.records.lots[0].basis.quantity == (try ExactDecimal("10")))
        let position = LedgerEntityReference.assetPosition(.init(spaceID: fixture.space, id: holding.position.id))
        #expect(book.revisions.last { $0.target == position }?.detailedChange?.reason == "Broker notice")
        #expect(try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space) == book)
        #expect(try LedgerRestore.rebuild(book, destination: SpaceID()).book.capital.assets[0].actions.count == 1)
    }

    @Test func aReverseSplitWithAnEndlessRatioOrAPrecisionLossIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        #expect(throws: DomainValidationError.investmentActionEndlessRatio) {
            try InvestmentActionFixture.prepare(
                fixture, read: read, kind: .split(numerator: .init("1"), denominator: .init("3")))
        }
        // 10 shares at a ratio of 0.125 is 1.25, which fits two decimal places, and 0.0625 gives 0.625, which does not.
        let fits = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .split(numerator: .init("1"), denominator: .init("8")))
        #expect(fits.quantityAfter == (try ExactDecimal("1.25")))
        #expect(throws: DomainValidationError.self) {
            try InvestmentActionFixture.prepare(
                fixture, read: read, kind: .split(numerator: .init("1"), denominator: .init("16")))
        }
    }

    @Test func aCorrectionUpAddsAKnownLotThatALaterSaleCanUse() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read,
            kind: .correction(quantity: .init("12"), addedCost: Money("30", currency: .eur)))
        #expect(prepared.quantityAfter == (try ExactDecimal("12")))
        #expect(prepared.basisAfter?.value == (try ExactRational(ExactDecimal("130"))))
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let holding = book.capital.holdings[0]
        #expect(holding.records.lots.count == 2)
        let value = try InvestmentEngine.evaluate(
            holding, read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(value.cost.value?.inventory.lots.count == 2)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space) == book)
        #expect(
            try LedgerRestore.rebuild(book, destination: SpaceID()).book.capital.holdings[0].records.lots.count == 2)
        let tomorrow = try fixture.day.adding(days: 1)
        let sale = try InvestmentActionFixture.sale(fixture, read: fixture.read(book), quantity: "11.5", on: tomorrow)
        #expect(sale.quantityAfter == (try ExactDecimal("0.5")))
        // 10 opening shares cost 100, then 1.5 of the two added shares at 15 each cost 22.5.
        #expect(sale.basisAfter?.value == (try ExactRational(ExactDecimal("7.5"))))
    }

    @Test func aCorrectionWithoutACostMakesTheBasisUnknownAndNeverZero() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .init("11"), addedCost: nil))
        #expect(prepared.quantityAfter == (try ExactDecimal("11")))
        #expect(prepared.basisAfter == nil)
        #expect(prepared.projection.after.holding.gaps.contains("unknown adjustment basis"))
    }

    @Test func aCorrectionDownReducesTheOldestLotsWithExactBasis() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .init("3"), addedCost: nil))
        #expect(prepared.quantityAfter == (try ExactDecimal("3")))
        #expect(prepared.basisAfter?.value == (try ExactRational(ExactDecimal("30"))))
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        #expect(try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space) == book)
        let toZero = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .zero, addedCost: nil))
        #expect(toZero.quantityAfter == .zero)
        #expect(toZero.basisAfter?.value == .zero)
    }

    @Test func aCorrectionToTheSameQuantityOrBeforeLaterTradesIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        #expect(throws: DomainValidationError.investmentActionNoChange) {
            try InvestmentActionFixture.prepare(
                fixture, read: read, kind: .correction(quantity: .init("10"), addedCost: nil))
        }
        let (traded, _) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        let later = try fixture.day.adding(days: 1)
        let afterTrade = try InvestmentActionFixture.prepare(
            fixture, read: traded, kind: .correction(quantity: .init("14"), addedCost: nil), on: later, cutoff: later)
        #expect(afterTrade.quantityBefore == (try ExactDecimal("15")))
        #expect(afterTrade.quantityAfter == (try ExactDecimal("14")))
        // The buy is on the fixture day, so a correction dated before it has no defined meaning.
        #expect(throws: DomainValidationError.investmentActionBeforeLaterHistory) {
            try InvestmentActionFixture.prepare(
                fixture, read: InvestmentActionFixture.holding(traded, openedDaysBefore: 3, fixture: fixture),
                kind: .correction(quantity: .init("9"), addedCost: nil), on: fixture.day.adding(days: -1),
                cutoff: fixture.day)
        }
    }

    @Test func aTradeReversalThatACorrectionDependsOnIsBlocked() throws {
        let fixture = try NativeLedgerFixture()
        let (traded, trades) = try InvestmentReversalFixture.traded(fixture, [.buy("5", "60", "2")])
        let later = try fixture.day.adding(days: 1)
        let corrected = try InvestmentActionFixture.prepare(
            fixture, read: traded, kind: .correction(quantity: .init("14"), addedCost: nil), on: later, cutoff: later)
        let instant = fixture.instant.addingTimeInterval(86_400)
        let book = try traded.ledger.applying(corrected.command, at: instant).book
        #expect(throws: DomainValidationError.self) {
            try NativeInvestmentReversalPreparation.prepare(
                position: book.capital.holdings[0].position.id, trade: trades[0], reason: "Wrong",
                read: fixture.read(book),
                deviceID: fixture.device, operationID: UUID(), at: instant, cutoff: later, timeZoneIdentifier: "UTC")
        }
        #expect(book.capital.holdings[0].records.trades[0].metadata.state.hasFinancialEffect)
    }

    @Test func aDistributionIsCashIncomeAndLeavesQuantityAndBasisUnchanged() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .distribution(amount: Money("12.50", currency: .eur), unit: unit))
        #expect(prepared.quantityAfter == (try ExactDecimal("10")))
        #expect(prepared.basisAfter?.value == (try ExactRational(ExactDecimal("100"))))
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let cash = try Money("512.50", currency: .eur)
        #expect(try book.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis == .anchored(cash))
        let value = try InvestmentEngine.evaluate(
            book.capital.holdings[0], read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(value.holding.value?.distributions.map(\.value.value) == [try ExactRational(ExactDecimal("12.50"))])
        let event = try #require(book.events.first { $0.id == prepared.review.event?.id })
        #expect(event.components.map(\.purpose) == [.income])
        #expect(try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space) == book)
        let restored = try LedgerRestore.rebuild(book, destination: SpaceID()).book
        #expect(restored.events.count == book.events.count)
        // The cash of a distribution belongs to the action, so it cannot leave the ledger alone.
        let trash = try fixture.command(
            "trash", [.trashEvents([event.id])],
            identity: .init(
                payloadDigest: "trash",
                expectedRevisions: [
                    .init(
                        target: .event(.init(spaceID: fixture.space, id: event.id)), revision: event.metadata.revision)
                ]))
        #expect(throws: DomainValidationError.self) { try book.applying(trash, at: fixture.instant) }
    }

    @Test func theCashOfADistributionKeepsItsAmountDateAndUnit() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .distribution(amount: Money("12.50", currency: .eur), unit: unit))
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let event = try #require(book.events.first { $0.id == prepared.review.event?.id })
        let old = try #require(event.components.first)
        let oldMovement = try #require(event.movements.first)
        let amount = try Money("40", currency: .eur)
        let component = try EventComponent(id: old.id, metadata: old.metadata, purpose: .income, amount: amount)
        let movement = try AccountMovement(
            id: oldMovement.id, metadata: oldMovement.metadata,
            component: .init(spaceID: fixture.space, id: component.id), unit: fixture.sourceUnit, amount: amount)
        let edited = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(components: [component], movements: [movement]))
        func command(_ value: LedgerEvent) throws -> LedgerCommand {
            try fixture.command(
                "edit", [.event(value)],
                identity: .init(
                    payloadDigest: "edit",
                    expectedRevisions: [
                        .init(
                            target: .event(.init(spaceID: fixture.space, id: event.id)),
                            revision: event.metadata.revision)
                    ]))
        }
        #expect(throws: DomainValidationError.invalidState("distribution cash requires reviewed command")) {
            try book.applying(command(edited), at: fixture.instant)
        }
        // A note changes no money, so it stays editable.
        let noted = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(components: event.components, movements: event.movements, annotations: .init(note: "Paid")))
        #expect(try book.applying(command(noted), at: fixture.instant).book.events.contains { $0.id == event.id })
    }

    @Test func aSplitDoesNotValueTheNewQuantityAtAnEarlierPrice() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        var input = try NativeInvestmentPriceInput(source: read.ledger.capital.assets[0], cutoff: fixture.day)
        input.date = try .init(year: 2026, month: 8, day: 10)
        input.currency = .eur
        let price = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("100", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        let priced = try read.ledger.applying(price.command, at: fixture.instant).book
        func value(_ book: LedgerBook) throws -> ExactRational? {
            try InvestmentEngine.evaluate(
                book.capital.holdings[0], read: fixture.read(book), cutoff: fixture.day, at: fixture.instant
            ).valuation?.value?.originalValue.value
        }
        // The fixture owns half of the position.
        let half = try ExactRational(ExactDecimal("500"))
        let first = try value(priced)
        #expect(first == half)
        let split = try InvestmentActionFixture.prepare(
            fixture, read: fixture.read(priced), kind: .split(numerator: .init("2"), denominator: .init("1")))
        let book = try priced.applying(split.command, at: fixture.instant).book
        // 20 units at the price of one old unit would double the value, so the value is unknown until a new price.
        let afterSplit = try value(book)
        #expect(afterSplit == nil)
        var next = try NativeInvestmentPriceInput(source: book.capital.assets[0], cutoff: fixture.day)
        next.currency = .eur
        let newPrice = try NativeInvestmentPricePreparation.prepare(
            next, price: Money("50", currency: .eur), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        let repriced = try book.applying(newPrice.command, at: fixture.instant).book
        let last = try value(repriced)
        #expect(last == half)
    }

    @Test func aDistributionNeedsAHeldQuantityAndTheCostCurrency() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        #expect(throws: DomainValidationError.currencyMismatch) {
            try InvestmentActionFixture.prepare(
                fixture, read: read, kind: .distribution(amount: Money("5", currency: .usd), unit: unit))
        }
        let closed = try read.ledger.applying(
            InvestmentActionFixture.prepare(
                fixture, read: read, kind: .correction(quantity: .zero, addedCost: nil)
            ).command, at: fixture.instant
        ).book
        #expect(throws: DomainValidationError.investmentActionNothingHeld) {
            try InvestmentActionFixture.prepare(
                fixture, read: fixture.read(closed),
                kind: .distribution(amount: Money("5", currency: .eur), unit: unit),
                on: fixture.day.adding(days: 1), cutoff: fixture.day.adding(days: 1))
        }
    }

    @Test func aStaleReviewAndADateOutsideTheHoldingAreRefused() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .split(numerator: .init("2"), denominator: .init("1")))
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        // A replay of the same operation returns the accepted result.
        #expect(try book.applying(prepared.command, at: fixture.instant).replayed)
        let opening = try fixture.day.adding(days: -1)
        #expect(throws: DomainValidationError.self) {
            try InvestmentActionFixture.prepare(
                fixture, read: read, kind: .split(numerator: .init("2"), denominator: .init("1")), on: opening)
        }
        #expect(throws: DomainValidationError.self) {
            try InvestmentActionFixture.prepare(
                fixture, read: read, kind: .split(numerator: .init("2"), denominator: .init("1")),
                on: fixture.day.adding(days: 1))
        }
        // An investment owner command cannot add an action without review.
        let asset = read.ledger.capital.assets[0]
        let unreviewed = try InvestmentAsset(
            asset: asset.asset, quotes: asset.quotes, selectedQuote: asset.selectedQuote,
            maximumAgeBySource: asset.maximumAgeBySource,
            actions: prepared.review.asset.actions + [prepared.review.action])
        let command = try fixture.command(
            "unreviewed", [.investmentAsset(unreviewed)],
            identity: .init(
                payloadDigest: "unreviewed",
                expectedRevisions: [
                    .init(
                        target: .asset(.init(spaceID: fixture.space, id: asset.asset.id)),
                        revision: asset.asset.metadata.revision)
                ]))
        #expect(throws: DomainValidationError.self) { try read.ledger.applying(command, at: fixture.instant) }
    }

    @Test func aRetainedReviewRebuildsItsFactsAndRefusesAChangedCommand() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .init("3"), addedCost: nil), reason: "Statement")
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: fixture.instant)
        let rebuilt = try NativeInvestmentActionPreparation.retained(retained, read: read)
        #expect(rebuilt.quantityBefore == prepared.quantityBefore)
        #expect(rebuilt.quantityAfter == prepared.quantityAfter)
        #expect(rebuilt.basisAfter == prepared.basisAfter)
        #expect(rebuilt.command == prepared.command)
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        #expect(throws: DomainValidationError.self) {
            try NativeInvestmentActionPreparation.retained(retained, read: fixture.read(book))
        }
    }
}

enum InvestmentActionFixture {
    @discardableResult
    static func prepare(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, kind: NativeInvestmentActionKind,
        reason: String = "Synthetic correction", on date: FinancialDate? = nil, cutoff: FinancialDate? = nil
    ) throws -> NativeInvestmentActionPrepared {
        var input = NativeInvestmentActionInput(
            source: read.ledger.capital.holdings[0], cutoff: cutoff ?? fixture.day, timeZoneIdentifier: "UTC")
        input.date = date ?? fixture.day
        input.reason = reason
        let day = cutoff ?? fixture.day
        let instant =
            day == fixture.day
            ? fixture.instant
            : fixture.instant.addingTimeInterval(
                Double(fixture.day.days(to: day)) * 86_400)
        return try NativeInvestmentActionPreparation.prepare(
            input, kind: kind, read: read, deviceID: fixture.device, at: instant)
    }

    /// A sale through the public trade preparation, read at its own day.
    static func sale(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, quantity: String, on date: FinancialDate
    ) throws -> (quantityAfter: ExactDecimal?, basisAfter: ExactQuantity?) {
        var input = NativeInvestmentTradeInput(
            source: read.ledger.capital.holdings[0], side: .sell, cutoff: date, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        input.date = date
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input,
            amounts: .init(
                quantity: .init(quantity), gross: Money("200", currency: .eur), fees: Money("0", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant.addingTimeInterval(86_400))
        let after = prepared.projection.after.holding.value
        return (after?.quantity, after?.currentBasis)
    }

    /// The holding opened some days before the fixture day, so a date before the fixture day is inside it.
    static func holding(
        _ read: FinancialEngineRead, openedDaysBefore days: Int, fixture: NativeLedgerFixture
    ) throws -> FinancialEngineRead {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let asset = Asset(
            metadata: metadata,
            definition: try .init(name: "Older holding", kind: .share, unitName: "shares", quantityPrecision: 2))
        let anchor = try fixture.day.adding(days: -days)
        let cost = try Money("100", currency: .eur)
        let position = try AssetPosition(
            metadata: metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(quantity: .init("10"), ownership: .one, cost: cost, asOf: anchor))
        let lot = try CostLot(
            metadata: metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(acquired: anchor, quantity: .init("10"), cost: cost))
        let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        book = try book.applying(
            fixture.command("older", [.investmentAsset(.init(asset: asset)), .investmentHolding(holding)]),
            at: fixture.instant
        ).book
        let older = try fixture.read(book)
        let review = try InvestmentTradeFixture.review(
            fixture, read: older, side: .buy, quantity: "1", gross: "10", fee: "1")
        let expected = ExpectedLedgerRevision(
            target: .assetPosition(.init(spaceID: fixture.space, id: review.source.position.id)),
            revision: review.source.position.metadata.revision)
        return try fixture.read(
            book.applying(
                fixture.command(
                    "trade", [.reviewedInvestmentTrade(review)],
                    identity: .init(payloadDigest: "trade", expectedRevisions: [expected]), detailed: true),
                at: fixture.instant
            ).book)
    }
}
