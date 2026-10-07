import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger transfers")
struct LedgerTransferTests {
    @Test("Bilateral foreign transfer retains accepted conversion")
    func foreignBilateralNeedsBasis() throws {
        let source = try side(space: SpaceID(), amount: Money("-100", currency: .eur))
        let destination = try side(space: SpaceID(), amount: Money("90", currency: .usd))
        let spaces: Set<SpaceID> = [source.event.spaceID, destination.event.spaceID]
        let disclosure = CrossSpaceDisclosure(permittedReaderSpaces: spaces)
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        func basis(_ pair: CurrencyPair) throws -> ExchangeRateBasis {
            try ExchangeRateBasis(
                pair: pair, rate: ExactDecimal("0.9"), provenance: .init(source: "Synthetic accepted rate", date: date))
        }
        let accepted = try basis(.init(source: .eur, destination: .usd))
        let transfer = try CrossSpaceTransfer(
            source: source, destination: destination,
            terms: .init(disclosure: disclosure, conversionBasis: accepted))
        #expect(transfer.terms.conversionBasis == accepted)
        #expect(transfer.source.amount == (try Money("-100", currency: .eur)))
        #expect(transfer.destination.amount == (try Money("90", currency: .usd)))
        // 100 EUR at 0.9 is exactly 90 USD, so 91 USD is not the converted amount.
        let wrongDestination = try side(space: destination.event.spaceID, amount: Money("91", currency: .usd))
        #expect(throws: DomainValidationError.invalidValue("bilateral converted amount")) {
            try CrossSpaceTransfer(
                source: source, destination: wrongDestination,
                terms: .init(disclosure: disclosure, conversionBasis: accepted))
        }
        // A basis for the opposite pair does not describe this conversion.
        let reversed = try basis(.init(source: .usd, destination: .eur))
        #expect(throws: DomainValidationError.missingReference("bilateral conversion")) {
            try CrossSpaceTransfer(
                source: source, destination: destination,
                terms: .init(disclosure: disclosure, conversionBasis: reversed))
        }
        #expect(throws: DomainValidationError.missingReference("bilateral conversion")) {
            try CrossSpaceTransfer(source: source, destination: destination, terms: .init(disclosure: disclosure))
        }
    }

    @Test("A cross-space transfer discloses only to its own spaces and may record a conflict")
    func scopedDisclosureAndConflict() throws {
        let source = try side(space: SpaceID(), amount: Money("-100", currency: .eur))
        let destination = try side(space: SpaceID(), amount: Money("100", currency: .eur))
        let spaces: Set<SpaceID> = [source.event.spaceID, destination.event.spaceID]
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CrossSpaceTransfer(
                source: source, destination: destination,
                terms: .init(disclosure: .init(permittedReaderSpaces: spaces.union([SpaceID()]))))
        }
        let conflict = try CrossSpaceTransfer(
            source: source, destination: destination,
            terms: .init(disclosure: .init(permittedReaderSpaces: spaces), state: .conflict("Amounts disagree")))
        #expect(conflict.state == .conflict("Amounts disagree"))
    }

    @Test("Foreign transfer and fee preserve exact side amounts and one fee expense")
    func transferAndFee() throws {
        let fixture = try LedgerFixture()
        let receivingAccount = try Account(metadata: fixture.metadata, name: "Synthetic dollars", type: .bank)
        let receivingUnit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: receivingAccount.id),
            currency: .usd
        )
        let principal = try EventComponent(
            metadata: fixture.metadata, purpose: .transferPrincipal, amount: Money("100", currency: .eur)
        )
        let fee = try EventComponent(metadata: fixture.metadata, purpose: .fee, amount: Money("2", currency: .eur))
        let principalRef = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: principal.id)
        let movements = [
            try AccountMovement(
                metadata: fixture.metadata, component: principalRef, unit: fixture.unit,
                amount: Money("-100", currency: .eur)),
            try AccountMovement(
                metadata: fixture.metadata, component: principalRef, unit: receivingUnit,
                amount: Money("90", currency: .usd)),
            try AccountMovement(
                metadata: fixture.metadata,
                component: .init(spaceID: fixture.metadata.spaceID, id: fee.id), unit: fixture.unit,
                amount: Money("-2", currency: .eur)),
        ]
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.9"),
            provenance: .init(source: "Synthetic accepted rate", date: date)
        )
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date),
            content: .init(
                components: [principal, fee], movements: movements, annotations: .init(conversionRates: [rate]))
        )
        try event.validateTransferPrincipal()
        let sourceOpening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: date
        )
        let destinationOpening = try AccountOpening(
            metadata: fixture.metadata, unit: receivingUnit, amount: Money("0", currency: .usd), date: date
        )
        #expect(
            try LedgerBalance.asOf(date, opening: sourceOpening, events: [event])
                == .anchored(Money("-2", currency: .eur)))
        #expect(
            try LedgerBalance.asOf(date, opening: destinationOpening, events: [event])
                == .anchored(Money("90", currency: .usd)))
        #expect(event.components.filter { $0.purpose == .fee }.map(\.amount) == [try Money("2", currency: .eur)])
    }

    @Test("Transfer sides keep entry precision")
    func sidesKeepEntryPrecision() throws {
        let space = SpaceID()
        #expect(throws: DomainValidationError.precisionLoss) {
            try side(space: space, amount: Money("-100.005", currency: .eur))
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try side(space: space, amount: Money("100.005", currency: .eur))
        }
        let source = try side(space: space, amount: Money("-100.00", currency: .eur))
        #expect(source.amount == (try Money("-100.00", currency: .eur)))
        let destination = try side(space: SpaceID(), amount: Money("90.00", currency: .usd))
        let disclosure = CrossSpaceDisclosure(permittedReaderSpaces: [source.event.spaceID, destination.event.spaceID])
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.9"),
            provenance: .init(source: "Synthetic accepted rate", date: FinancialDate(year: 2026, month: 10, day: 3)))
        _ = try CrossSpaceTransfer(
            source: source, destination: destination,
            terms: .init(disclosure: disclosure, conversionBasis: rate))
        #expect(throws: DomainValidationError.precisionLoss) {
            try side(space: space, amount: Money("-100.004", currency: .eur))
        }
    }

    @Test("An unused conversion basis is rejected on a same-currency transfer")
    func sameCurrencyTransferRejectsBasis() throws {
        let source = try side(space: SpaceID(), amount: Money("-100", currency: .eur))
        let destination = try side(space: SpaceID(), amount: Money("100", currency: .eur))
        let disclosure = CrossSpaceDisclosure(permittedReaderSpaces: [source.event.spaceID, destination.event.spaceID])
        let unused = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.9"),
            provenance: .init(source: "Synthetic accepted rate", date: FinancialDate(year: 2026, month: 10, day: 3)))
        #expect(throws: DomainValidationError.invalidValue("bilateral conversion basis")) {
            try CrossSpaceTransfer(
                source: source, destination: destination,
                terms: .init(disclosure: disclosure, conversionBasis: unused))
        }
        _ = try CrossSpaceTransfer(source: source, destination: destination, terms: .init(disclosure: disclosure))
    }

    @Test("Bilateral conversion uses the exact rate product")
    func bilateralConversionIsExact() throws {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        func transfer(rate: String, destination amount: String) throws -> CrossSpaceTransfer {
            let source = try side(space: SpaceID(), amount: Money("-1234.56", currency: .eur))
            let destination = try side(space: SpaceID(), amount: Money(amount, currency: .usd))
            let basis = try ExchangeRateBasis(
                pair: .init(source: .eur, destination: .usd), rate: ExactDecimal(rate),
                provenance: .init(source: "Synthetic accepted rate", date: date))
            return try CrossSpaceTransfer(
                source: source, destination: destination,
                terms: .init(
                    disclosure: .init(permittedReaderSpaces: [source.event.spaceID, destination.event.spaceID]),
                    conversionBasis: basis))
        }
        // 1234.56 x 0.50000405002592016588906168999481596683 = 617.2850...096448, which rounds up to 617.29.
        let longRate = "0.50000405002592016588906168999481596683"
        _ = try transfer(rate: longRate, destination: "617.29")
        #expect(throws: DomainValidationError.invalidValue("bilateral converted amount")) {
            try transfer(rate: longRate, destination: "617.28")
        }
        _ = try transfer(rate: "0.5", destination: "617.28")
    }

    @Test("Bilateral state agrees with acknowledgements and carries a conflict reason")
    func bilateralStateIsConsistent() throws {
        let sourceSpace = SpaceID()
        let destinationSpace = SpaceID()
        let amount = try Money("100", currency: .eur)
        let disclosure = CrossSpaceDisclosure(permittedReaderSpaces: [sourceSpace, destinationSpace])
        func transfer(
            sourceAcknowledged: Bool, destinationAcknowledged: Bool, state: CrossSpaceTransferState
        ) throws -> CrossSpaceTransfer {
            try CrossSpaceTransfer(
                source: side(space: sourceSpace, amount: amount.negated(), acknowledged: sourceAcknowledged),
                destination: side(space: destinationSpace, amount: amount, acknowledged: destinationAcknowledged),
                terms: .init(disclosure: disclosure, state: state))
        }
        #expect(throws: DomainValidationError.invalidState("acknowledged pending bilateral result")) {
            try transfer(sourceAcknowledged: true, destinationAcknowledged: true, state: .pending)
        }
        #expect(throws: DomainValidationError.invalidValue("bilateral conflict reason")) {
            try transfer(sourceAcknowledged: false, destinationAcknowledged: false, state: .conflict("  "))
        }
        #expect(throws: DomainValidationError.invalidValue("bilateral conflict reason")) {
            try transfer(sourceAcknowledged: true, destinationAcknowledged: false, state: .conflict(""))
        }
        _ = try transfer(sourceAcknowledged: true, destinationAcknowledged: false, state: .pending)
        _ = try transfer(sourceAcknowledged: false, destinationAcknowledged: false, state: .pending)
        _ = try transfer(sourceAcknowledged: true, destinationAcknowledged: true, state: .complete)
        _ = try transfer(sourceAcknowledged: true, destinationAcknowledged: false, state: .conflict("Amount differs"))
    }

    @Test("Bilateral completion needs both acknowledgements and current authority")
    func bilateralCompletion() throws {
        let source = try side(space: SpaceID(), amount: Money("-100", currency: .eur), acknowledged: true)
        let destination = try side(space: SpaceID(), amount: Money("100", currency: .eur), acknowledged: true)
        let disclosure = CrossSpaceDisclosure(permittedReaderSpaces: [source.event.spaceID, destination.event.spaceID])
        let transfer = try CrossSpaceTransfer(
            source: source, destination: destination, terms: .init(disclosure: disclosure, state: .complete)
        )
        try transfer.requireAuthority([source.event.spaceID: .initial, destination.event.spaceID: .initial])
        #expect(throws: DomainValidationError.conflict) {
            try transfer.requireAuthority([source.event.spaceID: Revision(1), destination.event.spaceID: .initial])
        }
        #expect(throws: DomainValidationError.missingReference("bilateral authority")) {
            try transfer.requireAuthority([source.event.spaceID: .initial])
        }
        #expect(throws: DomainValidationError.missingReference("bilateral authority")) {
            try transfer.requireAuthority([destination.event.spaceID: .initial])
        }
        #expect(throws: DomainValidationError.conflict) {
            try transfer.requireAuthority([source.event.spaceID: .initial, destination.event.spaceID: Revision(2)])
        }
        let pendingSource = try side(space: source.event.spaceID, amount: source.amount)
        #expect(throws: DomainValidationError.invalidState("unacknowledged bilateral result")) {
            try CrossSpaceTransfer(
                source: pendingSource, destination: destination, terms: .init(disclosure: disclosure, state: .complete)
            )
        }
    }

    @Test("Side events must match the transfer they belong to")
    func sideEventsReconcileWithTransfer() throws {
        let outgoingSpace = try LedgerFixture()
        let incomingSpace = try LedgerFixture()
        let transferID = EntityID<CrossSpaceTransfer>()
        let sourceEventID = EntityID<LedgerEvent>()
        let destinationEventID = EntityID<LedgerEvent>()
        let source = try TransferSide(
            event: .init(spaceID: outgoingSpace.metadata.spaceID, id: sourceEventID),
            command: .init(spaceID: outgoingSpace.metadata.spaceID, id: .init()),
            amount: Money("-100", currency: .eur), accessRevision: .initial)
        let destination = try TransferSide(
            event: .init(spaceID: incomingSpace.metadata.spaceID, id: destinationEventID),
            command: .init(spaceID: incomingSpace.metadata.spaceID, id: .init()),
            amount: Money("100", currency: .eur), accessRevision: .initial)
        let transfer = try CrossSpaceTransfer(
            id: transferID, source: source, destination: destination,
            terms: .init(
                disclosure: .init(permittedReaderSpaces: [source.event.spaceID, destination.event.spaceID])))
        let outgoing = try sideEvent(
            outgoingSpace, id: sourceEventID, correlation: transferID, direction: .outgoing, amount: "-100")
        let incoming = try sideEvent(
            incomingSpace, id: destinationEventID, correlation: transferID, direction: .incoming, amount: "100")
        try transfer.requireSideEvents(source: outgoing, destination: incoming)

        let otherCorrelation = try sideEvent(
            outgoingSpace, id: sourceEventID, correlation: .init(), direction: .outgoing, amount: "-100")
        #expect(throws: DomainValidationError.invalidValue("bilateral correlation")) {
            try transfer.requireSideEvents(source: otherCorrelation, destination: incoming)
        }
        let reversedSource = try sideEvent(
            outgoingSpace, id: sourceEventID, correlation: transferID, direction: .incoming, amount: "100")
        #expect(throws: DomainValidationError.invalidValue("bilateral side direction")) {
            try transfer.requireSideEvents(source: reversedSource, destination: incoming)
        }
        let reversedDestination = try sideEvent(
            incomingSpace, id: destinationEventID, correlation: transferID, direction: .outgoing, amount: "-100")
        #expect(throws: DomainValidationError.invalidValue("bilateral side direction")) {
            try transfer.requireSideEvents(source: outgoing, destination: reversedDestination)
        }
        let otherID = try sideEvent(
            outgoingSpace, id: .init(), correlation: transferID, direction: .outgoing, amount: "-100")
        #expect(throws: DomainValidationError.missingReference("bilateral side event")) {
            try transfer.requireSideEvents(source: otherID, destination: incoming)
        }
        let otherSpace = try sideEvent(
            incomingSpace, id: sourceEventID, correlation: transferID, direction: .outgoing, amount: "-100")
        #expect(throws: DomainValidationError.missingReference("bilateral side event")) {
            try transfer.requireSideEvents(source: otherSpace, destination: incoming)
        }
        let otherAmount = try sideEvent(
            outgoingSpace, id: sourceEventID, correlation: transferID, direction: .outgoing, amount: "-99")
        #expect(throws: DomainValidationError.invalidValue("bilateral side amount")) {
            try transfer.requireSideEvents(source: otherAmount, destination: incoming)
        }
    }

    @Test("Default local transfer cannot omit its credit side")
    func localSideRequired() throws {
        let fixture = try LedgerFixture()
        let principal = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata,
            purpose: .transferPrincipal, amount: Money("100", currency: .eur)
        )
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        #expect(throws: DomainValidationError.invalidValue("transfer sides")) {
            try LedgerEvent(
                metadata: fixture.metadata, dates: .init(financialDate: date),
                content: .init(components: [principal], movements: [fixture.movement("-100")])
            )
        }
    }

    @Test("Explicit bilateral event has one scoped side with stated direction")
    func bilateralEventSide() throws {
        let fixture = try LedgerFixture()
        let principal = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata,
            purpose: .transferPrincipal, amount: Money("100", currency: .eur)
        )
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let correlation = EntityID<CrossSpaceTransfer>()
        let annotations = LedgerEventAnnotations(
            transferTopology: .bilateralSide(correlation: correlation, direction: .outgoing))
        let content = LedgerEventContent(
            components: [principal], movements: [try fixture.movement("-100")], annotations: annotations
        )
        let event = try LedgerEvent(metadata: fixture.metadata, dates: .init(financialDate: date), content: content)
        #expect(event.movements.count == 1)
        #expect(event.movements[0].accountUnit.spaceID == fixture.metadata.spaceID)
        #expect(throws: DomainValidationError.invalidValue("bilateral event direction")) {
            try LedgerEvent(
                metadata: fixture.metadata, dates: .init(financialDate: date),
                content: .init(
                    components: [principal], movements: [fixture.movement("100")], annotations: annotations
                )
            )
        }
    }

    private func sideEvent(
        _ fixture: LedgerFixture, id: EntityID<LedgerEvent>, correlation: EntityID<CrossSpaceTransfer>,
        direction: TransferDirection, amount: String
    ) throws -> LedgerEvent {
        let value = try Money(amount, currency: .eur)
        let principal = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata, purpose: .transferPrincipal,
            amount: value.isNegative ? value.negated() : value)
        return try LedgerEvent(
            id: id, metadata: fixture.metadata,
            dates: .init(financialDate: FinancialDate(year: 2026, month: 10, day: 3)),
            content: .init(
                components: [principal], movements: [fixture.movement(amount)],
                annotations: .init(transferTopology: .bilateralSide(correlation: correlation, direction: direction))))
    }

    @Test("A foreign-currency debt principal reads in the movement currency and keeps the credit side rule")
    func foreignDebtPrincipal() throws {
        let fixture = try LedgerFixture()
        let cash = try usdUnit(fixture, type: .cash)
        let card = try usdUnit(fixture, type: .credit)
        let bank = try usdUnit(fixture, type: .bank)
        let event = try debtEvent(fixture, debit: cash.unit, credit: card.unit)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [cash.account, card.account], units: [cash.unit, card.unit],
            events: [event])
        #expect(book.events == [event])
        let withoutCard = try debtEvent(fixture, debit: cash.unit, credit: bank.unit)
        #expect(throws: DomainValidationError.invalidValue("balanced debt credit side")) {
            try LedgerBook(
                spaceID: fixture.metadata.spaceID, accounts: [cash.account, bank.account],
                units: [cash.unit, bank.unit], events: [withoutCard])
        }
    }

    @Test("Principal movements net per unit before the received amount is compared")
    func principalNetting() throws {
        let fixture = try LedgerFixture()
        let first = fixture.unit
        let second = try unit(fixture, currency: .eur)
        for purpose in [ComponentPurpose.transferPrincipal, .debtPrincipal] {
            let offsetting = [(first, "-100", Currency.eur), (first, "50", .eur), (second, "50", .eur)]
            #expect(throws: DomainValidationError.invalidValue("transfer amount")) {
                try principalEvent(fixture, purpose: purpose, legs: offsetting)
            }
            _ = try principalEvent(fixture, purpose: purpose, legs: [(first, "-100", .eur), (second, "100", .eur)])
        }
        // A net-only purpose keeps its rule: one unit's offsetting movements still reconcile on the total.
        let asset = try principalEvent(
            fixture, purpose: .assetPrincipal, legs: [(first, "-150", .eur), (first, "50", .eur)], amount: "100")
        #expect(asset.movements.count == 2)
    }

    @Test("A cross-currency transfer has one net-outgoing and one net-incoming currency")
    func crossCurrencyTransferShape() throws {
        let fixture = try LedgerFixture()
        let first = fixture.unit
        let second = try unit(fixture, currency: .eur)
        let dollars = try unit(fixture, currency: .usd)
        let moreDollars = try unit(fixture, currency: .usd)
        let rubles = try unit(fixture, currency: .rub)
        let shape = DomainValidationError.invalidValue("cross-currency transfer sides")
        // Money created: the EUR side nets to zero and the USD side adds 110.
        #expect(throws: shape) {
            try principalEvent(
                fixture, purpose: .transferPrincipal,
                legs: [(first, "-100", .eur), (second, "100", .eur), (dollars, "110", .usd)], rate: "1.10")
        }
        // The USD currency mixes an incoming and an outgoing unit.
        #expect(throws: shape) {
            try principalEvent(
                fixture, purpose: .transferPrincipal,
                legs: [(first, "-100", .eur), (dollars, "200", .usd), (moreDollars, "-90", .usd)], rate: "1.10")
        }
        #expect(throws: shape) {
            try principalEvent(
                fixture, purpose: .transferPrincipal,
                legs: [(first, "-100", .eur), (dollars, "110", .usd), (rubles, "9000", .rub)], rate: "1.10",
                extraRate: ("90", .rub))
        }
        _ = try principalEvent(
            fixture, purpose: .transferPrincipal, legs: [(first, "-100", .eur), (dollars, "110", .usd)], rate: "1.10")
        let split = try principalEvent(
            fixture, purpose: .transferPrincipal,
            legs: [(first, "-60", .eur), (second, "-40", .eur), (dollars, "110", .usd)], rate: "1.10")
        #expect(split.movements.count == 3)
    }

    @Test("A cross-currency transfer with two wrong amounts reports the same error in every process")
    func crossCurrencyAmountsAreChecked() throws {
        let fixture = try LedgerFixture()
        let first = fixture.unit
        let dollars = try unit(fixture, currency: .usd)
        // Both the EUR side (90 of 100) and the USD side (100 of 110) are wrong.
        #expect(throws: DomainValidationError.invalidValue("component movement amount")) {
            try principalEvent(
                fixture, purpose: .transferPrincipal, legs: [(first, "-90", .eur), (dollars, "100", .usd)], rate: "1.10"
            )
        }
    }

    private func usdUnit(_ fixture: LedgerFixture, type: AccountType) throws -> (account: Account, unit: AccountUnit) {
        let account = try Account(metadata: fixture.metadata, name: "Synthetic \(type)", type: type)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: .usd)
        return (account, unit)
    }

    /// A 100 EUR debt principal paid as 110 USD at an accepted 1.10 rate.
    private func debtEvent(_ fixture: LedgerFixture, debit: AccountUnit, credit: AccountUnit) throws -> LedgerEvent {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .debtPrincipal, amount: Money("100", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let movements = [
            try AccountMovement(
                metadata: fixture.metadata, component: reference, unit: debit, amount: Money("-110", currency: .usd)),
            try AccountMovement(
                metadata: fixture.metadata, component: reference, unit: credit, amount: Money("110", currency: .usd)),
        ]
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.10"),
            provenance: .init(source: "Synthetic accepted rate", date: date))
        return try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date),
            content: .init(components: [component], movements: movements, annotations: .init(conversionRates: [rate])))
    }

    private func unit(_ fixture: LedgerFixture, currency: Currency) throws -> AccountUnit {
        let account = try Account(metadata: fixture.metadata, name: "Synthetic account", type: .bank)
        return try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: currency)
    }

    /// A 100 EUR principal component booked as the given movements, with an optional accepted EUR to USD rate.
    private func principalEvent(
        _ fixture: LedgerFixture, purpose: ComponentPurpose, legs: [(AccountUnit, String, Currency)],
        amount: String = "100", rate: String? = nil, extraRate: (String, Currency)? = nil
    ) throws -> LedgerEvent {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: purpose, amount: Money(amount, currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let movements = try legs.map {
            try AccountMovement(
                metadata: fixture.metadata, component: reference, unit: $0.0,
                amount: Money($0.1, currency: $0.2))
        }
        var rates: [ExchangeRateBasis] = []
        if let rate {
            rates.append(
                try ExchangeRateBasis(
                    pair: .init(source: .eur, destination: .usd), rate: ExactDecimal(rate),
                    provenance: .init(source: "Synthetic accepted rate", date: date)))
        }
        if let extraRate {
            rates.append(
                try ExchangeRateBasis(
                    pair: .init(source: .eur, destination: extraRate.1), rate: ExactDecimal(extraRate.0),
                    provenance: .init(source: "Synthetic accepted rate", date: date)))
        }
        return try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date),
            content: .init(components: [component], movements: movements, annotations: .init(conversionRates: rates)))
    }

    private func side(space: SpaceID, amount: Money, acknowledged: Bool = false) throws -> TransferSide {
        try TransferSide(
            event: .init(spaceID: space, id: .init()), command: .init(spaceID: space, id: .init()),
            amount: amount, accessRevision: .initial, acknowledged: acknowledged
        )
    }
}
