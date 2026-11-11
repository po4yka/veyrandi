public import Foundation

/// One delivered notification of the app in the in-app inbox (DESIGN.md section 12). The text is the delivered text,
/// so the inbox shows nothing that the notification did not show.
public struct NativeInboxEntry: Hashable, Sendable, Identifiable {
    /// The kind of fact, which the glyph of the row names.
    public enum Kind: Hashable, Sendable {
        case due, budget, logging, purchase

        /// The kind of an owned request identifier; nil for a request that the app does not own.
        public init?(identifier: String) {
            let base = "dev.po4yka.veyrandi."
            guard identifier.hasPrefix(base) else { return nil }
            let owner = identifier.dropFirst(base.count)
            if owner.hasPrefix("upcoming-due.") {
                self = .due
            } else if owner.hasPrefix("budget-warning.") {
                self = .budget
            } else if owner == "daily-logging" || owner.hasPrefix("daily-logging.") {
                self = .logging
            } else if owner.hasPrefix("purchase.") || owner.hasPrefix("warranty.") {
                self = .purchase
            } else {
                return nil
            }
        }
    }

    public let id: String
    public let kind: Kind
    public let title: String
    public let body: String
    public let date: Date
    public let link: SystemSurfaceLink?

    public init(id: String, kind: Kind, title: String, body: String, date: Date, link: SystemSurfaceLink?) {
        self.id = id; self.kind = kind; self.title = title; self.body = body; self.date = date; self.link = link
    }

    /// The newest first, then by identifier.
    public static func ordered(_ entries: [NativeInboxEntry]) -> [NativeInboxEntry] {
        entries.sorted { ($0.date, $1.id) > ($1.date, $0.id) }
    }
}

/// Reads the delivered notifications of the app. The app passes the system implementation to the inbox page.
public protocol NativeNotificationInboxReading: Sendable {
    func delivered() async -> [NativeInboxEntry]
}
