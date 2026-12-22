import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionOwnerTests {
    @Test func annualForecastOwnerPersistsWithoutCashAndReplaysOneOriginalReceipt() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("subscription-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let before = try await repository.read(spaceID: fixture.space)
        let original = try annual(fixture)
        let command = try ownerCommand(original, original: nil, read: before, fixture: fixture)
        let accepted = try await repository.commit(command, expectedBasis: before.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let after = try await reopened.read(spaceID: fixture.space)
        #expect(after == accepted.read)
        #expect(after.ledger.planning.subscriptions.count == 1)
        let owner = try #require(after.ledger.planning.subscriptions.first)
        #expect(owner.subscription.id == original.subscription.id); #expect(owner.rule.id == original.rule.id)
        #expect(owner.recurrences.map { $0.terms.id } == original.recurrences.map { $0.terms.id })
        #expect(owner.terms.map(\.id) == original.terms.map(\.id))
        #expect(after.ledger.events.isEmpty)
        let cash = try after.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day)
        #expect(cash.basis == .anchored(try Money("500", currency: .eur)))
        let calculation = try evaluate(owner, read: after, cutoff: fixture.day)
        let value = try #require(calculation.value)
        #expect(value.actual.value == .zero)
        #expect(value.scheduled.target?.value == ExactRational(try ExactDecimal("120")))
        #expect(value.normalizedMonthly.target?.value == ExactRational(try ExactDecimal("10")))
        #expect(value.scheduledDates == [fixture.day]); #expect(calculation.gaps.isEmpty)
        let replay = try await reopened.commit(command, expectedBasis: before.basis, at: fixture.instant)
        #expect(replay.application.replayed); #expect(replay.application.result == accepted.application.result)
        let archive = try LedgerArchive.decode(LedgerArchive.encode(after.ledger), spaceID: fixture.space)
        #expect(archive == after.ledger)
        let restored = try LedgerRestore.rebuild(archive, destination: SpaceID())
        #expect(restored.book.planning.subscriptions.count == 1)
        let privateOwner = try #require(restored.book.planning.subscriptions.first)
        #expect(privateOwner.subscription.id != owner.subscription.id)
        #expect(privateOwner.subscription.recurrence.id == privateOwner.rule.id)
        #expect(privateOwner.terms[0].subscription.id == privateOwner.subscription.id)
        #expect(restored.book.journal.isEmpty)
        #expect(restored.book.execution.importedReceipts.count == after.ledger.journal.count)
        let transfer = try await reopened.commit(
            fixture.command("unrelated transfer", [.event(fixture.transfer())]), expectedBasis: after.basis,
            at: fixture.instant)
        #expect(transfer.read.ledger.planning.subscriptions == after.ledger.planning.subscriptions)
    }
    @Test func aPaidChargeStoresItsExpenseAndLinkInOneCommand() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("subscription-payment.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let empty = try await repository.read(spaceID: fixture.space)
        let created = try ownerCommand(annual(fixture), original: nil, read: empty, fixture: fixture)
        let before = try await repository.commit(created, expectedBasis: empty.basis, at: fixture.instant).read
        let plan = try #require(before.ledger.planning.subscriptions.first)
        let payment = try NativeSubscriptionPayment.prepare(
            plan,
            paid: .init(
                amount: Money("120", currency: .eur), day: fixture.day, unit: fixture.sourceOpening.accountUnit,
                today: fixture.day, timeZoneIdentifier: "UTC"),
            read: before, deviceID: fixture.device, at: fixture.instant)
        let accepted = try await repository.commit(
            payment.command, expectedBasis: payment.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let after = try await reopened.read(spaceID: fixture.space)
        #expect(after == accepted.read)
        #expect(after.ledger.journal.last?.command == payment.command)
        let linked = try #require(after.ledger.planning.subscriptions.first)
        #expect(linked.actualLinks.map(\.actual.id) == after.ledger.events.flatMap(\.components).map(\.id))
        #expect(linked.actualLinks.count == 1)
        let replay = try await reopened.commit(payment.command, expectedBasis: payment.basis, at: fixture.instant)
        #expect(replay.application.replayed && replay.read.ledger.events.count == 1)
        let archive = try LedgerArchive.decode(LedgerArchive.encode(after.ledger), spaceID: fixture.space)
        #expect(archive == after.ledger)
    }
    func ownerCommand(
        _ plan: SubscriptionPlan, original: SubscriptionPlan?, read: FinancialEngineRead,
        fixture: NativeLedgerFixture
    ) throws -> LedgerCommand {
        try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: plan, original: original,
                operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"), read: read,
            deviceID: fixture.device, at: fixture.instant
        ).command
    }
    func annual(_ fixture: NativeLedgerFixture) throws -> SubscriptionPlan {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let horizon = try FinancialDateRange(start: fixture.day, end: fixture.day.adding(days: 364))
        let recurrence = try RecurrenceTerms(
            metadata: metadata, effective: horizon,
            settings: .init(
                schedule: .yearly(every: 1, month: fixture.day.month, day: fixture.day.day),
                clock: .init(timeZoneIdentifier: "UTC")))
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Annual service",
            terms: [.init(spaceID: fixture.space, id: recurrence.id)])
        let subscription = try Subscription(
            metadata: metadata, name: "Annual service",
            recurrence: .init(spaceID: fixture.space, id: rule.id))
        let money = try Money("120", currency: .eur)
        let terms = try SubscriptionTerms(
            metadata: metadata, subscription: .init(spaceID: fixture.space, id: subscription.id),
            effective: horizon, currency: .eur, charge: .init(low: money, target: money, high: money))
        return try .init(
            subscription: subscription, rule: rule, recurrences: [.init(terms: recurrence, anchor: fixture.day)],
            terms: [terms], access: [], reportingCurrency: .eur, horizon: horizon)
    }
    func evaluate(
        _ owner: SubscriptionPlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> FinancialCalculationResult<SubscriptionCostCalculation> {
        var records = SubscriptionCostRecords()
        records.recurrenceTerms = owner.recurrences; records.terms = owner.terms; records.access = owner.access
        records.subscriptions = read.ledger.planning.subscriptions.map(\.subscription)
        return try SubscriptionCostEngine.evaluate(
            .init(
                subscription: owner.subscription, rule: owner.rule,
                period: owner.horizon, ledger: read.ledger, records: records),
            context: .init(basis: read.basis, cutoff: cutoff, reportingCurrency: owner.reportingCurrency),
            current: read.basis)
    }
}
