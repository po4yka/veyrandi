#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

    /// "Still using this?" and the found review save at the book's instant, not at the device clock.
    /// The example book runs on a fixed day, 24 September 2026.
    @MainActor
    struct NativeSubscriptionQuickSaveClockTests {
        private let space = SpaceID()
        private let device = UUID()
        private let instant = Date(timeIntervalSince1970: 1_790_251_200)
        private let today: FinancialDate

        init() throws { today = try FinancialDate(year: 2026, month: 9, day: 24) }

        private func session(_ repository: EntryTestRepository) async throws -> NativeLedgerSession {
            let reviews = NativeTestReviewStore()
            let ledger = NativeLedgerSession(
                repository: repository, draftStore: EntryTestDraftStore(),
                entryDefaultsStore: EntryTestDefaultsStore(try .init(defaultUnits: [])),
                reviewStore: reviews, planningDraftStore: EntryReadonlyPlanningStore(),
                executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
                spaceID: space, deviceID: device)
            await ledger.load()
            return ledger
        }

        /// Three monthly charges of one payee, recorded on the example day.
        private func charges() throws -> LedgerBook {
            let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
            let account = try Account(metadata: metadata, name: "Everyday", type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
            let opening = try AccountOpening(
                metadata: metadata, unit: unit, amount: Money("1000", currency: .eur),
                date: FinancialDate(year: 2026, month: 6, day: 1))
            let payee = try Counterparty(metadata: metadata, name: "Streaming club")
            var operations: [LedgerCommandOperation] = [
                .account(account), .unit(unit), .opening(opening), .counterparty(payee),
            ]
            for month in 7...9 {
                let money = try Money("9.99", currency: .eur)
                let component = try EventComponent(
                    metadata: metadata, purpose: .expense, amount: money,
                    counterparty: .init(spaceID: space, id: payee.id))
                let movement = try AccountMovement(
                    metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
                    amount: money.negated())
                operations.append(
                    .event(
                        try LedgerEvent(
                            metadata: metadata,
                            dates: .init(
                                financialDate: FinancialDate(year: 2026, month: month, day: 10), recordedAt: instant),
                            content: .init(components: [component], movements: [movement]))))
            }
            let command = try LedgerCommand(
                identity: CommandIdentity(payloadDigest: "charges"), operations: operations, authorDeviceID: device)
            return try LedgerBook(spaceID: space).applying(command, at: instant).book
        }

        @Test func stillUsingThisSavesTheAnswerOnTheExampleBook() async throws {
            let repository = try EntryTestRepository(LedgerBook(spaceID: space))
            let principal = try await repository.read(spaceID: space).basis.principal
            let sample = try NativeOverviewSampleDataset(
                scope: .init(ownerID: principal, spaceID: space), deviceID: device)
            _ = try await sample.seed(repository: repository, overviewStore: OverviewContentTestStore())
            let ledger = try await session(repository)
            let plan = try #require(ledger.book?.planning.subscriptions.first)
            let saved = await NativeSubscriptionQuickSave.answerUsage(
                plan, inUse: false, ledger: ledger, today: sample.referenceDate, at: sample.referenceInstant)
            #expect(saved, "The answer must pass review on the example book.")
            let stored = ledger.book?.planning.subscriptions.first { $0.subscription.id == plan.subscription.id }
            #expect(stored?.subscription.profile.usage == .init(inUse: false, day: sample.referenceDate))
        }

        @Test func aFoundChargeIsAddedOnABookThatRunsOnAFixedDay() async throws {
            let ledger = try await session(try EntryTestRepository(charges()))
            let read = try #require(ledger.financialRead)
            let found = try #require(try NativeSubscriptionDiscoveryReview.found(read: read, today: today).first)
            let plan = try NativeSubscriptionDiscoveryReview.plan(found, spaceID: space, today: today, at: instant)
            let saved = await NativeSubscriptionQuickSave.save(
                plan, original: nil, ledger: ledger, today: today, at: instant)
            #expect(saved, "The found charge must pass review on a book that runs on a fixed day.")
            #expect(ledger.book?.planning.subscriptions.count == 1)
        }
    }
#endif
