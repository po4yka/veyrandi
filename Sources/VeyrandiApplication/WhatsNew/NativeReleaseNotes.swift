import Foundation

/// One visible change of an app version. The keys name String Catalog entries.
public struct NativeReleaseNote: Hashable, Sendable {
    public let titleKey: String
    public let detailKey: String
    public let symbol: String

    public init(titleKey: String, detailKey: String, symbol: String) {
        self.titleKey = titleKey; self.detailKey = detailKey; self.symbol = symbol
    }
}

/// The release notes, keyed by app version. A version with no entry has no visible changes.
public enum NativeReleaseNotes {
    public static let catalog: [String: [NativeReleaseNote]] = ["0.1.0": firstVersion]

    private static let firstVersion: [NativeReleaseNote] = [
        .init(
            titleKey: "Bank file import",
            detailKey: "Import a bank statement file and review each row before it saves.",
            symbol: "square.and.arrow.down"),
        .init(
            titleKey: "Subscription review",
            detailKey: "Review each subscription: this month's charges, usage, overlaps, and paying accounts.",
            symbol: "arrow.triangle.2.circlepath"),
        .init(
            titleKey: "Purchase decisions",
            detailKey: "Keep a waiting list, review a purchase, and set a commitment before you buy.",
            symbol: "cart"),
        .init(
            titleKey: "Converter and travel currency",
            detailKey: "Convert an amount with your own rates and keep a travel currency next to your own.",
            symbol: "coloncurrencysign.arrow.trianglehead.counterclockwise.rotate.90"),
        .init(
            titleKey: "Calendar day view",
            detailKey: "See the spending of each day in a month and open the records of a day.",
            symbol: "calendar"),
        .init(
            titleKey: "Shared trip balance",
            detailKey: "See who paid what on a trip and what each person owes.", symbol: "person.2"),
        .init(
            titleKey: "Month review story",
            detailKey: "Read a short story of a month, with a source row for each amount.", symbol: "book"),
        .init(
            titleKey: "Effects", detailKey: "Soft visual effects now follow the Reduce Motion setting.",
            symbol: "sparkles"),
    ]

    public static func notes(for version: String) -> [NativeReleaseNote] { catalog[version] ?? [] }

    /// The notes of every version after `lastSeen` up to `current`, the newest version first. An update that skips
    /// a version still shows the notes of the skipped one. Without `lastSeen` the notes are those of `current`.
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

    /// Version numbers compare part by part as numbers, so 0.9.0 is before 0.10.0.
    static func isBefore(_ first: String, _ second: String) -> Bool {
        first.compare(second, options: .numeric) == .orderedAscending
    }
}
