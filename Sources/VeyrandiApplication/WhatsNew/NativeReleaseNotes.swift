import Foundation

public struct NativeReleaseNote: Hashable, Sendable {
    public let titleKey: String
    public let detailKey: String
    public let symbol: String

    public init(titleKey: String, detailKey: String, symbol: String) {
        self.titleKey = titleKey; self.detailKey = detailKey; self.symbol = symbol
    }
}

public enum NativeReleaseNotes {
    public static let catalog: [String: [NativeReleaseNote]] = ["0.1.0": firstVersion]

    private static let firstVersion: [NativeReleaseNote] = [
        .init(
            titleKey: "Bank file import",
            detailKey: "Import a bank statement file and review each row before it saves.",
            symbol: "row-import"),
        .init(
            titleKey: "Subscription review",
            detailKey: "Review each subscription: this month's charges, usage, overlaps, and paying accounts.",
            symbol: "refresh-cw"),
        .init(
            titleKey: "Purchase decisions",
            detailKey: "Keep a waiting list, review a purchase, and set a spending rule before you buy.",
            symbol: "scale"),
        .init(
            titleKey: "Converter and travel currency",
            detailKey: "Convert an amount with your own rates and keep a travel currency next to your own.",
            symbol: "settings-currency"),
        .init(
            titleKey: "Calendar day view",
            detailKey: "See the spending of each day in a month and open the records of a day.",
            symbol: "row-calendar"),
        .init(
            titleKey: "Shared trip balance",
            detailKey: "See who paid what on a trip and what each person owes.", symbol: "luggage"),
        .init(
            titleKey: "Month review story",
            detailKey: "Read a short story of a month, with a source row for each amount.", symbol: "book"),
        .init(
            titleKey: "Effects", detailKey: "Soft visual effects now follow the Reduce Motion setting.",
            symbol: "settings-appearance"),
    ]

    public static func notes(for version: String) -> [NativeReleaseNote] { catalog[version] ?? [] }

    public static func notes(
        after lastSeen: String?, through current: String,
        in catalog: [String: [NativeReleaseNote]] = NativeReleaseNotes.catalog
    ) -> [NativeReleaseNote] {
        guard let lastSeen else { return catalog[current] ?? [] }
        return catalog.keys
            .filter { isBefore(lastSeen, $0) && !isBefore(current, $0) }
            .sorted { isBefore($1, $0) }
            .flatMap { catalog[$0] ?? [] }
    }

    static func isBefore(_ first: String, _ second: String) -> Bool {
        first.compare(second, options: .numeric) == .orderedAscending
    }
}
