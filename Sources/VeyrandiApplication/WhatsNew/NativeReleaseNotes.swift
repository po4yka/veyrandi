import Foundation

/// One visible change of an app version. The keys name String Catalog entries.
public struct NativeReleaseNote: Hashable, Sendable {
    public let titleKey: String
    public let detailKey: String
    public let symbol: String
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

    /// The marketing version of the main bundle.
    public static var currentVersion: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}
