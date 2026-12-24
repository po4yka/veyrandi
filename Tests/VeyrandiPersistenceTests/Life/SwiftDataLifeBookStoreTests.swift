import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct SwiftDataLifeBookStoreTests {
    static let instant = Date(timeIntervalSince1970: 1_792_000_000)

    static func structuredPlan(event: EntityID<LedgerEvent>, day: FinancialDate) throws -> NativePlan {
        let stage = NativePlanStage(
            name: "Deposit", kind: .deposit, amount: try Money("600.50", currency: .eur), dueDate: day,
            refundable: true, bookingNote: "Booked by phone")
        let cost = NativePlanCost(
            name: "Transport", kind: .delivery, required: false, quantity: 2, price: try Money("200", currency: .eur),
            includedInPrice: true, frequency: .monthly)
        let option = NativePlanOption(
            name: "Repair", costs: [.init(name: "Parts", kind: .item, price: nil)])
        return NativePlan(
            name: "Move", kind: .relocation, status: .onHold, costs: [cost], stages: [stage], options: [option],
            selectedOption: option.id, horizonMonths: 36,
            payments: [
                .init(
                    event: event, component: .init(), amount: try Money("600.50", currency: .eur), stage: stage.id,
                    role: .payment)
            ],
            history: [.init(status: .onHold, reason: "Waiting for keys", at: instant)],
            fulfilledCosts: [cost.id], waivedStages: [stage.id],
            scenarios: [
                .init(
                    name: "After pay", horizonMonths: 6, floor: try Money("-20", currency: .eur),
                    stageDates: [stage.id: day], option: option.id,
                    receipts: [.init(name: "Pay", amount: try Money("50", currency: .eur), date: day)])
            ],
            createdAt: instant, updatedAt: instant)
    }

    static func sample(
        event: EntityID<LedgerEvent> = .init(), unit: EntityID<AccountUnit> = .init()
    ) throws -> NativeLifeBook {
        let day = try FinancialDate(year: 2026, month: 10, day: 10)
        let reversed = NativeShoppingCheckout(
            operationID: UUID(), eventID: event, amount: try Money("19.80", currency: .eur), unit: unit, date: day,
            estimate: try Money("19.80", currency: .eur), state: .reversed(reason: "Duplicate entry", at: instant),
            createdAt: instant)
        let pending = NativeShoppingCheckout(
            operationID: UUID(), eventID: .init(), amount: try Money("21.00", currency: .eur), unit: unit, date: day,
            estimate: nil, state: .pending, createdAt: instant)
        return NativeLifeBook(
            shoppingLists: [
                .init(
                    name: "Weekly shop", note: "Synthetic note", currency: .eur,
                    items: [
                        .init(
                            name: "Apples", quantity: try ExactDecimal("2.5"), unit: "kg",
                            unitPrice: try Money("3.10", currency: .eur), discount: try Money("0.50", currency: .eur),
                            taxPercent: try ExactDecimal("10"), inBasket: true, category: .init()),
                        .init(name: "Bread", quantity: .one, unit: "pieces", unitPrice: nil),
                        .init(name: "Water", quantity: .one, unit: "pieces", unitPrice: try Money("0", currency: .eur)),
                    ],
                    pendingCheckout: pending, checkouts: [reversed], archived: true, createdAt: instant)
            ],
            weekendWindows: [
                .init(
                    name: "First weekend", dates: try .init(start: day, end: day.adding(days: 1)),
                    budget: try Money("50.00", currency: .eur), category: .init(), archived: false)
            ],
            plans: [
                .init(
                    name: "Bike", kind: .purchase, status: .active, targetDate: day,
                    estimate: try Money("400", currency: .eur), category: .init(), note: "Road",
                    wishlist: .bought(event: event),
                    quote: .init(
                        source: "Shop quote", observed: day, validUntil: day, low: try Money("350", currency: .eur),
                        high: try Money("450", currency: .eur), confidence: .medium),
                    revisions: [
                        .init(
                            previous: try Money("380", currency: .eur), revised: try Money("400", currency: .eur),
                            reason: "New price", at: instant)
                    ], priority: .high, createdAt: instant, updatedAt: instant.addingTimeInterval(60)),
                try structuredPlan(event: event, day: day),
                .init(name: "Lamp", kind: .purchase, wishlist: .postponed, createdAt: instant, updatedAt: instant),
                .init(name: "Chair", kind: .purchase, wishlist: .removed, createdAt: instant, updatedAt: instant),
                .init(
                    name: "Desk", kind: .purchase, status: .active, wishlist: .boughtWithoutRecord, createdAt: instant,
                    updatedAt: instant),
                .init(
                    name: "Move", kind: .relocation, status: .cancelled, archived: true, createdAt: instant,
                    updatedAt: instant),
            ],
            planTemplates: [
                .init(
                    name: "Bike kit", kind: .purchase, category: .init(),
                    costs: [.init(name: "Helmet", quantity: 2, price: try Money("40", currency: .eur))],
                    priority: .low, note: "Synthetic")
            ])
    }

    @Test func theChosenOrderOfJobsSurvivesReopen() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent(NativeLocalBookStore.life.rawValue)
        let space = SpaceID()
        let names = ["Delta", "Alpha", "Charlie", "Bravo"]
        let jobs = names.map { NativeJob(name: $0, currency: .eur, createdAt: Self.instant) }
        var book = NativeLifeBook(jobs: jobs)
        try book.swapJobs(jobs[3].id, jobs[0].id)
        let store = try SwiftDataLifeBookStore(storeURL: url, spaceID: space)
        _ = try await store.save(book, expectedRevision: 0)
        let reopened = try SwiftDataLifeBookStore(storeURL: url, spaceID: space)
        #expect(try await reopened.read().jobs.map(\.name) == ["Bravo", "Alpha", "Charlie", "Delta"])
    }

    @Test func everyKindOfLifeRecordSurvivesReopenAndAStaleSaveConflicts() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent(NativeLocalBookStore.life.rawValue)
        let space = SpaceID()
        let store = try SwiftDataLifeBookStore(storeURL: url, spaceID: space)
        #expect(try await store.read() == .empty)
        let book = try Self.sample()
        let saved = try await store.save(book, expectedRevision: 0)
        #expect(saved.revision == 1)
        let reopened = try SwiftDataLifeBookStore(storeURL: url, spaceID: space)
        #expect(try await reopened.read() == saved)
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await reopened.save(book, expectedRevision: 0)
        }
        var invalid = saved
        invalid.plans[0].kind = .other
        await #expect(throws: DomainValidationError.self) {
            _ = try await reopened.save(invalid, expectedRevision: 1)
        }
        #expect(try await reopened.read() == saved)
        let readOnly = try SwiftDataLifeBookStore(storeURL: url, spaceID: space, storageAllowsSave: false)
        #expect(try await readOnly.read() == saved)
    }

    @Test func jobsHabitsAndOwnedItemsSurviveReopenWithTheirCorrections() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent(NativeLocalBookStore.life.rawValue)
        let space = SpaceID()
        let day = try FinancialDate(year: 2026, month: 10, day: 10)
        let details = NativeShiftDetails(
            day: day, startedAt: Self.instant.addingTimeInterval(-7200),
            endedAt: Self.instant.addingTimeInterval(-3600),
            unpaidBreakSeconds: 600,
            overtimeSeconds: try ExactDecimal("900.5"))
        let corrected = NativeShiftDetails(
            day: day, startedAt: Self.instant, endedAt: Self.instant.addingTimeInterval(7200))
        let job = try NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                .init(
                    starts: day,
                    definition: .init(
                        basis: .hourly(try Money("12.50", currency: .eur)),
                        adjustments: .init(
                            overtimeMultiplier: try ExactDecimal("1.5"), userDeductionRate: try ExactDecimal("0.1")))),
                .init(
                    starts: try day.adding(days: 30),
                    definition: .init(
                        basis: .piece(try Money("3", currency: .eur), unitName: "box"), adjustments: .init()),
                    referenceHours: try ExactDecimal("0.25")),
                .init(
                    starts: try day.adding(days: 60),
                    definition: .init(basis: .fixed(try Money("900", currency: .eur)), adjustments: .init())),
            ],
            shifts: [
                .init(details: corrected, corrections: [.init(previous: details, correctedAt: Self.instant)]),
                .init(details: details, removedAt: Self.instant),
            ],
            receipts: [.init(event: .init(), component: .init())], archived: true, createdAt: Self.instant)
        let habit = try NativeHabit(
            name: "Coffee out", schedule: .weekly(every: 2, weekdays: [1, 5]), starts: day,
            ends: try day.adding(days: 90), currency: .eur, baseline: try Money("5", currency: .eur),
            pauses: [try .init(start: try day.adding(days: 3), end: try day.adding(days: 4))],
            occurrences: [
                .init(slot: day, outcome: .avoided(estimate: try Money("7.5", currency: .eur))),
                .init(slot: try day.adding(days: 1), outcome: .avoided(estimate: nil)),
                .init(slot: try day.adding(days: 2), outcome: .consumed(actual: .init())),
                .init(slot: try day.adding(days: 5), outcome: .consumed(actual: nil)),
            ],
            archived: true, createdAt: Self.instant)
        let item = NativeOwnedItem(
            name: "Kettle", quantity: try ExactDecimal("2"), acquired: day,
            lastDay: try day.adding(days: 40), purchase: .init(event: .init(), component: .init()), hoursJob: job.id,
            warranty: .init(
                starts: day, expires: try day.adding(days: 365), conditions: "Store terms", reminderDaysBefore: 30),
            archived: true, createdAt: Self.instant)
        let window = NativeWeekendWindow(
            name: "Quiet weekend", dates: try .init(start: day, end: day.adding(days: 1)), goal: .init(),
            habit: habit.id)
        let book = NativeLifeBook(
            weekendWindows: [window], jobs: [job], habits: [habit],
            ownedItems: [item, .init(name: "Lamp", createdAt: Self.instant)])

        let saved = try await SwiftDataLifeBookStore(storeURL: url, spaceID: space).save(book, expectedRevision: 0)
        let reopened = try await SwiftDataLifeBookStore(storeURL: url, spaceID: space).read()
        #expect(reopened == saved)
        #expect(reopened.jobs == [job] && reopened.habits == [habit] && reopened.ownedItems.first == item)
        #expect(reopened.weekendWindows == [window])
    }

    @Test func anotherSpaceCannotReadTheBook() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent(NativeLocalBookStore.life.rawValue)
        _ = try await SwiftDataLifeBookStore(storeURL: url, spaceID: SpaceID()).save(.empty, expectedRevision: 0)
        await #expect(throws: LedgerPersistenceError.self) {
            _ = try await SwiftDataLifeBookStore(storeURL: url, spaceID: SpaceID()).read()
        }
    }

    @Test func lifeStoreIsPartOfTheBookAndOfRestore() {
        #expect(NativeLocalBookStore.life.rawValue == "life-tools.sqlite")
        #expect(NativeLocalBookStore.restored.contains(.life))
    }

    @Test func captureCodecAndRestoreKeepTheLifeBookWithRestoredLinks() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let before = try await fixture.disk.repository.read(spaceID: fixture.space)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.disk.request.cutoff)
        draft.source = .init(spaceID: fixture.space, id: try #require(before.ledger.units.first).id)
        let command = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("19.80", currency: .eur)), read: before, deviceID: UUID(),
            instant: Date())
        _ = try await fixture.disk.repository.commit(command.command, expectedBasis: before.basis, at: Date())
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let event = try #require(source.ledger.events.first)
        let unit = try #require(source.ledger.units.first)
        let accepted = try Self.sample(event: event.id, unit: unit.id).with(revision: 3)
        let captured = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let book = try #require(captured.books.first)
        #expect(book.inputs.life == .empty)
        let inputs = NativeDataRetainedInputs(
            drafts: book.inputs.drafts, analysis: book.inputs.analysis, commandReviews: book.inputs.commandReviews,
            planningDrafts: book.inputs.planningDrafts,
            local: .init(
                cancelledCommands: book.inputs.cancelledCommands, overview: book.inputs.overview, life: accepted))
        let snapshot = try NativeDataBookSnapshot(source: source, connectors: book.connectors, inputs: inputs)
        let archive = try NativeDataArchive(
            capturedAt: captured.capturedAt, books: [snapshot], preferences: captured.preferences,
            evidence: .init(protectedRestores: captured.protectedRestores, deliveryHistory: captured.deliveryHistory))
        let decoded = try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(archive))
        #expect(decoded.books.first?.inputs.life == accepted)
        let review = try await NativeReviewedLocalRestore.prepare(
            archive: decoded, registry: fixture.registry.read(), authority: .selectedBook(source.basis),
            names: ["Restored synthetic life tools"])
        let result = try await fixture.registry.restore(review, at: Date())
        let destination = try #require(result.receipt.destinations.first?.book)
        let restoredRead = try await fixture.restoredSource(destination).repository.read(
            spaceID: destination.spaceID)
        let restored = try await SwiftDataLifeBookStore(
            storeURL: destination.storeURL(.life, in: fixture.disk.directory), spaceID: destination.spaceID
        ).read()
        let restoredEvent = try #require(restoredRead.ledger.events.first).id
        let restoredUnit = try #require(restoredRead.ledger.units.first).id
        #expect(restored.revision == 0)
        #expect(restored.shoppingLists.first?.checkouts.first?.eventID == restoredEvent)
        #expect(restored.shoppingLists.first?.checkouts.first?.unit == restoredUnit)
        #expect(
            restored.shoppingLists.first?.checkouts.first?.state
                == .reversed(
                    reason: "Duplicate entry", at: Self.instant))
        #expect(restored.shoppingLists.first?.pendingCheckout == nil)
        #expect(restored.shoppingLists.first?.items.map(\.category) == [nil, nil, nil])
        #expect(restored.shoppingLists.first?.items.map(\.name) == ["Apples", "Bread", "Water"])
        #expect(restored.plans.first?.wishlist == .bought(event: restoredEvent))
        #expect(restored.plans.map(\.name) == accepted.plans.map(\.name))
        #expect(restoredEvent != event.id)
    }
}

