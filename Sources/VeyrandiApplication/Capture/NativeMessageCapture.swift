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

public protocol NativeMessageDraftStore: NativeEntryDraftStore {
    func importMessage(_ requestID: UUID, drafts: [NativeEntryDraft]) async throws -> UUID?
}

public struct NativeMessageCaptureStore: Sendable {
    let url: URL
    public init(url: URL) { self.url = url }
    public func pending() -> [NativeMessageCaptureRequest] {
        do {
            return try JSONDecoder().decode([NativeMessageCaptureRequest].self, from: Data(contentsOf: url))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return []
        } catch {
            NativeFailureLog.record("message capture queue read", error)
            return []
        }
    }

    public func add(_ request: NativeMessageCaptureRequest) throws { try change { $0 + [request] } }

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

    private func change(_ edit: ([NativeMessageCaptureRequest]) -> [NativeMessageCaptureRequest]) throws {
        var failure: NSError?
        var written: (any Error)?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &failure) { _ in
            do {
                var current: [NativeMessageCaptureRequest] = []
                if FileManager.default.fileExists(atPath: url.path) {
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
        try JSONEncoder().encode(requests).write(
            to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}

extension NativeMessageCaptureStore {
    public static var shared: NativeMessageCaptureStore? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.dev.po4yka.veyrandi").map {
            NativeMessageCaptureStore(url: $0.appending(path: "Capture").appending(path: "messages.json"))
        }
    }
}
