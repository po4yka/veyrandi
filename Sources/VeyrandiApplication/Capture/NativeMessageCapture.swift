public import Foundation
public import VeyrandiCore

/// A bank message that a Shortcuts automation passed to the app. It is text only and is not a financial write: the
/// app turns it into unsaved drafts, and the person reviews and saves each one.
public struct NativeMessageCaptureRequest: Hashable, Sendable, Codable, Identifiable {
    public let id: UUID
    /// The book that was open when the message came. Nil means the book that opens next.
    public let spaceID: UUID?
    public let text: String
    public let receivedAt: Date

    public init(spaceID: UUID?, text: String, receivedAt: Date, id: UUID = UUID()) {
        self.id = id; self.spaceID = spaceID; self.text = text; self.receivedAt = receivedAt
    }

    /// The on-device reader finds the amounts. A message with no amount gives no draft, so nothing waits empty.
    public func drafts(
        in book: LedgerBook, unit: AccountUnit?, today: FinancialDate, locale: Locale
    ) throws -> [NativeEntryDraft] {
        if let spaceID, spaceID != book.spaceID.rawValue { throw DomainValidationError.scopeMismatch }
        let input = try NativeCaptureInput(
            source: .text, text: String(text.prefix(NativeCaptureInput.textLimit)), today: today,
            localeIdentifier: locale.identifier,
            categoryNames: NativeCaptureReview.categories(for: .expense, in: book).map(\.name))
        let cards = NativeCaptureReview.cards(NativeCaptureParser.parse(input), book: book)
        guard !cards.isEmpty else { throw NativeCaptureFailure.empty }
        return cards.map {
            NativeCaptureReview.formDraft($0, spaceID: book.spaceID, unit: unit, today: today, locale: locale)
        }
    }
}

/// The messages that wait for their book, in one protected file. A message stays until its drafts are saved.
public struct NativeMessageCaptureStore: Sendable {
    let url: URL
    public init(url: URL) { self.url = url }
    /// An unreadable file gives none, because a message that cannot be read cannot be reviewed.
    public func pending() -> [NativeMessageCaptureRequest] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([NativeMessageCaptureRequest].self, from: data)) ?? []
    }

    public func add(_ request: NativeMessageCaptureRequest) throws { try write(pending() + [request]) }

    public func remove(_ done: [NativeMessageCaptureRequest]) throws {
        let removed = Set(done.map(\.id))
        try write(pending().filter { !removed.contains($0.id) })
    }

    private func write(_ requests: [NativeMessageCaptureRequest]) throws {
        let files = FileManager.default
        guard !requests.isEmpty else {
            if files.fileExists(atPath: url.path) { try files.removeItem(at: url) }
            return
        }
        try files.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        // Until first unlock: the capture intent runs on a locked device, as the Wallet inbox does.
        try JSONEncoder().encode(requests).write(
            to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}

extension NativeMessageCaptureStore {
    /// The inbox in the app group, where the share extension and the Capture a bank message action leave text.
    public static var shared: NativeMessageCaptureStore? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.dev.po4yka.veyrandi").map {
            NativeMessageCaptureStore(url: $0.appending(path: "Capture").appending(path: "messages.json"))
        }
    }
}