private enum PlanFundingInterruption: Error { case stopped }

struct NativePlanFundingRecoveryTests {
    @Test(arguments: [false, true], [LedgerCommitStage.beforeSave, .afterSaveBeforeAcknowledgement])
    func restartAndRetryKeepThePlanAndReserveTogether(cancel: Bool, stage: LedgerCommitStage) async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.store")
        let lifeURL = folder.appendingPathComponent("life.store")
        func open(_ fault: (@Sendable (LedgerCommitStage) throws -> Void)? = nil) throws -> SwiftDataLedgerRepository {
            try SwiftDataLedgerRepository(
                storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, commitObserver: fault,
                clock: Date.init)
        }
        let writer = try open()
        let plan = NativePlan(
            name: "Trip", kind: .other, status: .active, estimate: try Money("100", currency: .eur),
            createdAt: fixture.instant, updatedAt: fixture.instant)
        let (next, funding) = try await prepare(plan, cancel: cancel, fixture: fixture, writer: writer)
        let failing = try open { if $0 == stage { throw PlanFundingInterruption.stopped } }
        let life = try SwiftDataLifeBookStore(storeURL: lifeURL, spaceID: fixture.space, ledger: failing)
        let saved = try await life.save(.init(plans: [plan]), expectedRevision: 0)
        await #expect(throws: DomainValidationError.conflict) {
            try await life.saveFundedPlan(next, expectedRevision: 0, funding: funding, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space).ledger.planning.uses.isEmpty)
        await #expect(throws: PlanFundingInterruption.stopped) {
            try await life.saveFundedPlan(next, expectedRevision: saved.revision, funding: funding, at: fixture.instant)
        }
        let ledger = try open()
        let reopened = try SwiftDataLifeBookStore(storeURL: lifeURL, spaceID: fixture.space, ledger: ledger)
        let accepted = stage == .afterSaveBeforeAcknowledgement
        #expect(try await reopened.read().plans == [accepted ? next : plan])
        #expect(try await ledger.read(spaceID: fixture.space).ledger.planning.uses.count == (accepted ? 1 : 0))
        let retry = try await reopened.saveFundedPlan(
            next, expectedRevision: saved.revision, funding: funding, at: fixture.instant)
        #expect(retry.book.plans == [next])
        #expect(retry.read.ledger.planning.uses.count == 1)
        var changed = retry.book
        changed.plans[0].note = "Another edit"
        let latest = try await reopened.save(changed, expectedRevision: retry.book.revision)
        let again = try await reopened.saveFundedPlan(
            next, expectedRevision: saved.revision, funding: funding, at: fixture.instant)
        #expect(again.book == latest)
        #expect(again.read.ledger.planning.uses.count == 1)
        #expect(try await reopened.read() == latest)
    }

    private func prepare(
        _ plan: NativePlan, cancel: Bool, fixture: NativeLedgerFixture, writer: SwiftDataLedgerRepository
    ) async throws -> (NativePlan, NativePlanFundingPrepared) {
        let context = NativePlanFundingContext(
            cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.instant)
        func apply(_ command: LedgerCommand) async throws -> FinancialEngineRead {
            let basis = try await writer.read(spaceID: fixture.space).basis
            return try await writer.commit(command, expectedBasis: basis, at: fixture.instant).read
        }
        let setup = try await apply(fixture.setup())
        let owner = try #require(
            try NativePlanFundingPreparation.owner(plan, read: setup, deviceID: fixture.device, at: fixture.instant))
        let ready = try await apply(owner)
        let amount = try Money("50", currency: .eur)
        let assignment = try NativePlanFundingPreparation.assign(
            plan, amount: amount, source: .pool, read: ready, context: context)
        let funded = try await apply(assignment.command)
        if cancel {
            return try (
                NativePlanLifecycle.transition(plan, to: .cancelled, reason: nil, at: fixture.instant),
                NativePlanFundingPreparation.release(plan, amount: amount, read: funded, context: context)
            )
        }
        let metadata = fixture.source.metadata
        let part = try EventComponent(metadata: metadata, purpose: .expense, amount: amount)
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: part.id), unit: fixture.sourceUnit,
            amount: amount.negated())
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [part], movements: [move]))
        let read = try await apply(fixture.command("expense", [.event(event)]))
        let link = try NativePlanRecords.link(
            .init(event, amount: amount, stage: nil, role: .payment), plan: plan, plans: [plan],
            read: read, context: context)
        return (link.plan, .init(command: try #require(link.command), expectedBasis: read.basis))
    }
}
