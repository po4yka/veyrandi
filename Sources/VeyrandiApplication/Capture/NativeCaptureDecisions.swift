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
        for card in cards {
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
