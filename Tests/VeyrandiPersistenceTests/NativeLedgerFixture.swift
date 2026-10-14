import Foundation
import VeyrandiCore

/// Two explicitly created EUR accounts: 500 and 100. A 100 transfer with a 2 fee yields 398 and 200.
struct NativeLedgerFixture {
    let space = SpaceID()
    let instant = Date(timeIntervalSince1970: 1_790_208_000)
    let day: FinancialDate
    let device = UUID()
    let syntheticReadStoreID = UUID()
    let owner: LocalIdentity
    let source: Account
    let destination: Account
    let sourceUnit: AccountUnit
    let destinationUnit: AccountUnit
    let sourceOpening: AccountOpening
    let destinationOpening: AccountOpening

    init() throws {
        owner = try .init(displayName: "Synthetic local owner")
        day = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        source = try Account(metadata: metadata, name: "Source", type: .bank)
        destination = try Account(metadata: metadata, name: "Destination", type: .cash)
        sourceUnit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: source.id), currency: .eur)
        destinationUnit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: space, id: destination.id), currency: .eur)
        sourceOpening = try AccountOpening(
            metadata: metadata, unit: sourceUnit, amount: Money("500", currency: .eur), date: day)
        destinationOpening = try AccountOpening(
            metadata: metadata, unit: destinationUnit, amount: Money("100", currency: .eur), date: day)
    }

    // A stable synthetic adapter assertion for pure draft serialization tests only.
    func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: syntheticReadStoreID,
                storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }

    func setup() throws -> LedgerCommand {
        try command(
            "setup",
            [
                .account(source), .account(destination), .unit(sourceUnit), .unit(destinationUnit),
                .opening(sourceOpening), .opening(destinationOpening),
            ])
    }

    func command(
        _ digest: String, _ operations: [LedgerCommandOperation], identity: CommandIdentity? = nil,
        detailed: Bool = false
    ) throws -> LedgerCommand {
        try LedgerCommand(
            identity: identity ?? CommandIdentity(payloadDigest: digest), operations: operations,
            authorDeviceID: device, detailedHistory: detailed)
    }

    func transfer() throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let principal = try EventComponent(
            metadata: metadata, purpose: .transferPrincipal, amount: Money("100", currency: .eur))
        let fee = try EventComponent(metadata: metadata, purpose: .fee, amount: Money("2", currency: .eur))
        let principalRef = ScopedReference<EventComponent>(spaceID: space, id: principal.id)
        let feeRef = ScopedReference<EventComponent>(spaceID: space, id: fee.id)
        let moves = [
            try AccountMovement(
                metadata: metadata, component: principalRef, unit: sourceUnit, amount: Money("-100", currency: .eur)),
            try AccountMovement(
                metadata: metadata, component: principalRef, unit: destinationUnit, amount: Money("100", currency: .eur)
            ),
            try AccountMovement(
                metadata: metadata, component: feeRef, unit: sourceUnit, amount: Money("-2", currency: .eur)),
        ]
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: instant),
            content: .init(components: [principal, fee], movements: moves))
    }
}
