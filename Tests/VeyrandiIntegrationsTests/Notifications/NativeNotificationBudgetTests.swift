import Foundation
import Testing
import UserNotifications
import VeyrandiCore

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

/// Records what a center asks of the system. A request is not `Sendable`, so a lock guards the record.
private final class RecordingSystem: NativeNotificationSystem, @unchecked Sendable {
    private let lock = NSLock()
    private var requests: [UNNotificationRequest] = []
    private var status: NativeNotificationAuthorization
    private var failAt: Int?

    init(_ status: NativeNotificationAuthorization = .authorized, failAt: Int? = nil) {
        self.status = status
        self.failAt = failAt
    }

    var added: [UNNotificationRequest] { lock.withLock { requests } }
    func allow() { lock.withLock { status = .authorized } }
    func authorization() -> NativeNotificationAuthorization { lock.withLock { status } }
    func add(_ request: UNNotificationRequest) throws {
        try lock.withLock {
            if requests.count == failAt {
                failAt = nil
                throw DomainValidationError.invalidState("refused")
            }
            requests.append(request)
        }
    }
}

struct NativeNotificationBudgetTests {
    @Test func theSharesOfTheCentersAddUpToTheSystemLimit() {
        let total = NativeNotificationBudget.Center.allCases.reduce(0) { $0 + $1.share }
        #expect(total == NativeNotificationBudget.systemLimit)
        #expect(NativeNotificationBudget.systemLimit == 64)
    }

    private typealias Budget = NativeNotificationBudget

    /// The others are at their shares, so no share is lent.
    private let full: [Budget.Center: Int] = [.upcomingDue: 32, .purchase: 16, .warranty: 8]

    @Test func aCenterKeepsTheRequestsThatFireFirst() {
        let start = Date(timeIntervalSince1970: 1_790_000_000)
        // 40 requests, the latest first.
        let requests = (0..<40).reversed().map { (id: $0, date: start.addingTimeInterval(Double($0) * 86_400)) }
        let kept = Budget.kept(requests, for: .warranty, pending: full, fireDate: \.date)
        #expect(kept.map(\.id) == Array(0..<8))
        #expect(Budget.kept(requests, for: .upcomingDue, pending: full, fireDate: \.date).count == 32)
        #expect(Budget.kept(Array(requests.prefix(3)), for: .purchase, pending: full, fireDate: \.date).count == 3)
    }

    @Test func requestsWithTheSameFireDateKeepTheirOrder() {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        let requests = (0..<20).map { (id: $0, date: date) }
        #expect(Budget.kept(requests, for: .warranty, pending: full, fireDate: \.date).map(\.id) == Array(0..<8))
    }

    // MARK: Lending

    @Test func aCenterBorrowsTheUnusedSharesLessTheReserveOfEachOwner() {
        // Purchase holds 3 of 16 and keeps a reserve of 4; warranty holds 0 of 8 and keeps a reserve of 2.
        #expect(Budget.allowance(for: .upcomingDue, pending: [.purchase: 3, .warranty: 0]) == 56 - 7 - 2)
        // An owner at its share lends nothing.
        #expect(Budget.allowance(for: .upcomingDue, pending: [.purchase: 16, .warranty: 8]) == 32)
        // The reserve never passes the share.
        #expect(Budget.allowance(for: .upcomingDue, pending: [.purchase: 14, .warranty: 7]) == 56 - 16 - 8)
    }

    @Test func aCenterDoesNotBorrowWhileACenterOfHigherImportanceIsAtItsShare() {
        #expect(Budget.allowance(for: .purchase, pending: [.upcomingDue: 32, .warranty: 0]) == 16)
        #expect(Budget.allowance(for: .purchase, pending: [.upcomingDue: 31, .warranty: 0]) == 56 - 32 - 2)
        #expect(Budget.allowance(for: .warranty, pending: [.upcomingDue: 10, .purchase: 16]) == 8)
        #expect(Budget.allowance(for: .warranty, pending: [.upcomingDue: 10, .purchase: 2]) == 56 - 18 - 6)
    }

