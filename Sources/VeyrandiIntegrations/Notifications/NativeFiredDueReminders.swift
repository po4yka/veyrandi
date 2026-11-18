import Foundation

/// The fire time of the request that was added for each due reminder, kept in the defaults. A reminder whose time
/// has come is not added again, so a late reminder never repeats one that the person already got. A time that
/// came while notifications were off does not count. The identifiers hold no name and no amount.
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

    /// The last time at which a publication found that notifications were allowed.
    var permittedAt: Date? {
        (defaults.object(forKey: key + ".permitted") as? Double).map(Date.init(timeIntervalSince1970:))
    }

    func setPermitted(at time: Date) { defaults.set(time.timeIntervalSince1970, forKey: key + ".permitted") }

    /// For a publication that finds notifications off: a time after the last allowed publication is not evidence
    /// that the person got the reminder, so it leaves the record and the reminder can be added again later.
    func forgetUndelivered() {
        let permitted = permittedAt
        replace(times.filter { time in permitted.map { time.value <= $0 } ?? false })
    }
}
