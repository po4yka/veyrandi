import Foundation
import Testing
@testable import VeyrandiCore

@Suite("Investment owner commands")
struct InvestmentOwnerCommandTests {
    /// A book with one share asset and one holding of 10 shares from one opening lot.
    private struct Scenario {
        let space = SpaceID()
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let metadata: RecordMetadata
        let day: FinancialDate
        let asset: Asset
        let position: AssetPosition
        let lot: CostLot
        let book: LedgerBook

        init() throws {
            metadata = try RecordMetadata(spaceID: space, createdAt: instant)
            day = try FinancialDate(year: 2026, month: 9, day: 24)
            asset = Asset(
                metadata: metadata,
                definition: try .init(name: "Synthetic share", kind: .share, unitName: "shares", quantityPrecision: 2))
            position = try AssetPosition(
                metadata: metadata, asset: .init(spaceID: space, id: asset.id),
                basis: .init(
                    quantity: .init(integer: 10), ownership: .init("0.5"), cost: Money("100", currency: .eur),
                    asOf: day))
            lot = try CostLot(
                metadata: metadata, position: .init(spaceID: space, id: position.id),
                basis: .init(acquired: day, quantity: .init(integer: 10), cost: Money("100", currency: .eur)))
            let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
            let create = try LedgerCommand(
                identity: .init(payloadDigest: "create"),
                operations: [.investmentAsset(.init(asset: asset)), .investmentHolding(holding)],
                authorDeviceID: UUID())
            book = try LedgerBook(spaceID: space).applying(create, at: instant).book
        }

        var assetReference: ScopedReference<Asset> { .init(spaceID: space, id: asset.id) }
        var positionReference: ScopedReference<AssetPosition> { .init(spaceID: space, id: position.id) }

        func quote(_ price: String) throws -> PriceObservation {
            try PriceObservation(
                metadata: metadata, asset: assetReference,
                basis: .init(
                    unitPrice: Money(price, currency: .eur), financialDate: day, observedAt: instant, origin: .manual))
        }

        func split(on date: FinancialDate) throws -> CorporateAction {
            try CorporateAction(
                metadata: metadata, asset: assetReference, date: date, kind: .split(ratio: .init(integer: 2)))
        }

        func apply(
            _ operation: LedgerCommandOperation, to book: LedgerBook? = nil, digest: String,
            expected: [ExpectedLedgerRevision] = []
        ) throws -> LedgerBook {
            let command = try LedgerCommand(
                identity: .init(payloadDigest: digest, expectedRevisions: expected), operations: [operation],
                authorDeviceID: UUID())
            return try (book ?? self.book).applying(command, at: instant).book
        }

        func assetRevision(in book: LedgerBook) throws -> ExpectedLedgerRevision {
            let current = try #require(book.capital.assets.first { $0.asset.id == asset.id })
            return .init(target: .asset(assetReference), revision: current.asset.metadata.revision)
        }

        var holdingRevision: ExpectedLedgerRevision {
            .init(target: .assetPosition(positionReference), revision: .initial)
        }
    }

    @Test("A new quote is added and an unchanged quote keeps its accepted record")
    func quoteHistoryGrows() throws {
        let scenario = try Scenario()
        let first = try scenario.quote("20")
        let priced = try scenario.apply(
            .investmentAsset(.init(asset: scenario.asset, quotes: [first])), digest: "first quote",
            expected: [scenario.assetRevision(in: scenario.book)])
        let accepted = try #require(priced.capital.assets.first?.quotes.first)
        let second = try scenario.quote("21")
        let repriced = try scenario.apply(
            .investmentAsset(.init(asset: scenario.asset, quotes: [first, second])), to: priced,
            digest: "second quote", expected: [scenario.assetRevision(in: priced)])
        let saved = try #require(repriced.capital.assets.first)
        #expect(saved.quotes.map(\.id) == [first.id, second.id])
        #expect(saved.quotes[0] == accepted)
        #expect(saved.quotes[1].basis.unitPrice == (try Money("21", currency: .eur)))
        #expect(saved.quotes[1].metadata.revision == .initial)
        #expect(saved.asset.metadata.revision == Revision(2))
    }

