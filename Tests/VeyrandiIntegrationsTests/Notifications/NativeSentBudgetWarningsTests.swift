import Foundation
import Testing

@testable import VeyrandiIntegrations

/// Each budget warning is sent only once, and the record of sent warnings is kept apart for each namespace.
@Suite("Sent budget warnings")
struct NativeSentBudgetWarningsTests {
    private let suite = "dev.po4yka.veyrandi.tests.sent-budget-warnings.\(UUID().uuidString)"
    private let first = "warn.budget-a.envelope-a.2026-11-1"
    private let nextPeriod = "warn.budget-a.envelope-a.2026-12-1"

    private func defaults() throws -> UserDefaults { try #require(UserDefaults(suiteName: suite)) }

    @Test("A sent warning is not sent again, and the same envelope warns again in the next period")
    func sentOnce() throws {
        let defaults = try defaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let sent = NativeSentBudgetWarnings(namespace: nil, defaults: defaults)
        #expect(!sent.contains(first))
        sent.insert(first)
        sent.insert(first)
        #expect(sent.contains(first))
        #expect(!sent.contains(nextPeriod))
        #expect(defaults.stringArray(forKey: "dev.po4yka.veyrandi.budget-warning.sent") == [first])
    }

    @Test("The record survives a new center on the same defaults")
    func recordSurvives() throws {
        let defaults = try defaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        NativeSentBudgetWarnings(namespace: nil, defaults: defaults).insert(first)
        #expect(NativeSentBudgetWarnings(namespace: nil, defaults: defaults).contains(first))
    }

    @Test("A test namespace keeps its own record")
    func namespacesAreApart() throws {
        let defaults = try defaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let namespace = UUID()
        let isolated = NativeSentBudgetWarnings(namespace: namespace, defaults: defaults)
        isolated.insert(first)
        #expect(isolated.contains(first))
        #expect(!NativeSentBudgetWarnings(namespace: nil, defaults: defaults).contains(first))
        #expect(!NativeSentBudgetWarnings(namespace: UUID(), defaults: defaults).contains(first))
        #expect(
            defaults.stringArray(forKey: "dev.po4yka.veyrandi.budget-warning.sent.\(namespace.uuidString)") == [first])
    }
}
