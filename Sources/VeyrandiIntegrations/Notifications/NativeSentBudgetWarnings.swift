import Foundation

struct NativeSentBudgetWarnings {
    private let defaults: UserDefaults
    private let key: String

    init(namespace: UUID?, spaceID: UUID, defaults: UserDefaults) {
        self.defaults = defaults
        key =
            "dev.po4yka.veyrandi.budget-warning.sent" + (namespace.map { "." + $0.uuidString } ?? "")
            + "." + spaceID.uuidString
    }

    func contains(_ id: String) -> Bool { defaults.stringArray(forKey: key)?.contains(id) ?? false }

    func retain(_ ids: Set<String>) {
        let previous = defaults.stringArray(forKey: key) ?? []
        let current = previous.filter { ids.contains($0) }
        guard current != previous else { return }
        if current.isEmpty { defaults.removeObject(forKey: key) } else { defaults.set(current, forKey: key) }
    }

    func insert(_ id: String) {
        var sent = Set(defaults.stringArray(forKey: key) ?? [])
        sent.insert(id)
        defaults.set(Array(sent).sorted(), forKey: key)
    }
}
