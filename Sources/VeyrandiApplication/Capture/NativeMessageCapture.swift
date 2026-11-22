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

    /// Text past the capture limit is never read, so it is not kept. The cut is at white space, so it never
    /// leaves the first digits of a number as another amount.
    public init(spaceID: UUID?, text: String, receivedAt: Date, id: UUID = UUID()) {
        self.id = id; self.spaceID = spaceID; self.text = Self.limited(text)
        self.receivedAt = receivedAt
    }

    /// Keep complete tokens, including numbers whose digit groups are separated by spaces.
    static func limited(_ text: String) -> String {
        let head = text.prefix(NativeCaptureInput.textLimit)
        guard head.endIndex != text.endIndex else { return text }
        let tail = text[head.endIndex...]
        var retained = head
        let cutsWord = tail.first?.isWhitespace == false && head.last?.isWhitespace == false
        let joinsDigits =
            tail.drop(while: \.isWhitespace).first?.isNumber == true
            && head.last(where: { !$0.isWhitespace })?.isNumber == true
        let cutsDigits = cutsWord && head.reversed().prefix(while: { !$0.isWhitespace }).contains(where: \.isNumber)
        if cutsWord || joinsDigits {
            while retained.last?.isWhitespace == true { retained = retained.dropLast() }
            retained = retained.lastIndex(where: \.isWhitespace).map { retained[..<$0] } ?? retained.prefix(0)
        }
        if joinsDigits || cutsDigits {
            while retained.last?.isNumber == true {
                retained = retained.lastIndex(where: \.isWhitespace).map { retained[..<$0] } ?? retained.prefix(0)
            }
        }
        while retained.last?.isWhitespace == true { retained = retained.dropLast() }
        return String(retained)
    }

    /// True when the on-device reader finds an amount in the text. The app keeps no message without one, so the
    /// share extension asks this before it says that a text was saved. It needs no book.
    public var holdsAmount: Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.year, .month, .day], from: receivedAt)
        guard let day = try? FinancialDate(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0),
            let input = try? NativeCaptureInput(
                source: .text, text: text, today: day, localeIdentifier: Locale.current.identifier)
        else { return false }
        return !NativeCaptureParser.parse(input).items.isEmpty
    }

    /// The on-device reader finds the amounts. A message with no amount gives no draft, so nothing waits empty.
    /// The message is read on the day it came, so a draft that waited keeps that day and "yesterday" counts from it.
    /// `calendar` gives the day the message came; nil is the Gregorian calendar in the device time zone. A financial
    /// day is a Gregorian day, so the calendar that the device shows must not date a draft.
    public func drafts(
        in book: LedgerBook, unit: AccountUnit?, today: FinancialDate, locale: Locale, calendar: Calendar? = nil
    ) throws -> [NativeEntryDraft] {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        let calendar = calendar ?? gregorian
        if let spaceID, spaceID != book.spaceID.rawValue { throw DomainValidationError.scopeMismatch }
        let parts = calendar.dateComponents([.year, .month, .day], from: receivedAt)
        let came = try? FinancialDate(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
        // A device clock that was ahead when the message came does not date a draft after today.
        let day = came.map { min($0, today) } ?? today
        let input = try NativeCaptureInput(
            source: .text, text: Self.limited(text), today: day,
            localeIdentifier: locale.identifier,
            categoryNames: NativeCaptureReview.categories(for: .expense, in: book).map(\.name))
        let cards = NativeCaptureReview.cards(NativeCaptureParser.parse(input), book: book)
        guard !cards.isEmpty else { throw NativeCaptureFailure.empty }
        return cards.map {
            NativeCaptureReview.formDraft($0, spaceID: book.spaceID, unit: unit, today: day, locale: locale)
        }
    }
}

/// A receipt and its drafts are accepted in the same transaction.
public protocol NativeMessageDraftStore: NativeEntryDraftStore {
    func importMessage(_ requestID: UUID, drafts: [NativeEntryDraft]) async throws -> UUID?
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

    public func add(_ request: NativeMessageCaptureRequest) throws { try change { $0 + [request] } }

    /// An unscoped share belongs to the first book that claims it, including after a restart.
    public func claim(_ id: UUID, for spaceID: UUID) throws -> NativeMessageCaptureRequest? {
        var claimed: NativeMessageCaptureRequest?
        try change { pending in
            pending.map { request in
                guard request.id == id, request.spaceID == nil || request.spaceID == spaceID else { return request }
                let scoped = NativeMessageCaptureRequest(
                    spaceID: spaceID, text: request.text, receivedAt: request.receivedAt, id: request.id)
                claimed = scoped
                return scoped
            }
        }
        return claimed
    }

    public func remove(_ done: [NativeMessageCaptureRequest]) throws {
        let removed = Set(done.map(\.id))
        try change { $0.filter { !removed.contains($0.id) } }
    }

    /// The app and the share extension both change the file, so each read and write is one coordinated step and
    /// a message that one of them adds meanwhile is not lost.
    private func change(_ edit: ([NativeMessageCaptureRequest]) -> [NativeMessageCaptureRequest]) throws {
        var failure: NSError?
        var written: (any Error)?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &failure) { _ in
            do {
                var current: [NativeMessageCaptureRequest] = []
                if FileManager.default.fileExists(atPath: url.path) {
                    // A file that is there but cannot be read now, as before the first unlock, is not replaced.
                    let data = try Data(contentsOf: url)
                    current = try JSONDecoder().decode([NativeMessageCaptureRequest].self, from: data)
                }
                try write(edit(current))
            } catch { written = error }
        }
        if let error = failure ?? written { throw error }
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
