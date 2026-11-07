import Foundation
import Testing
@testable import VeyrandiCore

/// A restore gives every record and reference a new identity in the destination space and keeps all values.
@Suite("Ledger restore rebinding of templates and investments")
struct LedgerRestoreRebindingTests {
    private let source = SpaceID()
    private let destination = SpaceID()
    private let instant = Date(timeIntervalSince1970: 1_790_208_000)

    private func metadata() throws -> RecordMetadata {
        try RecordMetadata(spaceID: source, createdAt: instant)
    }

    private func reference<Entity: DomainEntity>(_ id: EntityID<Entity> = .init()) -> ScopedReference<Entity> {
        .init(spaceID: source, id: id)
    }

    private func day(_ value: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: value) }

    @Test("A restored entry template points at the restored unit, category, payee, tags and other associations")
    func templateRebinding() throws {
        let metadata = try metadata()
        let account = try Account(metadata: metadata, name: "Everyday", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: reference(account.id), currency: .eur)
        let category = try VeyrandiCore.Category(metadata: metadata, name: "Lunch", color: .housing)
        let payee = try Counterparty(metadata: metadata, name: "Cafe")
        let tag = try VeyrandiCore.Tag(metadata: metadata, name: "Work")
        let attachment: ScopedReference<VeyrandiCore.Attachment> = reference()
        let context: ScopedReference<Context> = reference()
        let place: ScopedReference<Place> = reference()
        let dates = try DateRoles(financialDate: day(24), recordedAt: instant)
        let template = try EntryTemplate(
            metadata: metadata, name: "Weekday lunch", currency: .eur,
            candidate: .init(
                purpose: .expense, accountUnit: reference(unit.id), amount: Money("12.50", currency: .eur),
                dates: dates, category: reference(category.id)),
            details: .init(
                note: "Team lunch", excludedFromReports: true,
                associations: .init(
                    counterparty: reference(payee.id), tags: [reference(tag.id)], attachments: [attachment],
                    contexts: [context], place: place)))
        let book = try LedgerBook(
            spaceID: source, accounts: [account], units: [unit],
            catalog: .init(categories: [category], counterparties: [payee], tags: [tag], templates: [template]))

        let restored = try LedgerRestore.rebuild(book, destination: destination)
        let copy = try #require(restored.book.catalog.templates.first)
        #expect(restored.book.catalog.templates.count == 1)
        #expect(copy.metadata.spaceID == destination)
        #expect(copy.id == (try restored.reference(for: reference(template.id))).id)
        #expect(copy.id != template.id)
        #expect(copy.name == "Weekday lunch")
        #expect(copy.currency == .eur)
        #expect(copy.candidate.purpose == .expense)
        #expect(copy.candidate.amount == (try Money("12.50", currency: .eur)))
        #expect(copy.candidate.dates == dates)
        let restoredUnit = try #require(restored.book.units.first)
        #expect(copy.candidate.accountUnit == .init(spaceID: destination, id: restoredUnit.id))
        #expect(copy.candidate.category == (try restored.reference(for: reference(category.id))))
        #expect(copy.details.note == "Team lunch")
        #expect(copy.details.excludedFromReports)
        let associations = copy.details.associations
        #expect(associations.counterparty == (try restored.reference(for: reference(payee.id))))
        #expect(associations.tags == [try restored.reference(for: reference(tag.id))])
        #expect(associations.attachments == [try restored.reference(for: attachment)])
        #expect(associations.contexts == [try restored.reference(for: context)])
        #expect(associations.place == (try restored.reference(for: place)))
        #expect(associations.place?.spaceID == destination)
    }

    /// An asset with a quote and one corporate action of each kind, and a holding with every record kind.
    private struct Investment {
        let asset: InvestmentAsset
        let holding: InvestmentHoldingPlan
        let target: Asset
        let account: ScopedReference<Account>
        let split: CorporateAction
        let adjustment: CorporateAction
        let cashComponent: ScopedReference<EventComponent>
    }

    private func investment() throws -> Investment {
        let metadata = try metadata()
        let definition = try AssetDefinition(
            name: "Synthetic fund", kind: .fund, unitName: "units", quantityPrecision: 2)
        let asset = Asset(metadata: metadata, definition: definition)
        let target = Asset(metadata: metadata, definition: definition)
        let assetReference = reference(asset.id)
        let position = EntityID<AssetPosition>()
        let quote = try PriceObservation(
            metadata: metadata, asset: assetReference,
            basis: .init(
                unitPrice: Money("20", currency: .eur), financialDate: day(10), observedAt: instant, origin: .manual))
        let split = try CorporateAction(
            metadata: metadata, asset: assetReference, date: day(12), kind: .split(ratio: .init(integer: 2)))
        let adjustment = try CorporateAction(
            metadata: metadata, asset: assetReference, date: day(13),
            kind: .quantityAdjustment(position: reference(position), increase: true, quantity: .init(integer: 3)))
        let actions = [
            split,
            try CorporateAction(
                metadata: metadata, asset: assetReference, date: day(14),
                kind: .distribution(perUnit: Money("0.25", currency: .eur))),
            adjustment,
            try CorporateAction(
                metadata: metadata, asset: assetReference, date: day(20),
                kind: .conversion(target: reference(target.id), ratio: ExactDecimal("0.5"))),
        ]
        let investmentAsset = try InvestmentAsset(
            asset: asset, quotes: [quote], selectedQuote: reference(quote.id), maximumAgeBySource: ["manual": 86_400],
            actions: actions)

        let account: ScopedReference<Account> = reference()
        let cashEvent: ScopedReference<LedgerEvent> = reference()
        let cashComponent: ScopedReference<EventComponent> = reference()
        let opening = try CostLot(
            metadata: metadata, position: reference(position),
            basis: .init(acquired: day(1), quantity: .init(integer: 10), cost: Money("100", currency: .eur)))
        let bought = try CostLot(
            metadata: metadata, position: reference(position),
            basis: .init(acquired: day(5), quantity: .init(integer: 5), cost: Money("60", currency: .eur)))
        let trade = try Trade(
            metadata: metadata, position: reference(position), cashEvent: cashEvent,
            terms: .init(
                side: .buy, quantity: .init(integer: 5), gross: Money("60", currency: .eur),
                fees: Money("1", currency: .eur),
                date: day(5)))
        let movement = try AssetMovement(
            metadata: metadata, position: reference(position),
            definition: .init(kind: .acquisition, quantity: .init(integer: 5), date: day(5), cashEvent: cashEvent))
        let disposal = try LotDisposal(
            metadata: metadata, lot: reference(opening.id), trade: reference(trade.id), quantity: .init(integer: 1))
        let records = try InvestmentHoldingRecords(
            movements: [movement], lots: [opening, bought], trades: [trade], disposals: [disposal],
            acquisitionTrades: [bought.id: reference(trade.id)],
            cashSelections: [try TradeCashSelection(trade: reference(trade.id), components: [cashComponent])],
            corporateLots: [
                CorporateLotAdjustment(
                    action: reference(split.id),
                    lots: [
                        try CostInventoryLot(
                            lot: reference(opening.id), acquired: day(1), quantity: .init(integer: 20),
                            cost: ExactQuantity(value: ExactRational(.init(integer: 100)), unit: .money(.eur)))
                    ], basis: .preserve)
            ],
            movementCosts: [movement.id: ExactQuantity(value: ExactRational(.init(integer: 61)), unit: .money(.eur))],
            basisTreatments: [split.id: .fraction(ExactDecimal("0.5"))],
            adjustmentCosts: [adjustment.id: Money("9", currency: .eur)])
        let holding = try InvestmentHoldingPlan(
            position: AssetPosition(
                id: position, metadata: metadata, asset: assetReference, account: account,
                basis: .init(quantity: .init(integer: 14), ownership: ExactDecimal("0.5"), asOf: day(5))),
            costCurrency: .eur, records: records)
        return Investment(
            asset: investmentAsset, holding: holding, target: target, account: account, split: split,
            adjustment: adjustment, cashComponent: cashComponent)
    }

    @Test("A restored investment asset keeps its quotes and corporate actions with rebound references")
    func assetRebinding() throws {
        let value = try investment()
        let mapper = LedgerRestoreMapper(source: source, destination: destination)
        let restored = try mapper.investmentAsset(value.asset)
        let restoredReference = ScopedReference<Asset>(spaceID: destination, id: restored.asset.id)
        #expect(restored.asset.metadata.spaceID == destination)
        #expect(restored.asset.id != value.asset.asset.id)
        #expect(restored.asset.definition == value.asset.asset.definition)
        let quote = try #require(restored.quotes.first)
        #expect(quote.asset == restoredReference)
        #expect(quote.basis == value.asset.quotes[0].basis)
        #expect(restored.selectedQuote == .init(spaceID: destination, id: quote.id))
        #expect(restored.maximumAgeBySource == ["manual": 86_400])
        #expect(restored.actions.map(\.date) == value.asset.actions.map(\.date))
        #expect(restored.actions.allSatisfy { $0.asset == restoredReference && $0.metadata.spaceID == destination })
        #expect(restored.actions[0].kind == .split(ratio: .init(integer: 2)))
        #expect(restored.actions[1].kind == .distribution(perUnit: try Money("0.25", currency: .eur)))
        let position = ScopedReference<AssetPosition>(spaceID: destination, id: mapper.id(value.holding.position.id))
        #expect(
            restored.actions[2].kind
                == .quantityAdjustment(position: position, increase: true, quantity: .init(integer: 3)))
        let target = ScopedReference<Asset>(spaceID: destination, id: mapper.id(value.target.id))
        #expect(restored.actions[3].kind == .conversion(target: target, ratio: try ExactDecimal("0.5")))
        #expect(target.id != value.target.id)
    }

    @Test("A restored holding links its lots, trades, disposals and corporate facts to the restored records")
    func holdingRebinding() throws {
        let value = try investment()
        let mapper = LedgerRestoreMapper(source: source, destination: destination)
        let asset = try mapper.investmentAsset(value.asset)
        let restored = try mapper.investmentHolding(value.holding)
        let records = restored.records
        func scoped<Entity: DomainEntity>(_ id: EntityID<Entity>) -> ScopedReference<Entity> {
            .init(spaceID: destination, id: id)
        }

        #expect(restored.position.metadata.spaceID == destination)
        #expect(restored.position.asset == scoped(asset.asset.id))
        #expect(restored.position.account == scoped(mapper.id(value.account.id)))
        #expect(restored.position.basis == value.holding.position.basis)
        #expect(restored.costCurrency == .eur)
        // The quantity adjustment of the asset names the restored position.
        #expect(
            asset.actions[2].kind
                == .quantityAdjustment(
                    position: scoped(restored.position.id), increase: true, quantity: .init(integer: 3)))

        let positionReference = scoped(restored.position.id)
        let trade = try #require(records.trades.first)
        let movement = try #require(records.movements.first)
        #expect(records.lots.count == 2)
        #expect(records.lots.map(\.basis) == value.holding.records.lots.map(\.basis))
        #expect(records.lots.allSatisfy { $0.position == positionReference })
        #expect(trade.position == positionReference)
        #expect(trade.terms == value.holding.records.trades[0].terms)
        #expect(movement.position == positionReference)
        #expect(movement.definition.quantity == ExactDecimal(integer: 5))
        #expect(movement.definition.cashEvent == trade.cashEvent)
        #expect(trade.cashEvent.spaceID == destination)

        let disposal = try #require(records.disposals.first)
        #expect(disposal.lot == scoped(records.lots[0].id))
        #expect(disposal.trade == scoped(trade.id))
        #expect(disposal.quantity == ExactDecimal(integer: 1))
        #expect(records.acquisitionTrades == [records.lots[1].id: scoped(trade.id)])
        #expect(records.openingLot?.id == records.lots[0].id)

        let selection = try #require(records.cashSelections.first)
        #expect(selection.trade == scoped(trade.id))
        #expect(selection.components == [scoped(mapper.id(value.cashComponent.id))])

        let corporate = try #require(records.corporateLots.first)
        #expect(corporate.action == scoped(asset.actions[0].id))
        #expect(corporate.basis == .preserve)
        #expect(corporate.lots.map(\.lot) == [scoped(records.lots[0].id)])
        #expect(corporate.lots.map(\.quantity) == [ExactDecimal(integer: 20)])
        #expect(
            records.movementCosts == [
                movement.id: ExactQuantity(value: ExactRational(.init(integer: 61)), unit: .money(.eur))
            ])
        #expect(records.basisTreatments == [asset.actions[0].id: .fraction(try ExactDecimal("0.5"))])
        #expect(records.adjustmentCosts == [asset.actions[2].id: try Money("9", currency: .eur)])
    }

    @Test("Investment records of another space are refused")
    func foreignRecords() throws {
        let value = try investment()
        let mapper = LedgerRestoreMapper(source: SpaceID(), destination: destination)
        #expect(throws: DomainValidationError.scopeMismatch) { try mapper.investmentAsset(value.asset) }
        #expect(throws: DomainValidationError.scopeMismatch) { try mapper.investmentHolding(value.holding) }
    }
}
