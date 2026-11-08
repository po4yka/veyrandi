import Foundation
public import VeyrandiCore

/// How often a Repeat word of a bank file says that a payment comes back.
public enum NativeImportRepeat: String, Hashable, Sendable, CaseIterable {
    case daily, weekly, monthly, quarterly, yearly

    /// English and Russian Repeat words. They are compared as folded keys.
    private static let words: [Self: [String]] = [
        .daily: ["daily", "every day", "each day", "ежедневно", "каждый день"],
        .weekly: ["weekly", "every week", "each week", "еженедельно", "каждую неделю"],
        .monthly: ["monthly", "every month", "each month", "ежемесячно", "каждый месяц"],
        .quarterly: ["quarterly", "every quarter", "each quarter", "ежеквартально", "каждый квартал"],
        .yearly: ["yearly", "annual", "annually", "every year", "each year", "ежегодно", "каждый год"],
    ]

    /// The cadence of a Repeat word, or nil for a word that names none.
    public init?(word: String) {
        let key = NativeImportValues.key(word).trimmingCharacters(in: .whitespaces)
        let match = Self.allCases.first { cadence in
            Self.words[cadence, default: []].contains { NativeImportValues.key($0) == key }
        }
        guard let match else { return nil }
        self = match
    }
}

/// A Repeat word of a ready expense row. Only a ticked proposal creates a repeating payment at commit.
public struct NativeImportRepeatPlan: Hashable, Sendable, Identifiable {
    /// The row identity of the file.
    public let row: String
    public let name: String
    public let cadence: NativeImportRepeat
    /// True when the person ticked the proposal. A proposal is off by default.
    public let isOn: Bool
    public var id: String { row }
}

extension NativeImportEvaluation {
    /// True when the row has a Repeat word that names no cadence. The row imports as an ordinary record.
    func repeatNotRecognized(_ index: Int) -> Bool {
        let word = cell(.repeat, index)
        return !word.isEmpty && NativeImportRepeat(word: word) == nil
    }

    /// The proposals of the ready expense rows with a known Repeat word and a name for the payment.
    func repeatPlans(_ rows: [NativeImportRow]) -> [NativeImportRepeatPlan] {
        zip(sheet.rows.indices, rows).compactMap { index, row in
            guard row.state == .ready, !row.isIncome, let cadence = NativeImportRepeat(word: cell(.repeat, index))
            else { return nil }
            let name = [cell(.payee, index), cell(.note, index), cell(.category, index)]
                .lazy.compactMap { NativeImportValues.name($0) }.first
            guard let name else { return nil }
            return .init(row: row.id, name: name, cadence: cadence, isOn: settings.repeating.contains(row.id))
        }
    }
}
