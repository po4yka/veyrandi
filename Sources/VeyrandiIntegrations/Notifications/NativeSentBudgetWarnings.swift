import Foundation

/// The identifiers of the budget warnings that were sent, kept in the defaults, so each warning is sent only once.
/// A later period has a new identifier, so the same envelope can warn again in the next period.
struct NativeSentBudgetWarnings {
    private let defaults: UserDefaults
    private let key: String

    init(namespace: UUID?, defaults: UserDefaults) {
        self.defaults = defaults
        key = "dev.po4yka.veyrandi.budget-warning.sent" + (namespace.map { "." + $0.uuidString } ?? "")
    }

    func contains(_ id: String) -> Bool { defaults.stringArray(forKey: key)?.contains(id) ?? false }

    func insert(_ id: String) {
        var sent = Set(defaults.stringArray(forKey: key) ?? [])
        sent.insert(id)
        defaults.set(Array(sent).sorted(), forKey: key)
    }
}
