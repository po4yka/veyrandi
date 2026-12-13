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
        let wrongDestination = try side(space: destination.event.spaceID, amount: Money("91", currency: .usd))
        #expect(throws: DomainValidationError.invalidValue("bilateral converted amount")) {
            try CrossSpaceTransfer(
                source: source, destination: wrongDestination,
                terms: .init(disclosure: disclosure, conversionBasis: accepted))
        }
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
            metadata: fixture.metadata, dates: .init(financialDate: date, recordedAt: Date(timeIntervalSince1970: 0)),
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
        let transferID = EntityID<TransferCorrelation>()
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

    @Test("A removed side event cannot back a transfer")
    func removedSideEventFails() throws {
        let outgoingSpace = try LedgerFixture()
        let incomingSpace = try LedgerFixture()
        let transferID = EntityID<TransferCorrelation>()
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
        let removed = LifecycleState.trashed(removedAt: Date(timeIntervalSince1970: 100))
        let outgoing = try sideEvent(
            outgoingSpace, id: sourceEventID, correlation: transferID, direction: .outgoing, amount: "-100")
        let incoming = try sideEvent(
            incomingSpace, id: destinationEventID, correlation: transferID, direction: .incoming, amount: "100")
        let removedOutgoing = try sideEvent(
            outgoingSpace, id: sourceEventID, correlation: transferID, direction: .outgoing, amount: "-100",
            state: removed)
        let removedIncoming = try sideEvent(
            incomingSpace, id: destinationEventID, correlation: transferID, direction: .incoming, amount: "100",
            state: removed)
        try transfer.requireSideEvents(source: outgoing, destination: incoming)
        #expect(throws: DomainValidationError.invalidState("bilateral side event")) {
            try transfer.requireSideEvents(source: removedOutgoing, destination: incoming)
        }
        #expect(throws: DomainValidationError.invalidState("bilateral side event")) {
            try transfer.requireSideEvents(source: outgoing, destination: removedIncoming)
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
                metadata: fixture.metadata,
                dates: .init(financialDate: date, recordedAt: Date(timeIntervalSince1970: 0)),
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
        let correlation = EntityID<TransferCorrelation>()
        let annotations = LedgerEventAnnotations(
            transferTopology: .bilateralSide(correlation: correlation, direction: .outgoing))
        let content = LedgerEventContent(
            components: [principal], movements: [try fixture.movement("-100")], annotations: annotations
        )
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date, recordedAt: Date(timeIntervalSince1970: 0)),
            content: content)
        #expect(event.movements.count == 1)
        #expect(event.movements[0].accountUnit.spaceID == fixture.metadata.spaceID)
        #expect(throws: DomainValidationError.invalidValue("bilateral event direction")) {
            try LedgerEvent(
                metadata: fixture.metadata,
                dates: .init(financialDate: date, recordedAt: Date(timeIntervalSince1970: 0)),
                content: .init(
                    components: [principal], movements: [fixture.movement("100")], annotations: annotations
                )
            )
        }
    }

    private func sideEvent(
        _ fixture: LedgerFixture, id: EntityID<LedgerEvent>, correlation: EntityID<TransferCorrelation>,
        direction: TransferDirection, amount: String, state: LifecycleState = .active
    ) throws -> LedgerEvent {
        let value = try Money(amount, currency: .eur)
        let metadata = try RecordMetadata(
            spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt,
            updatedAt: { if case .trashed(let removedAt) = state { removedAt } else { nil } }(), state: state)
        let principal = try EventComponent(
            id: fixture.componentReference.id, metadata: metadata, purpose: .transferPrincipal,
            amount: value.isNegative ? value.negated() : value)
        let movement = try AccountMovement(
            metadata: metadata, component: fixture.componentReference, unit: fixture.unit, amount: value)
        return try LedgerEvent(
            id: id, metadata: metadata,
            dates: .init(
                financialDate: FinancialDate(year: 2026, month: 10, day: 3),
                recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [principal], movements: [movement],
                annotations: .init(transferTopology: .bilateralSide(correlation: correlation, direction: direction))))
    }

    private func side(space: SpaceID, amount: Money, acknowledged: Bool = false) throws -> TransferSide {
        try TransferSide(
            event: .init(spaceID: space, id: .init()), command: .init(spaceID: space, id: .init()),
            amount: amount, accessRevision: .initial, acknowledged: acknowledged
        )
    }
}
