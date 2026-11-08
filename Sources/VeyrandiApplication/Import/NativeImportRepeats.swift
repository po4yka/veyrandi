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

extension NativeImportRepeat {
    /// The first payment date: the next date of the cadence after the row date that is on or after today. A row
    /// dated today therefore does not repeat itself.
    func firstDate(after row: FinancialDate, onOrAfter today: FinancialDate) throws -> FinancialDate {
        switch self {
        case .daily:
            return max(try row.adding(days: 1), today)
        case .weekly:
            return try row.adding(days: 7 * max(1, (row.days(to: today) + 6) / 7))
        case .monthly, .quarterly, .yearly:
            let step = [.monthly: 1, .quarterly: 3][self] ?? 12
            var count = 1
            var date = try Self.adding(months: step, to: row)
            while date < today {
                count += 1
                date = try Self.adding(months: step * count, to: row)
            }
            return date
        }
    }

    /// The schedule that keeps the day of the row. A missing day moves to the last day of the month.
    func schedule(row: FinancialDate) throws -> RecurrenceSchedule {
        switch self {
        case .daily: .daily(every: 1)
        case .weekly: .weekly(every: 1, weekdays: [try NativeCaptureReview.isoWeekday(row)])
        case .monthly: .monthly(every: 1, day: row.day)
        case .quarterly: .monthly(every: 3, day: row.day)
        case .yearly: .yearly(every: 1, month: row.month, day: row.day)
        }
    }

    /// The same day some months later, or the last day of a shorter month.
    private static func adding(months: Int, to date: FinancialDate) throws -> FinancialDate {
        let total = date.year * 12 + date.month - 1 + months
        let year = total / 12, month = total % 12 + 1
        let days = stride(from: date.day, through: 28, by: -1)
        return try days.lazy.compactMap { try? FinancialDate(year: year, month: month, day: $0) }.first
            ?? FinancialDate(year: year, month: month, day: date.day)
    }
}

extension NativeImportCommand {
    /// One repeating payment for each ticked proposal, in the same command as the records, so a failed save
    /// creates no payment.
    func repeatOperations(
        units: [String: AccountUnit], categories: [String: ScopedReference<VeyrandiCore.Category>]
    ) throws -> [LedgerCommandOperation] {
        guard !preview.createdRepeats.isEmpty else { return [] }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        let today = try FinancialDate(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
        let rows = Dictionary(uniqueKeysWithValues: preview.readyRows.map { ($0.id, $0) })
        return try preview.createdRepeats.map { proposal in
            guard let row = rows[proposal.row], let amount = row.amount, let date = row.date else {
                throw DomainValidationError.invalidValue("repeat row")
            }
            let start = try proposal.cadence.firstDate(after: date, onOrAfter: today)
            let unit = try unit(of: row, units: units)
            var input = NativeRepeatingPaymentInput(
                spaceID: book.spaceID, name: proposal.name, amount: amount, isEstimate: false,
                account: .init(spaceID: book.spaceID, id: unit.id), category: category(of: row, categories: categories),
                note: nil, schedule: try proposal.cadence.schedule(row: date), missingDay: .lastValidDay, start: start,
                timeZoneIdentifier: timeZone.identifier)
            input.id = id("repeat", row.id)
            let plan = try NativeOccurrenceCommands.newPlan(
                input, metadata: metadata, rule: id("rule", row.id), terms: id("terms", row.id))
            return .repeatingPayment(plan)
        }
    }
}
