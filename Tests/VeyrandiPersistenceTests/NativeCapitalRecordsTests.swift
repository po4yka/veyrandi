import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativePortfolioReviewTests {
    private func query(_ fixture: NativeLedgerFixture) throws -> NativeOverviewQuery {
        try NativeOverviewQuery(
            period: .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30)),
            today: fixture.day, firstWeekday: 2, reportingCurrency: .eur, rates: [],
            valuationInstant: fixture.instant, timeZone: TimeZone(identifier: "UTC") ?? .gmt)
    }

    /// Two owned assets: A worth 300 and B worth 100, so A has 75 percent and B has 25 percent.
    private func twoAssets(_ fixture: NativeLedgerFixture, priceB: Bool = true) throws -> FinancialEngineRead {
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        for (name, price) in [("A", "30"), ("B", priceB ? "10" : "")] {
            let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
            let asset = Asset(
                metadata: metadata,
                definition: try .init(name: name, kind: .share, unitName: "shares", quantityPrecision: 2))
            let reference = ScopedReference<Asset>(spaceID: fixture.space, id: asset.id)
            let anchor = try fixture.day.adding(days: -1)
            let position = try AssetPosition(
                metadata: metadata, asset: reference,
                basis: .init(quantity: .init("10"), ownership: .one, cost: Money("100", currency: .eur), asOf: anchor))
            let lot = try CostLot(
                metadata: metadata, position: .init(spaceID: fixture.space, id: position.id),
                basis: .init(acquired: anchor, quantity: .init("10"), cost: Money("100", currency: .eur)))
            var owner = try InvestmentAsset(asset: asset)
            if !price.isEmpty {
                let quote = try PriceObservation(
                    metadata: metadata, asset: reference,
                    basis: .init(
                        unitPrice: Money(price, currency: .eur), financialDate: fixture.day,
                        observedAt: fixture.instant,
                        origin: .manual))
                owner = try .init(
                    asset: asset, quotes: [quote], selectedQuote: .init(spaceID: fixture.space, id: quote.id))
            }
            let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
            book = try book.applying(
                fixture.command(name, [.investmentAsset(owner), .investmentHolding(holding)]), at: fixture.instant
            ).book
        }
        return try fixture.read(book)
    }

    private func setTargets(
        _ fixture: NativeLedgerFixture, _ read: FinancialEngineRead, first: String?, second: String?
    ) throws -> FinancialEngineRead {
        let assets = read.ledger.capital.assets
        let prepared = try NativePortfolioTargetsPreparation.prepare(
            .init(
                targets: [
                    assets[0].asset.id: try first.map { try ExactDecimal($0) },
                    assets[1].asset.id: try second.map { try ExactDecimal($0) },
                ], operationID: UUID(), query: query(fixture)), read: read, deviceID: fixture.device,
            at: fixture.instant)
        return try fixture.read(read.ledger.applying(prepared.command, at: fixture.instant).book)
    }

    @Test func completeTargetsGiveAdjustmentEstimatesAndKeepCash() throws {
        let fixture = try NativeLedgerFixture()
        let read = try setTargets(fixture, twoAssets(fixture), first: "0.5", second: "0.5")
        let review = try NativePortfolioReview.read(read, query: query(fixture))
        #expect(review.state == .ready)
        #expect(review.total == (try Money("400", currency: .eur)))
        #expect(review.lines[0].currentWeight == (try ExactRational(ExactDecimal("0.75"))))
        #expect(review.lines[0].target == (try ExactDecimal("0.5")))
        // Half of 400 is 200: sell 100 of A, buy 100 of B.
        #expect(review.lines[0].adjustment == (try Money("-100", currency: .eur)))
        #expect(review.lines[1].adjustment == (try Money("100", currency: .eur)))
        let balance = try read.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
        #expect(balance == .anchored(try Money("500", currency: .eur)))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(read.ledger), spaceID: fixture.space) == read.ledger)
        let restored = try LedgerRestore.rebuild(read.ledger, destination: SpaceID()).book
        #expect(restored.capital.assets.map(\.allocationTarget) == read.ledger.capital.assets.map(\.allocationTarget))
    }

    @Test func missingPricesAndIncompleteTargetsGiveNoEstimate() throws {
        let fixture = try NativeLedgerFixture()
        let unpriced = try setTargets(fixture, twoAssets(fixture, priceB: false), first: "0.5", second: "0.5")
        let missing = try NativePortfolioReview.read(unpriced, query: query(fixture))
        #expect(missing.state == .missingPrices)
        #expect(missing.total == nil)
        #expect(missing.lines.allSatisfy { $0.adjustment == nil && $0.currentWeight == nil })
        let partial = try setTargets(fixture, twoAssets(fixture), first: "0.5", second: nil)
        let incomplete = try NativePortfolioReview.read(partial, query: query(fixture))
        #expect(incomplete.state == .incompleteTargets)
        #expect(incomplete.targetTotal == (try ExactDecimal("0.5")))
        #expect(incomplete.lines[0].currentWeight == (try ExactRational(ExactDecimal("0.75"))))
        #expect(incomplete.lines.allSatisfy { $0.adjustment == nil })
    }

    @Test("The allocation limit counts the asset that a holding converted to")
    func convertedAssetTargetLimit() throws {
        let fixture = try NativeLedgerFixture()
        let base = try twoAssets(fixture).ledger
        let source = base.capital.assets[0]
        let target = Asset(metadata: source.asset.metadata, definition: source.asset.definition)
        let reference = ScopedReference<Asset>(spaceID: fixture.space, id: target.id)
        let action = try CorporateAction(
            metadata: source.asset.metadata, asset: .init(spaceID: fixture.space, id: source.asset.id),
            date: fixture.day, kind: .conversion(target: reference, ratio: .one))
        let updated = try InvestmentAsset(asset: source.asset, actions: [action])
        let original = base.capital.holdings[0]
        let lot = try #require(original.records.openingLot)
        let inventory = try CostInventoryLot(
            lot: .init(spaceID: fixture.space, id: lot.id), acquired: lot.basis.acquired,
            quantity: lot.basis.quantity, cost: lot.basis.cost.map(MoneyCalculations.quantity))
        let adjustment = CorporateLotAdjustment(
            action: .init(spaceID: fixture.space, id: action.id), lots: [inventory], basis: .preserve)
        let holding = try InvestmentHoldingPlan(
            position: original.position, costCurrency: .eur, records: .init(lots: [lot], corporateLots: [adjustment]))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: base.accounts, units: base.units, openings: base.openings,
            capital: .init(
                assets: [updated, base.capital.assets[1], try InvestmentAsset(asset: target)],
                holdings: [holding, base.capital.holdings[1]]))
        let read = try fixture.read(book)
        let query = try query(fixture)
        let other = base.capital.assets[1].asset.id
        #expect(Set(try NativePortfolioReview.read(read, query: query).lines.map(\.asset)) == [target.id, other])
        #expect(throws: DomainValidationError.portfolioTargetsExceedTotal) {
            try NativePortfolioTargetsPreparation.prepare(
                .init(
                    targets: [target.id: try ExactDecimal("0.7"), other: try ExactDecimal("0.4")],
                    operationID: UUID(), query: query), read: read, deviceID: fixture.device, at: fixture.instant)
        }
    }

    @Test func targetsOverOneHundredPercentAreRefusedAndAPriceKeepsTheTarget() throws {
        let fixture = try NativeLedgerFixture()
        let read = try twoAssets(fixture)
        let assets = read.ledger.capital.assets
        #expect(throws: DomainValidationError.portfolioTargetsExceedTotal) {
            try NativePortfolioTargetsPreparation.prepare(
                .init(
                    targets: [
                        assets[0].asset.id: try ExactDecimal("0.7"), assets[1].asset.id: try ExactDecimal("0.4"),
                    ],
                    operationID: UUID(), query: query(fixture)), read: read, deviceID: fixture.device,
                at: fixture.instant)
        }
        let targeted = try setTargets(fixture, read, first: "0.6", second: "0.4")
        var input = try NativeInvestmentPriceInput(source: targeted.ledger.capital.assets[0], cutoff: fixture.day)
        input.currency = .eur
        let price = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("31", currency: .eur), read: targeted, deviceID: fixture.device, at: fixture.instant)
        let book = try targeted.ledger.applying(price.command, at: fixture.instant).book
        #expect(book.capital.assets[0].allocationTarget == (try ExactDecimal("0.6")))
    }
}

