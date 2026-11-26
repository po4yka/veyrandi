import Foundation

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

    var permittedAt: Date? {
        (defaults.object(forKey: key + ".permitted") as? Double).map(Date.init(timeIntervalSince1970:))
    }

    func setPermitted(at time: Date) { defaults.set(time.timeIntervalSince1970, forKey: key + ".permitted") }

    func forgetUndelivered() {
        let permitted = permittedAt
        replace(times.filter { time in permitted.map { time.value <= $0 } ?? false })
    }
}
