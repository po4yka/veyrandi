public import Foundation
public import VeyrandiCore

public struct NativeMessageCaptureRequest: Hashable, Sendable, Codable, Identifiable {
    public let id: UUID
    public let spaceID: UUID?
    public let text: String
    public let receivedAt: Date

    public init(spaceID: UUID?, text: String, receivedAt: Date, id: UUID = UUID()) {
        self.id = id; self.spaceID = spaceID; self.text = Self.limited(text)
        self.receivedAt = receivedAt
    }

    public static func sharedText(_ items: [String?]) -> String? {
        let loaded = items.compactMap { $0 }
        guard !loaded.isEmpty, loaded.count == items.count else { return nil }
        return loaded.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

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

    public var holdsAmount: Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.year, .month, .day], from: receivedAt)
        guard let day = FinancialDate(checkedYear: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
        else { return false }
        do {
            let input = try NativeCaptureInput(
                source: .text, text: text, today: day, localeIdentifier: Locale.current.identifier)
            return !NativeCaptureParser.parse(input).items.isEmpty
        } catch {
            return false
        }
    }

    public func drafts(
        in book: LedgerBook, unit: AccountUnit?, today: FinancialDate, locale: Locale, calendar: Calendar? = nil
    ) throws -> [NativeEntryDraft] {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        let calendar = calendar ?? gregorian
        if let spaceID, spaceID != book.spaceID.rawValue { throw DomainValidationError.scopeMismatch }
        let parts = calendar.dateComponents([.year, .month, .day], from: receivedAt)
        let came = FinancialDate(checkedYear: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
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

public struct NativeMessageCaptureStore: Sendable {
    private let files: NativeCaptureEntryFiles<NativeMessageCaptureRequest>

    public init(directory: URL, now: @escaping @Sendable () -> Date) {
        files = .init(directory: directory, stage: "message capture queue read", now: now)
    }

    public func pending() -> [NativeMessageCaptureRequest] {
        do {
            return try files.stored().map(\.entry)
        } catch {
            NativeFailureLog.record("message capture queue read", error)
            return []
        }
    }

    public enum Submission: Hashable, Sendable {
        case saved(shortened: Bool)
        case noAmount(shortened: Bool)
        case unavailable
    }

    public static func submit(
        _ text: String, spaceID: UUID?, receivedAt: Date, to store: Self?
    ) -> Submission {
        guard let store else { return .unavailable }
        let request = NativeMessageCaptureRequest(spaceID: spaceID, text: text, receivedAt: receivedAt)
        let shortened = request.text != text
        do {
            return try store.add(request) ? .saved(shortened: shortened) : .noAmount(shortened: shortened)
        } catch {
            NativeFailureLog.record("message capture save", error)
            return .unavailable
        }
    }

    public func add(_ request: NativeMessageCaptureRequest) throws -> Bool {
        guard request.holdsAmount else { return false }
        try files.append(request)
        return true
    }

    public func claim(_ id: UUID, for spaceID: UUID) throws -> NativeMessageCaptureRequest? {
        guard let held = try files.stored().first(where: { $0.entry.id == id }),
            held.entry.spaceID == nil || held.entry.spaceID == spaceID
        else { return nil }
        let scoped = NativeMessageCaptureRequest(
            spaceID: spaceID, text: held.entry.text, receivedAt: held.entry.receivedAt, id: id)
        if held.entry.spaceID == nil { try files.write(scoped, to: held.url) }
        return scoped
    }

    public func remove(_ done: [NativeMessageCaptureRequest]) throws {
        let removed = Set(done.map(\.id))
        for held in try files.stored() where removed.contains(held.entry.id) {
            try FileManager.default.removeItem(at: held.url)
        }
    }
}

extension NativeMessageCaptureStore {
    public static func shared(now: @escaping @Sendable () -> Date) -> NativeMessageCaptureStore? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.dev.po4yka.veyrandi").map {
            NativeMessageCaptureStore(directory: $0.appending(path: "Capture").appending(path: "Messages"), now: now)
        }
    }
}