    @Test func anOwnerGrowsByItsReserveAndTheBorrowerGivesTheRestBack() {
        // Due borrowed while purchase held 3. Purchase now needs 10: it gets the reserve first.
        let due = Budget.allowance(for: .upcomingDue, pending: [.purchase: 3, .warranty: 8])
        #expect(due == 41)
        #expect(Budget.allowance(for: .purchase, pending: [.upcomingDue: due, .warranty: 8]) == 7)
        // At its next replacement due sees 7 and leaves 11.
        let next = Budget.allowance(for: .upcomingDue, pending: [.purchase: 7, .warranty: 8])
        #expect(next == 37)
        #expect(Budget.allowance(for: .purchase, pending: [.upcomingDue: next, .warranty: 8]) == 11)
    }

    @Test(arguments: [
        [NativeNotificationBudget.Center.upcomingDue: 0, .purchase: 0, .warranty: 0],
        [.upcomingDue: 50, .purchase: 4, .warranty: 2], [.upcomingDue: 12, .purchase: 40, .warranty: 0],
        [.upcomingDue: 32, .purchase: 16, .warranty: 8], [.upcomingDue: 5, .purchase: 1, .warranty: 44],
    ])
    func theTotalNeverPassesTheSystemLimit(pending: [NativeNotificationBudget.Center: Int]) {
        for center in Budget.lending {
            let others = pending.filter { $0.key != center }
            let total = Budget.allowance(for: center, pending: others) + others.values.reduce(0, +)
            #expect(total + Budget.Center.dailyLogging.share + Budget.Center.budgetWarning.share <= 64)
        }
    }

    @Test func theSharesThatAddARequestWithoutAReplacementAreNotLent() {
        #expect(Budget.allowance(for: .dailyLogging, pending: [:]) == 1)
        #expect(Budget.allowance(for: .budgetWarning, pending: [:]) == 7)
        #expect(Budget.allowance(for: .upcomingDue, pending: [:]) == 56 - 4 - 2)
    }

    @Test func pendingRequestsAreCountedByTheirOwner() {
        let identifiers = [
            UserNotificationsPurchaseReminderCenter.prefix + "a", UserNotificationsPurchaseReminderCenter.prefix + "b",
            UserNotificationsWarrantyReminderCenter.prefix + "c",
            NativeUpcomingDueNotificationCodec.prefix(namespace: nil) + "due.d", "dev.po4yka.veyrandi.other",
        ]
        #expect(Budget.held(identifiers, dueNamespace: nil) == [.purchase: 2, .warranty: 1, .upcomingDue: 1])
    }
}

@Suite("Budget warning center")
struct UserNotificationsBudgetCenterTests {
    private let suite = "dev.po4yka.veyrandi.tests.budget-warning-center.\(UUID().uuidString)"
    private let locale = Locale(identifier: "en_US")

    private func warnings(_ count: Int) -> [SystemSurfaceBudgetWarning] {
        (0..<count).map { SystemSurfaceBudgetWarning(id: "warn.\($0)", disclosure: .generic, link: nil) }
    }

