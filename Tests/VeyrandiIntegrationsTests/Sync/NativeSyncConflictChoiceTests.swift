import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeSyncConflictChoiceTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    private enum Edit { case note, trash, payee, place, exchange }

    private func conflicted(_ edit: Edit = .note) async throws -> (
        NativeSyncTestDevice, NativeSyncTestDevice, NativeSyncConflict
    ) {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        try await first.commit(records.setup, at: records.start)
        try await first.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(1))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        try await correct(edit == .exchange ? .exchange : .note, on: first, first: true)
        try await correct(edit, on: second, first: false)
        _ = try await first.engine.sync()
        let status = try await second.engine.sync()
        return (first, second, try #require(status.conflicts.first))
    }

    private func correct(_ edit: Edit, on device: NativeSyncTestDevice, first: Bool) async throws {
        let read = try await device.ledger.read(spaceID: records.space)
        let event = try #require(read.ledger.events.first)
        let time = records.start.addingTimeInterval(first ? 10 : 20)
        let command: LedgerCommand
        switch edit {
        case .note, .trash:
            let (changed, expected) = try records.edit(event, note: first ? "First device" : "Second device")
            try await device.commit(
                edit == .trash ? [.trashEvents([event.id])] : [.event(changed)], expected: expected, at: time)
            return
        case .payee:
            var input = NativeRecordMetadataInput(
                original: event, component: .init(spaceID: records.space, id: event.components[0].id))
            input.payee = .new("Market", .merchant)
            command = try NativeRecordMetadataPreparation.prepare(
                input, book: read.ledger, deviceID: device.deviceID, at: time)
        case .place:
            command = try #require(
                try NativeRecordPlace.prepare(
                    name: "Market", saved: nil, result: nil, record: .init(spaceID: records.space, id: event.id),
                    book: read.ledger, deviceID: device.deviceID, operationID: UUID(), at: time))
        case .exchange:
            var draft = try NativeEntryDraft.editing(event, book: read.ledger)
            draft.foreignCurrency = .usd
            draft.amountCurrency = .usd
            let rate = try ExchangeRateBasis(
                pair: .init(source: .usd, destination: .eur), rate: ExactDecimal(first ? "0.90" : "0.95"),
                provenance: .init(source: "Manual", date: records.day))
            command = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("100", currency: .usd), rate: rate), read: read,
                deviceID: device.deviceID, instant: time
            ).command
        }
        _ = try await device.ledger.commit(command, expectedBasis: read.basis, at: time)
    }

    @Test func aConflictShowsTheKeptAndTheRejectedVersionOfTheRecord() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let versions = try await second.engine.versions(of: conflict)
        #expect(versions.records.count == 1)
        #expect(versions.records.first?.current?.content.note == "First device")
        #expect(versions.records.first?.rejected?.content.note == "Second device")
    }

    @Test func previewingAnOlderRejectedEditPreservesTheLaterAcceptedVersion() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let event = try #require(try await second.book().events.first)
        let (later, expected) = try records.edit(event, note: "Accepted later")
        try await second.commit([.event(later)], expected: expected, at: records.start.addingTimeInterval(30))
        let before = try await second.book()
        let versions = try await second.engine.versions(of: conflict)
        #expect(versions.records.first?.current?.content.note == "Accepted later")
        #expect(versions.records.first?.rejected?.content.note == "Second device")
        #expect(try await second.book() == before)
    }

    @Test func anInterveningEditInvalidatesEitherChoiceButCanBeReviewedAgain() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        let event = try #require(try await second.book().events.first)
        let (later, expected) = try records.edit(event, note: "Accepted later")
        try await second.commit([.event(later)], expected: expected, at: records.start.addingTimeInterval(30))
        let before = try await second.book()
        await #expect(throws: NativeSyncError.operationConflict) {
            try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(40))
        }
        await #expect(throws: NativeSyncError.operationConflict) { try await second.engine.dismiss(review) }
        #expect(try await second.book() == before)
        #expect(try await second.engine.status().conflicts == [conflict])
        let updated = try await second.engine.versions(of: conflict)
        #expect(updated.records.first?.current?.content.note == "Accepted later")
        try await second.engine.keepRejected(updated, at: records.start.addingTimeInterval(50))
        #expect(try await second.book().events.first?.content.note == "Second device")
    }

    @Test func aNewGrantInvalidatesReviewEvenWhenItStillAllowsEdits() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let device = try SharingDevice(space: records.space, cloud: .init(zone: cloud), contact: nil)
        defer { device.remove() }
        let original = try await second.engine.versions(of: conflict)
        let current = try #require(original.records.first?.current)
        try await device.commit(records.setup, at: records.start)
        try await device.commit([.event(current)], at: records.start.addingTimeInterval(10))
        var grant = NativeSpaceAccessRecord(spaceID: records.space, role: .owner, issuedAt: records.start)
        try device.access.save(grant)
        let review = try await device.ledger.versions(of: original.command, spaceID: records.space)
        let saved = try await device.book()
        grant.role = .editor
        grant.generation += 1
        try device.access.save(grant)
        let now = records.start.addingTimeInterval(30)
        for accept in [false, true] {
            await #expect(throws: NativeSyncError.operationConflict) {
                try await device.ledger.resolve(review, keepRejected: accept, alreadyDismissed: false, at: now)
            }
        }
        #expect(try await device.book() == saved)
        let refreshed = try await device.ledger.versions(of: original.command, spaceID: records.space)
        let state = NativeSyncState(held: [original.command], conflicts: [conflict], deviceID: device.deviceID)
        try await device.state.save(state, spaceID: records.space)
        try await device.engine.keepRejected(refreshed, at: now)
        let accepted = try await device.book()
        #expect(accepted.events.first?.content.note == "Second device")
        grant.generation += 1
        try device.access.save(grant)
        await #expect(throws: NativeSyncError.operationConflict) {
            try await device.engine.keepRejected(refreshed, at: now)
        }
        #expect(try await device.book() == accepted)
    }

    @Test func anInterruptedDismissalReusesTheAcceptedDecision() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let interrupted = NativeSyncEngine(
            spaceID: records.space,
            services: .init(
                ledger: second.ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: second.keys,
                state: RefuseConflictState(second.state), device: .init(id: second.deviceID)), now: Date.init)
        let review = try await interrupted.versions(of: conflict)
        await #expect(throws: NativeSyncError.transport) {
            try await interrupted.keepRejected(review, at: records.start.addingTimeInterval(30))
        }
        let saved = try await second.book()
        #expect(saved.events.first?.content.note == "Second device")
        #expect(try await second.engine.versions(of: conflict).status == .applied)
        try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(40))
        #expect(try await second.book() == saved)
        #expect(try await second.engine.status().conflicts.isEmpty)
    }

    @Test func aTrashDecisionShowsBothLifecycleStates() async throws {
        let (first, second, conflict) = try await conflicted(.trash)
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        let pair = try #require(review.records.first)
        #expect(review.status == .different)
        #expect(pair.current?.metadata.state == .active)
        #expect(pair.rejected?.metadata.state.hasFinancialEffect == false)
        try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(30))
        #expect(try await second.book().events.first?.metadata.state.hasFinancialEffect == false)
    }

    @Test func aRemovalThatNoLongerAppliesCannotBeReplayedOrReportedAsEqual() async throws {
        let (first, second, conflict) = try await conflicted(.trash)
        defer { first.remove(); second.remove() }
        let event = try #require(try await second.book().events.first)
        let target = LedgerEntityReference.event(.init(spaceID: records.space, id: event.id))
        try await second.commit(
            [.trashEvents([event.id])], expected: [.init(target: target, revision: event.metadata.revision)],
            at: records.start.addingTimeInterval(30))
        let before = try await second.book()
        let review = try await second.engine.versions(of: conflict)
        #expect(review.status == .unsupported)
        await #expect(throws: NativeSyncError.operationConflict) { try await second.engine.keepRejected(review) }
        try await second.engine.dismiss(review)
        #expect(try await second.book() == before)
        #expect(try await second.engine.status().conflicts.isEmpty)
    }

    @Test(arguments: [true, false])
    func bothOpeningBalancesAreVisibleAndEitherCanBeKept(keepRejected: Bool) async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove(); second.remove() }
        try await first.commit(records.setup, at: records.start)
        try await first.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(1))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        for (device, amount, offset) in [(first, "100", 10.0), (second, "200", 20.0)] {
            let instant = records.start.addingTimeInterval(offset)
            let read = try await device.ledger.read(spaceID: records.space)
            let source = NativeAccountCorrectionSource(
                account: read.ledger.accounts[0], opening: read.ledger.openings[0], read: read)
            let terms = try NativeAccountTerms(
                name: records.account.name, type: .bank, opening: .init(amount, currency: .eur), date: records.day)
            let command = try NativeAccountCorrection().prepare(
                source: source, terms: terms, deviceID: device.deviceID, at: instant)
            _ = try await device.ledger.commit(command, expectedBasis: read.basis, at: instant)
        }
        _ = try await first.engine.sync()
        let conflict = try #require(try await second.engine.sync().conflicts.first)
        let review = try await second.engine.versions(of: conflict)
        let pair = try #require(review.openings.first)
        #expect(review.status == .different && review.records.isEmpty)
        let current = try Money("100", currency: .eur)
        let rejected = try Money("200", currency: .eur)
        let currentBalance = try Money("87.50", currency: .eur)
        let rejectedBalance = try Money("187.50", currency: .eur)
        #expect(pair.current?.opening.amount == current)
        #expect(pair.rejected?.opening.amount == rejected)
        #expect(pair.current?.balance.basis == .anchored(currentBalance))
        #expect(pair.rejected?.balance.basis == .anchored(rejectedBalance))
        #expect(pair.current?.opening.date == records.day && pair.rejected?.opening.date == records.day)
        if keepRejected {
            try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(30))
        } else {
            try await second.engine.dismiss(review)
        }
        _ = try await second.engine.sync()
        _ = try await first.engine.sync()
        let expected = keepRejected ? rejected : current
        #expect(try await second.book().openings.first?.amount == expected)
        #expect(try await first.book().openings.first?.amount == expected)
    }

    @Test func keepingTheRejectedVersionAppliesItOnEveryDevice() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(30))
        #expect(try await second.engine.status().conflicts.isEmpty)
        #expect(try await second.book().events.first?.content.note == "Second device")
        _ = try await second.engine.sync()
        _ = try await first.engine.sync()
        #expect(try await first.book().events.first?.content.note == "Second device")
        #expect(try await first.book().events == second.book().events)
    }

    @Test func theOtherDeviceRecognizesAnAcceptedEditDespiteNewRevisions() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(30))
        _ = try await second.engine.sync()
        let remaining = try #require(try await first.engine.sync().conflicts.first)
        let same = try await first.engine.versions(of: remaining)
        #expect(same.status == .same)
        #expect(same.records.isEmpty && same.proposal == nil)
        let before = try await first.book()
        await #expect(throws: NativeSyncError.operationConflict) { try await first.engine.keepRejected(same) }
        try await first.engine.dismiss(same)
        #expect(try await first.book() == before)
    }

    @Test func keepingTheRejectedVersionTwiceAppliesItOnce() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(30))
        let kept = try await second.book()
        try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(40))
        #expect(try await second.book().generation == kept.generation)
        #expect(try await second.book().events == kept.events)
    }

    @Test func keepingTheCurrentVersionOnlyClosesTheConflict() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        try await second.engine.dismiss(review)
        #expect(try await second.engine.status().conflicts.isEmpty)
        #expect(try await second.book().events.first?.content.note == "First device")
    }
}