struct NativeNoncashTests {
    private func prepare(
        _ fixture: NativeLedgerFixture, _ read: FinancialEngineRead, _ edit: (inout NativeNoncashInput) throws -> Void,
        value: String?, source: NoncashPosition? = nil, direction: NoncashDirection = .asset
    ) throws -> NativeNoncashPrepared {
        var input = NativeNoncashInput(
            spaceID: fixture.space, cutoff: fixture.day, direction: direction, source: source)
        input.valuationSource = "Manual estimate"
        try edit(&input)
        return try NativeNoncashPreparation.prepare(
            input, value: value.map { try Money($0, currency: .eur) }, read: read, deviceID: fixture.device,
            at: fixture.instant)
    }

    private func capital(_ fixture: NativeLedgerFixture, _ book: LedgerBook) throws -> NativeOverviewCapital {
        try NativeOverviewProjection.calculate(
            read: fixture.read(book),
            query: .init(
                period: .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30)),
                today: fixture.day, firstWeekday: 2, reportingCurrency: .eur, rates: [],
                valuationInstant: fixture.instant, timeZone: TimeZone(identifier: "UTC") ?? .gmt)
        ).capital
    }

    @Test func anAssetAndALiabilityChangeNetWorthAndTheCashStaysUnchanged() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let car = try prepare(
            fixture, fixture.read(book),
            {
                $0.name = "Car"; $0.ownership = try .init("0.5")
            }, value: "1000")
        var next = try book.applying(car.command, at: fixture.instant).book
        let loan = try prepare(
            fixture, fixture.read(next), { $0.name = "Family note" }, value: "200", direction: .liability)
        next = try next.applying(loan.command, at: fixture.instant).book
        let value = try capital(fixture, next)
        // 600 of cash, half of 1000 owned, and 200 owed.
        #expect(value.netWorth == (try Money("900", currency: .eur)))
        #expect(value.assetTotal == (try Money("1100", currency: .eur)))
        #expect(value.liabilityTotal == (try Money("200", currency: .eur)))
        #expect(value.assets.contains { $0.name == "Car" && $0.kind == .noncash && $0.noncashID == car.owner.id })
        #expect(value.liabilities.contains { $0.name == "Family note" })
        #expect(
            try next.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("500", currency: .eur)))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(next), spaceID: fixture.space) == next)
        #expect(try LedgerRestore.rebuild(next, destination: SpaceID()).book.capital.noncash.count == 2)
    }

    @Test func aRestoredPositionStillNamesTheRowItDuplicates() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let holding = read.ledger.capital.holdings[0]
        let prepared = try prepare(
            fixture, read,
            {
                $0.name = "Same holding"; $0.economicIdentity = "holding:\(holding.position.id.rawValue)"
            }, value: "1000")
        let book = try read.ledger.applying(prepared.command, at: fixture.instant).book
        let restored = try LedgerRestore.rebuild(book, destination: SpaceID()).book
        let named = try #require(restored.capital.holdings.first)
        #expect(named.position.id != holding.position.id)
        #expect(
            restored.capital.noncash.first?.definition.economicIdentity == "holding:\(named.position.id.rawValue)")
    }

    @Test func aNewValuationKeepsTheOriginalAndTheChartReadsSparseHistory() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let first = try prepare(
            fixture, fixture.read(book),
            {
                $0.name = "Flat"; $0.date = try .init(year: 2026, month: 8, day: 10)
            }, value: "1000")
        let one = try book.applying(first.command, at: fixture.instant).book
        let second = try prepare(
            fixture, fixture.read(one), { $0.date = fixture.day }, value: "1500", source: one.capital.noncash[0])
        let two = try one.applying(second.command, at: fixture.instant).book
        let position = two.capital.noncash[0]
        #expect(
            position.valuations.map(\.value) == [try Money("1000", currency: .eur), try Money("1500", currency: .eur)])
        #expect(
            try position.ownedValue(asOf: .init(year: 2026, month: 8, day: 31))?.value == .init(ExactDecimal("1000")))
        #expect(try position.ownedValue(asOf: .init(year: 2026, month: 8, day: 9)) == nil)
        let monthly = try capital(fixture, two).monthly
        // Today states 600 of cash and the latest value, 1500.
        #expect(monthly.last?.netWorth == (try Money("2100", currency: .eur)))
        // A command that drops a valuation is refused, so the first value cannot be lost.
        let dropped = try NoncashPosition(
            id: position.id, metadata: position.metadata, definition: position.definition,
            valuations: [position.valuations[1]])
        let command = try fixture.command(
            "drop", [.noncashPosition(dropped)],
            identity: .init(
                payloadDigest: "drop",
                expectedRevisions: [
                    .init(
                        target: .noncashPosition(.init(spaceID: fixture.space, id: position.id)),
                        revision: position.metadata.revision)
                ]))
        #expect(throws: DomainValidationError.self) { try two.applying(command, at: fixture.instant) }
    }

    @Test func aStaleValueStaysAndAnExcludedPositionDoesNotCount() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let stale = try prepare(
            fixture, fixture.read(book),
            {
                $0.name = "Old"; $0.freshnessDays = 10; $0.date = try .init(year: 2026, month: 8, day: 1)
            }, value: "100")
        let one = try book.applying(stale.command, at: fixture.instant).book
        #expect(try one.capital.noncash[0].isStale(asOf: fixture.day))
        #expect(try capital(fixture, one).netWorth == (try Money("700", currency: .eur)))
        let excluded = try prepare(
            fixture, fixture.read(one),
            {
                $0.name = "Skip"; $0.included = false
            }, value: "999")
        let two = try one.applying(excluded.command, at: fixture.instant).book
        #expect(try capital(fixture, two).netWorth == (try Money("700", currency: .eur)))
    }

    @Test func theSameEconomicPositionCountsOnceAndAConflictIsIncomplete() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let unitRow = "unit:\(fixture.sourceUnit.id.rawValue)"
        let same = try prepare(
            fixture, fixture.read(book),
            {
                $0.name = "Same"; $0.economicIdentity = unitRow
            }, value: "500")
        let one = try book.applying(same.command, at: fixture.instant).book
        #expect(try capital(fixture, one).netWorth == (try Money("600", currency: .eur)))
        let different = try prepare(
            fixture, fixture.read(one),
            {
                $0.name = "Different"; $0.economicIdentity = unitRow
            }, value: "501")
        let two = try one.applying(different.command, at: fixture.instant).book
        #expect(try capital(fixture, two).netWorth == nil)
    }

    @Test func aFutureValuationAndAStaleReviewAreRefused() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        #expect(throws: DomainValidationError.self) {
            try prepare(
                fixture, fixture.read(book),
                {
                    $0.name = "Future"; $0.date = try fixture.day.adding(days: 1)
                },
                value: "1")
        }
        let first = try prepare(fixture, fixture.read(book), { $0.name = "Item" }, value: "1")
        let one = try book.applying(first.command, at: fixture.instant).book
        let edit = try prepare(
            fixture, fixture.read(one), { $0.name = "Renamed" }, value: nil, source: one.capital.noncash[0])
        let two = try one.applying(edit.command, at: fixture.instant).book
        #expect(two.capital.noncash[0].definition.name == "Renamed")
        #expect(two.capital.noncash[0].valuations.count == 1)
        // The replayed identity is accepted once; a new command on the old revision is a conflict.
        #expect(try two.applying(edit.command, at: fixture.instant).replayed)
        let stale = try prepare(
            fixture, fixture.read(one), { $0.name = "Other" }, value: nil, source: one.capital.noncash[0])
        #expect(throws: DomainValidationError.conflict) { try two.applying(stale.command, at: fixture.instant) }
    }
}