    private func center(_ system: RecordingSystem) throws -> UserNotificationsBudgetWarningCenter {
        UserNotificationsBudgetWarningCenter(
            namespace: nil, defaults: try #require(UserDefaults(suiteName: suite)), system: system)
    }

    private func clear() { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

    @Test func eachWarningIsSentOnce() async throws {
        defer { clear() }
        let system = RecordingSystem()
        let center = try center(system)
        try await center.send(warnings(2), locale: locale)
        try await center.send(warnings(3), locale: locale)
        let added = system.added
        #expect(
            added.map(\.identifier) == [0, 1, 2].map { "dev.po4yka.veyrandi.budget-warning.warn.\($0)" })
        #expect(added.allSatisfy { $0.content.title == "Budget" && $0.trigger?.repeats == false })
    }

    @Test func withoutPermissionNothingIsSentOrRemembered() async throws {
        defer { clear() }
        let system = RecordingSystem(.denied)
        let center = try center(system)
        try await center.send(warnings(2), locale: locale)
        #expect(system.added.isEmpty)
        system.allow()
        try await center.send(warnings(2), locale: locale)
        #expect(system.added.count == 2)
    }

    @Test func aWarningThatTheSystemRefusedIsSentAgain() async throws {
        defer { clear() }
        let system = RecordingSystem(failAt: 1)
        let center = try center(system)
        await #expect(throws: DomainValidationError.self) { try await center.send(warnings(3), locale: locale) }
        #expect(system.added.count == 1)
        try await center.send(warnings(3), locale: locale)
        #expect(system.added.map(\.identifier).map { $0.suffix(6) } == ["warn.0", "warn.1", "warn.2"])
    }

    @Test func oneCallSendsNoMoreThanTheShareAndTheNextCallSendsTheOthers() async throws {
        defer { clear() }
        let system = RecordingSystem()
        let center = try center(system)
        try await center.send(warnings(10), locale: locale)
        #expect(system.added.count == 7)
        try await center.send(warnings(10), locale: locale)
        #expect(Set(system.added.map(\.identifier)).count == 10)
    }
}

@Suite("Daily logging center")
struct UserNotificationsDailyLoggingCenterTests {
    @Test(arguments: [AppLanguage.english, .russian])
    func theScheduledRequestReadsBackAsTheSchedule(language: AppLanguage) async throws {
        let system = RecordingSystem(.provisional)
        let namespace = UUID()
        let center = UserNotificationsDailyLoggingCenter(namespace: namespace, system: system)
        let schedule = try NativeDailyLoggingSchedule(
            time: .init(hour: 21, minute: 30), timeZoneID: "Asia/Tbilisi", language: language)
        try await center.replaceDailyLogging(schedule)
        let added = system.added
        let identifier = UserNotificationsDailyLoggingCenter.identifier(namespace)
        #expect(added.map(\.identifier) == [identifier])
        #expect(try NativeDailyLoggingNotificationCodec.pending(added, identifier: identifier) == schedule)
        let trigger = try #require(added.first?.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.hour == 21 && trigger.dateComponents.minute == 30)
        #expect(trigger.dateComponents.timeZone == TimeZone(identifier: "Asia/Tbilisi"))
        #expect(try await center.authorization() == .provisional)
    }

    @Test func aChangedScheduleUsesTheSameIdentifierSoItReplacesTheRequest() async throws {
        let system = RecordingSystem()
        let center = UserNotificationsDailyLoggingCenter(namespace: nil, system: system)
        for hour in [8, 20] {
            try await center.replaceDailyLogging(
                NativeDailyLoggingSchedule(time: .init(hour: hour, minute: 0), timeZoneID: "UTC"))
        }
        #expect(system.added.map(\.identifier) == Array(repeating: "dev.po4yka.veyrandi.daily-logging", count: 2))
    }
}

/// How many gate bodies run at once.
private final class OverlapCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var active = 0
    private(set) var peak = 0
    func enter() {
        lock.withLock {
            active += 1; peak = max(peak, active)
        }
    }
    func leave() { lock.withLock { active -= 1 } }
}

extension NativeNotificationBudgetTests {
    @Test func twoReplacementsStartedTogetherDoNotOverlap() async {
        let counter = OverlapCounter()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<3 {
                group.addTask {
                    await NativeNotificationGate.shared.run {
                        counter.enter()
                        try? await Task.sleep(for: .milliseconds(30))
                        counter.leave()
                    }
                }
            }
        }
        #expect(counter.peak == 1)
    }
}