extension NativeSyncConflictChoiceTests {
    @Test(arguments: [false, true])
    func anOppositeChoiceIsRefusedAfterRestart(keepRejected: Bool) async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        let other = try await second.engine.versions(of: conflict)
        if keepRejected {
            try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(30))
        } else {
            try await second.engine.dismiss(review)
        }
        let before = try await second.book()
        let ledger = try SwiftDataLedgerRepository(
            storeURL: second.directory.appending(path: "ledger.sqlite"), spaceID: records.space,
            localOwner: second.owner, syncRoot: second.directory, clock: { NativeSyncRecords.clock })
        let reopened = NativeSyncEngine(
            spaceID: records.space,
            services: .init(
                ledger: ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: second.keys,
                state: second.state, device: .init(id: second.deviceID)), now: Date.init)
        if keepRejected {
            await #expect(throws: NativeSyncError.operationConflict) { try await reopened.dismiss(other) }
            try await reopened.keepRejected(review)
        } else {
            await #expect(throws: NativeSyncError.operationConflict) { try await reopened.keepRejected(other) }
            try await reopened.dismiss(review)
        }
        #expect(try await ledger.read(spaceID: records.space).ledger == before)
        #expect(try await reopened.status().conflicts.isEmpty)
    }

    @Test(arguments: [false, true], [false, true])
    func aRelatedEditIsReviewedAndCommittedTogether(payee: Bool, keepRejected: Bool) async throws {
        let (first, second, conflict) = try await conflicted(payee ? .payee : .place)
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        #expect(review.status == .different)
        #expect(review.records.first?.current?.content.note == "First device")
        let event = try #require(review.records.first?.rejected)
        if payee {
            let related = try #require(review.payees.first?.rejected)
            #expect(related.name == "Market" && related.roles == [.merchant])
            #expect(event.components.first?.counterparty?.id == related.id)
        } else {
            let related = try #require(review.places.first?.rejected)
            #expect(related.name == "Market")
            #expect(event.content.annotations.place?.id == related.id)
        }
        if keepRejected {
            try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(30))
        } else {
            try await second.engine.dismiss(review)
        }
        _ = try await second.engine.sync()
        _ = try await first.engine.sync()
        let book = try await second.book()
        #expect(book.catalog.counterparties.map(\.name) == (keepRejected && payee ? ["Market"] : []))
        #expect(book.catalog.places.map(\.name) == (keepRejected && !payee ? ["Market"] : []))
        #expect(book.events.first?.content.note == (keepRejected ? nil : "First device"))
        #expect(try await first.book().events == book.events)
        #expect(try await first.book().catalog == book.catalog)
    }

    @Test func theSameForeignExpenseShowsBothAccountDebits() async throws {
        let (first, second, conflict) = try await conflicted(.exchange)
        defer { first.remove(); second.remove() }
        let review = try await second.engine.versions(of: conflict)
        let current = try #require(review.records.first?.current)
        let rejected = try #require(review.records.first?.rejected)
        #expect(current.components.first?.amount == rejected.components.first?.amount)
        #expect(
            try NativeSyncConflictVersions.displayedMovements(of: current).first?.amount == Money("-90", currency: .eur)
        )
        #expect(
            try NativeSyncConflictVersions.displayedMovements(of: rejected).first?.amount
                == Money("-95", currency: .eur))
        try await second.engine.keepRejected(review, at: records.start.addingTimeInterval(30))
        let balance = try await second.book().balance(for: records.opening.accountUnit, asOf: records.day)
        #expect(try balance.basis == .anchored(Money("405", currency: .eur)))
    }
}
