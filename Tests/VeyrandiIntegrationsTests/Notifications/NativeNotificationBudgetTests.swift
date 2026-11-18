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

    @Test func aCenterKeepsTheRequestsThatFireFirst() {
        let start = Date(timeIntervalSince1970: 1_790_000_000)
        // 40 requests, the latest first.
        let requests = (0..<40).reversed().map { (id: $0, date: start.addingTimeInterval(Double($0) * 86_400)) }
        let kept = NativeNotificationBudget.kept(requests, for: .warranty, fireDate: \.date)
        #expect(kept.map(\.id) == Array(0..<8))
        #expect(NativeNotificationBudget.kept(requests, for: .upcomingDue, fireDate: \.date).count == 32)
        #expect(NativeNotificationBudget.kept(Array(requests.prefix(3)), for: .purchase, fireDate: \.date).count == 3)
    }

    @Test func requestsWithTheSameFireDateKeepTheirOrder() {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        let requests = (0..<20).map { (id: $0, date: date) }
        #expect(NativeNotificationBudget.kept(requests, for: .warranty, fireDate: \.date).map(\.id) == Array(0..<8))
    }
}

@Suite("Budget warning center")
struct UserNotificationsBudgetWarningCenterTests {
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