    @Test("An asset update cannot remove a quote or add a corporate action")
    func assetHistoryIsKept() throws {
        let scenario = try Scenario()
        let first = try scenario.quote("20")
        let priced = try scenario.apply(
            .investmentAsset(.init(asset: scenario.asset, quotes: [first])), digest: "first quote",
            expected: [scenario.assetRevision(in: scenario.book)])
        let expected = [try scenario.assetRevision(in: priced)]
        let error = DomainValidationError.invalidState("investment history removal or unreviewed action")
        #expect(throws: error) {
            try scenario.apply(
                .investmentAsset(.init(asset: scenario.asset, quotes: [scenario.quote("21")])), to: priced,
                digest: "drop quote", expected: expected)
        }
        #expect(throws: error) {
            try scenario.apply(
                .investmentAsset(
                    .init(asset: scenario.asset, quotes: [first], actions: [scenario.split(on: scenario.day)])),
                to: priced, digest: "add action", expected: expected)
        }
    }

    @Test("A new asset cannot arrive with a corporate action")
    func newAssetAction() throws {
        let scenario = try Scenario()
        let other = Asset(metadata: scenario.metadata, definition: scenario.asset.definition)
        let action = try CorporateAction(
            metadata: scenario.metadata, asset: .init(spaceID: scenario.space, id: other.id), date: scenario.day,
            kind: .split(ratio: .init(integer: 2)))
        #expect(throws: DomainValidationError.invalidState("investment action requires review")) {
            try scenario.apply(.investmentAsset(.init(asset: other, actions: [action])), digest: "new asset")
        }
    }

    @Test("A holding without effective history can change its basis but not its records or asset")
    func holdingUpdate() throws {
        let scenario = try Scenario()
        let basis = try PositionBasis(
            quantity: .init(integer: 10), ownership: .one, cost: Money("100", currency: .eur), asOf: scenario.day)
        let updated = try AssetPosition(
            id: scenario.position.id, metadata: scenario.metadata, asset: scenario.assetReference, basis: basis)
        let changed = try scenario.apply(
            .investmentHolding(.init(position: updated, costCurrency: .eur, records: .init(lots: [scenario.lot]))),
            digest: "ownership", expected: [scenario.holdingRevision])
        let saved = try #require(changed.capital.holdings.first)
        #expect(saved.position.basis.ownership == .one)
        #expect(saved.position.metadata.revision == Revision(1))
        #expect(saved.records.lots == [scenario.lot])

        let error = DomainValidationError.invalidState("investment history requires reviewed command")
        let extraLot = try CostLot(
            metadata: scenario.metadata, position: scenario.positionReference,
            basis: .init(acquired: scenario.day, quantity: .init(integer: 1)))
        #expect(throws: error) {
            try scenario.apply(
                .investmentHolding(
                    .init(position: updated, costCurrency: .eur, records: .init(lots: [scenario.lot, extraLot]))),
                digest: "extra lot", expected: [scenario.holdingRevision])
        }
        let otherAsset = try AssetPosition(
            id: scenario.position.id, metadata: scenario.metadata,
            asset: .init(spaceID: scenario.space, id: .init()), basis: basis)
        #expect(throws: error) {
            try scenario.apply(
                .investmentHolding(
                    .init(position: otherAsset, costCurrency: .eur, records: .init(lots: [scenario.lot]))),
                digest: "other asset", expected: [scenario.holdingRevision])
        }
    }

    /// A working read whose holding has one trade in a given state, and that position with a changed basis or account.
    private struct AnchoredHolding {
        let read: LedgerCommandWorkingRead
        let plan: InvestmentHoldingPlan
        let ownership: AssetPosition
        let account: AssetPosition

        func changed(_ position: AssetPosition) throws -> InvestmentHoldingPlan {
            try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: plan.records)
        }
    }

    /// `asMovement` holds the history as an asset movement instead of a trade.
    private func anchoredHolding(
        _ scenario: Scenario, trade state: LifecycleState, asMovement: Bool = false
    ) throws -> AnchoredHolding {
        let metadata = try RecordMetadata.fixture(spaceID: scenario.space, createdAt: scenario.instant, state: state)
        let trade = try Trade(
            metadata: metadata, position: scenario.positionReference,
            cashEvent: .init(spaceID: scenario.space, id: .init()),
            terms: .init(
                side: .buy, quantity: .init(integer: 10), gross: Money("100", currency: .eur),
                fees: Money("0", currency: .eur), date: scenario.day))
        let movement = try AssetMovement(
            metadata: metadata, position: scenario.positionReference,
            definition: .init(kind: .acquisition, quantity: .init(integer: 10), date: scenario.day))
        let records =
            asMovement
            ? InvestmentHoldingRecords(movements: [movement], lots: [scenario.lot])
            : InvestmentHoldingRecords(lots: [scenario.lot], trades: [trade])
        let plan = try InvestmentHoldingPlan(position: scenario.position, costCurrency: .eur, records: records)
        var read = LedgerCommandWorkingRead(book: scenario.book)
        read.holdings = [plan]
        let basis = scenario.position.basis
        let ownership = try AssetPosition(
            id: scenario.position.id, metadata: scenario.metadata, asset: scenario.assetReference,
            basis: .init(quantity: basis.quantity, ownership: .one, cost: basis.cost, asOf: basis.asOf))
        let account = try AssetPosition(
            id: scenario.position.id, metadata: scenario.metadata, asset: scenario.assetReference,
            account: .init(spaceID: scenario.space, id: .init()), basis: basis)
        return AnchoredHolding(read: read, plan: plan, ownership: ownership, account: account)
    }

    @Test("A holding with an effective trade keeps its basis and account")
    func effectiveTradeAnchorsTheHolding() throws {
        let scenario = try Scenario()
        let anchored = try anchoredHolding(scenario, trade: .active)
        for position in [anchored.ownership, anchored.account] {
            let changed = try anchored.changed(position)
            #expect(throws: DomainValidationError.invalidState("historical investment anchor")) {
                var read = anchored.read
                try read.updateInvestmentOwner(.investmentHolding(changed), at: scenario.instant)
            }
        }
        var read = anchored.read
        try read.updateInvestmentOwner(.investmentHolding(anchored.plan), at: scenario.instant)
        #expect(read.holdings.map(\.position.basis) == [scenario.position.basis])
        #expect(read.holdings.first?.position.metadata.revision == Revision(1))
    }

    @Test("A holding with an effective asset movement keeps its basis")
    func effectiveMovementAnchorsTheHolding() throws {
        let scenario = try Scenario()
        let anchored = try anchoredHolding(scenario, trade: .active, asMovement: true)
        let changed = try anchored.changed(anchored.ownership)
        #expect(throws: DomainValidationError.invalidState("historical investment anchor")) {
            var read = anchored.read
            try read.updateInvestmentOwner(.investmentHolding(changed), at: scenario.instant)
        }
        let trashed = try anchoredHolding(scenario, trade: .trashed(removedAt: scenario.instant), asMovement: true)
        var read = trashed.read
        try read.updateInvestmentOwner(.investmentHolding(trashed.changed(trashed.ownership)), at: scenario.instant)
        #expect(read.holdings.first?.position.basis.ownership == .one)
    }

    @Test("A holding whose only trade is in the trash can change its basis")
    func trashedTradeDoesNotAnchor() throws {
        let scenario = try Scenario()
        let anchored = try anchoredHolding(scenario, trade: .trashed(removedAt: scenario.instant))
        var read = anchored.read
        try read.updateInvestmentOwner(.investmentHolding(anchored.changed(anchored.ownership)), at: scenario.instant)
        #expect(read.holdings.first?.position.basis.ownership == .one)
    }

    @Test("The investment owner update refuses an operation for another owner")
    func otherOwnerOperation() throws {
        let scenario = try Scenario()
        let tag = try VeyrandiCore.Tag(metadata: scenario.metadata, name: "Broker")
        #expect(throws: DomainValidationError.invalidValue("investment owner command")) {
            var read = LedgerCommandWorkingRead(book: scenario.book)
            try read.updateInvestmentOwner(.tag(tag), at: scenario.instant)
        }
    }

    @Test("A new holding cannot arrive with movements")
    func newHoldingWithHistory() throws {
        let scenario = try Scenario()
        let position = try AssetPosition(
            metadata: scenario.metadata, asset: scenario.assetReference,
            basis: .init(quantity: .init(integer: 5), asOf: scenario.day))
        let movement = try AssetMovement(
            metadata: scenario.metadata, position: .init(spaceID: scenario.space, id: position.id),
            definition: .init(kind: .acquisition, quantity: .init(integer: 5), date: scenario.day))
        #expect(throws: DomainValidationError.invalidState("investment history requires reviewed command")) {
            try scenario.apply(
                .investmentHolding(
                    .init(position: position, costCurrency: .eur, records: .init(movements: [movement]))),
                digest: "new holding")
        }
    }
}
