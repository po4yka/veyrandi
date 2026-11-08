public import Foundation
public import VeyrandiCore

/// The record or the earlier draft that a card may repeat.
public struct NativeCaptureDuplicate: Hashable, Sendable {
    public let name: String
    public let date: FinancialDate
    public let amount: Money
    public let isEarlierDraft: Bool
}

extension NativeCaptureReview {
    /// The cards that may repeat a record of the book or an earlier card. A card without an exact amount in the
    /// account currency or without a name cannot be compared.
    public static func duplicates(
        _ cards: [NativeCaptureCard], unit: AccountUnit?, book: LedgerBook
    ) -> [UUID: NativeCaptureDuplicate] {
        let index = NativeRecordMatchIndex(book: book)
        var earlier = Set<NativeRecordMatchIndex.Key>()
        var result: [UUID: NativeCaptureDuplicate] = [:]
        // A planned payment is not a record, so it cannot repeat one.
        for card in cards where !card.planned {
            guard let amount = money(card, unit: unit), let date = card.item.date,
                let key = NativeRecordMatchIndex.Key(
                    date: date, amount: amount, isIncome: card.item.kind == .income, name: card.item.name)
            else { continue }
            if let match = index.match(key) {
                result[card.id] = .init(name: match.name, date: match.date, amount: match.amount, isEarlierDraft: false)
            } else if earlier.contains(key) {
                result[card.id] = .init(name: card.item.name, date: date, amount: amount, isEarlierDraft: true)
            }
            earlier.insert(key)
        }
        return result
    }

    /// The Recorded answer of an invoice: it was paid, so the record is dated today and not on the document date.
    public static func recorded(_ card: NativeCaptureCard, today: FinancialDate) -> NativeCaptureCard {
        var answered = card
        answered.item.date = today
        answered.item.issues.removeAll { [.invoice, .missingDate, .futureDate].contains($0) }
        return answered
    }

    /// An expense that is an invoice or that states a clear repeat can become a planned payment.
    public static func canPlan(_ card: NativeCaptureCard) -> Bool {
        guard card.item.kind == .expense, !card.planned else { return false }
        return card.item.issues.contains(.invoice)
            || [.weekly, .monthly, .yearly].contains(card.item.repeatRule)
    }

    /// The Planned answer: an invoice is one payment on its due date, and a clear repeat starts on the card date.
    public static func planned(_ card: NativeCaptureCard, today: FinancialDate) -> NativeCaptureCard {
        guard canPlan(card) else { return card }
        var answered = card
        answered.planned = true
        answered.item.date = card.item.date ?? today
        answered.item.issues.removeAll { [.invoice, .repeats, .missingDate, .futureDate].contains($0) }
        return answered
    }

    /// The planned payment of a card with the Planned answer, in the account that saves the review.
    public static func plan(
        _ card: NativeCaptureCard, unit: AccountUnit, timeZoneIdentifier: String
    ) throws -> NativeRepeatingPaymentInput {
        let name = card.item.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard card.planned, let money = money(card, unit: unit), let start = card.item.date, !name.isEmpty else {
            throw DomainValidationError.invalidValue("capture plan")
        }
        let space = unit.metadata.spaceID
        let schedule = try repeatSchedule(card.item.repeatRule, start: start)
        var input = NativeRepeatingPaymentInput(
            spaceID: space, name: name, amount: money, isEstimate: false, account: .init(spaceID: space, id: unit.id),
            category: card.category, note: nil,
            schedule: schedule ?? .monthly(every: 1, day: start.day), missingDay: .lastValidDay,
            start: start, timeZoneIdentifier: timeZoneIdentifier)
        input.repeats = schedule != nil
        return input
    }

    /// The schedule of a clear repeat from its first date. An unclear repeat has none.
    private static func repeatSchedule(
        _ rule: NativeCaptureRepeat?, start: FinancialDate
    ) throws -> RecurrenceSchedule? {
        switch rule {
        case .weekly: .weekly(every: 1, weekdays: [try isoWeekday(start)])
        case .monthly: .monthly(every: 1, day: start.day)
        case .yearly: .yearly(every: 1, month: start.month, day: start.day)
        case .unclear, nil: nil
        }
    }

    /// Monday is 1 and Sunday is 7, as the weekly schedule counts them.
    private static func isoWeekday(_ day: FinancialDate) throws -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        guard let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day)) else {
            throw DomainValidationError.invalidValue("capture plan date")
        }
        return (calendar.component(.weekday, from: date) + 5) % 7 + 1
    }
}

/// The one availability state of an AI entry method, read before the method opens. The form is always available.
public enum NativeCaptureMethodState: Hashable, Sendable {
    case available, analysisOff, microphoneOff, speechUnavailable

    /// A missing speech model is available, because the method offers its download.
    public static func resolve(
        _ source: NativeCaptureSource, analysisOff: Bool, microphoneDenied: Bool, voice: NativeCaptureVoiceReadiness?
    ) -> Self {
        if analysisOff { return .analysisOff }
        guard source == .voice else { return .available }
        if microphoneDenied { return .microphoneOff }
        return voice == .unsupported ? .speechUnavailable : .available
    }
}
