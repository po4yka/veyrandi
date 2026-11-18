import Foundation

/// The fire time of the request that was added for each due reminder, kept in the defaults. A reminder whose time
/// has come is not added again, so a late reminder never repeats one that the person already got. The identifiers
/// hold no name and no amount.
struct NativeFiredDueReminders {
    private let defaults: UserDefaults
    private let key: String

    init(namespace: UUID?, defaults: UserDefaults) {
        self.defaults = defaults
        key = "dev.po4yka.veyrandi.upcoming-due.fired" + (namespace.map { "." + $0.uuidString } ?? "")
    }

    var times: [String: Date] {
        (defaults.dictionary(forKey: key) as? [String: Double] ?? [:]).mapValues(Date.init(timeIntervalSince1970:))
    }

    func replace(_ times: [String: Date]) {
        defaults.set(times.mapValues(\.timeIntervalSince1970), forKey: key)
    }
}
