import Foundation
public import VeyrandiCore

/// A service template of the picker. It suggests a name, a type, a symbol, and a repeat; it never suggests a
/// price, so the person enters the amount (F-063). The names are generic, not brands.
public struct NativeSubscriptionService: Hashable, Sendable, Identifiable {
    public enum Cycle: Hashable, Sendable { case monthly, yearly }

    public let id: String
    public let name: String
    public let kind: SubscriptionKind
    /// An SF Symbol name for the service tile.
    public let symbol: String
    public let cycle: Cycle

    public static let all: [Self] = [
        .init(id: "video", name: "Video streaming", kind: .video, symbol: "play.tv", cycle: .monthly),
        .init(id: "music", name: "Music streaming", kind: .music, symbol: "music.note", cycle: .monthly),
        .init(id: "podcasts", name: "Audiobooks", kind: .music, symbol: "headphones", cycle: .monthly),
        .init(id: "cloud", name: "Cloud storage", kind: .cloudStorage, symbol: "icloud", cycle: .monthly),
        .init(
            id: "mobile", name: "Mobile plan", kind: .mobile, symbol: "antenna.radiowaves.left.and.right",
            cycle: .monthly),
        .init(id: "internet", name: "Home internet", kind: .internet, symbol: "wifi", cycle: .monthly),
        .init(id: "software", name: "Software suite", kind: .software, symbol: "app.badge", cycle: .yearly),
        .init(id: "passwords", name: "Password manager", kind: .software, symbol: "key", cycle: .yearly),
        .init(id: "language", name: "Language course", kind: .learning, symbol: "book", cycle: .monthly),
        .init(id: "news", name: "News", kind: .learning, symbol: "newspaper", cycle: .monthly),
        .init(id: "gym", name: "Gym membership", kind: .fitness, symbol: "figure.run", cycle: .monthly),
        .init(id: "meals", name: "Meal kit", kind: .food, symbol: "fork.knife", cycle: .monthly),
        .init(id: "transit", name: "Transit pass", kind: .transport, symbol: "tram", cycle: .monthly),
        .init(id: "insurance", name: "Insurance", kind: .insurance, symbol: "shield", cycle: .yearly),
    ]

    /// Templates whose name contains the query, ignoring case and diacritics. An empty query lists all.
    public static func search(_ query: String) -> [Self] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return all }
        return all.filter { $0.name.range(of: text, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }

    /// The schedule of the template for a first charge day.
    public func schedule(firstCharge day: FinancialDate) -> RecurrenceSchedule {
        switch cycle {
        case .monthly: .monthly(every: 1, day: day.day)
        case .yearly: .yearly(every: 1, month: day.month, day: day.day)
        }
    }
}
