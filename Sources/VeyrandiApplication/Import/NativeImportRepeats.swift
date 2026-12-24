import Foundation
import VeyrandiCore

public enum NativeImportRepeat: String, Hashable, Sendable, CaseIterable {
    case daily, weekly, monthly, quarterly, yearly

    private static let words: [Self: [String]] = [
        .daily: [
            "daily", "every day", "each day", "ежедневно", "каждый день", "täglich", "jeden tag",
            "dagelijks", "elke dag", "diario", "diariamente", "cada día", "quotidien", "chaque jour", "tous les jours",
            "ogni giorno", "giornaliero",
            "щодня", "щодень", "кожен день", "quotidiano", "diário", "todo dia", "매일", "每天", "每日", "毎日",
            "يوميًا", "كل يوم", "יומי", "כל יום", "harian", "setiap hari", "tiap hari",
        ],
        .weekly: [
            "weekly", "wekelijks", "elke week", "every week", "each week", "еженедельно", "каждую неделю",
            "wöchentlich", "jede woche",
            "semanal", "semanalmente", "cada semana", "hebdomadaire", "chaque semaine", "toutes les semaines",
            "ogni settimana", "settimanale",
            "щотижня", "щотижнево", "кожен тиждень", "toda semana", "co tydzień", "tygodniowo", "매주", "每週", "每周", "毎週",
            "أسبوعيًا", "كل أسبوع", "שבועי", "כל שבוע", "mingguan", "setiap minggu", "tiap minggu",
        ],
        .monthly: [
            "monthly", "maandelijks", "elke maand", "every month", "each month", "ежемесячно", "каждый месяц",
            "monatlich", "jeden monat",
            "mensual", "mensualmente", "cada mes", "mensuel", "chaque mois", "tous les mois",
            "ogni mese", "mensile",
            "щомісяця", "щомісячно", "кожен місяць", "co miesiąc", "miesięcznie",
            "mensal", "mensalmente", "todo mês", "매달", "매월", "每月", "每個月", "毎月",
            "شهريًا", "كل شهر", "חודשי", "כל חודש", "bulanan", "setiap bulan", "tiap bulan", "ทุกเดือน", "รายเดือน",
        ],
        .quarterly: [
            "quarterly", "per kwartaal", "elk kwartaal", "every quarter", "each quarter", "ежеквартально",
            "каждый квартал",
            "vierteljährlich", "quartalsweise", "jedes quartal",
            "trimestral", "trimestralmente", "cada trimestre", "trimestriel", "chaque trimestre",
            "ogni trimestre", "trimestrale", "щокварталу", "щоквартально", "co kwartał", "kwartalnie", "매분기", "분기마다",
            "每季", "四半期ごと",
            "ربع سنوي", "كل ربع سنة", "كل ثلاثة أشهر", "רבעוני", "כל רבעון", "triwulanan", "setiap triwulan",
        ],
        .yearly: [
            "yearly", "jaarlijks", "elk jaar", "annual", "annually", "every year", "each year", "ежегодно",
            "каждый год", "jährlich",
            "jedes jahr",
            "anual", "anualmente", "cada año", "annuel", "chaque annee", "tous les ans", "ogni anno", "annuale",
            "щороку", "щорічно", "кожен рік",
            "todo ano", "co roku", "co rok", "rocznie",
            "매년", "每年", "毎年",
            "سنويًا", "كل سنة", "كل عام", "שנתי", "כל שנה", "tahunan", "setiap tahun", "tiap tahun",
        ],
    ]

    public init?(word: String) {
        let key = NativeImportValues.key(word).trimmingCharacters(in: .whitespaces)
        let match = Self.allCases.first { cadence in
            let words =
                Self.words[cadence, default: []] + Self.hindiWords[cadence, default: []]
                + [Self.finnishWords, Self.swedishWords, Self.norwegianWords, Self.danishWords]
                .flatMap { $0[cadence, default: []] }
            return words.contains { NativeImportValues.key($0) == key }
        }
        guard let match else { return nil }
        self = match
    }
}

public struct NativeImportRepeatPlan: Hashable, Sendable, Identifiable {
    public let row: String
    public let name: String
    public let cadence: NativeImportRepeat
    public let isOn: Bool
    public var id: String { row }
}

extension NativeImportEvaluation {
    func repeatNotRecognized(_ index: Int) -> Bool {
        let word = cell(.repeat, index)
        return !word.isEmpty && NativeImportRepeat(word: word) == nil
    }

    func repeatPlans(_ rows: [NativeImportRow]) -> [NativeImportRepeatPlan] {
        zip(sheet.rows.indices, rows).compactMap { index, row in
            guard row.state == .ready, row.transfer == nil,
                let cadence = NativeImportRepeat(word: cell(.repeat, index))
            else { return nil }
            let name = [cell(.payee, index), cell(.note, index), cell(.category, index)]
                .lazy.compactMap { NativeImportValues.name($0) }.first
            guard let name else { return nil }
            return .init(row: row.id, name: name, cadence: cadence, isOn: settings.repeating.contains(row.id))
        }
    }
}

extension NativeImportRepeat {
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

    func schedule(row: FinancialDate) throws -> RecurrenceSchedule {
        switch self {
        case .daily: .daily(every: 1)
        case .weekly: .weekly(every: 1, weekdays: [try NativeCaptureReview.isoWeekday(row)])
        case .monthly: .monthly(every: 1, day: row.day)
        case .quarterly: .monthly(every: 3, day: row.day)
        case .yearly: .yearly(every: 1, month: row.month, day: row.day)
        }
    }

    private static func adding(months: Int, to date: FinancialDate) throws -> FinancialDate {
        let total = date.year * 12 + date.month - 1 + months
        let year = total / 12, month = total % 12 + 1
        let days = stride(from: date.day, through: 28, by: -1)
        return try days.lazy.compactMap { FinancialDate(checkedYear: year, month: month, day: $0) }.first
            ?? FinancialDate(year: year, month: month, day: date.day)
    }
}

extension NativeImportCommand {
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
            let unit = try unit(of: row.account, units: units)
            var input = NativeRepeatingPaymentInput(
                spaceID: book.spaceID, name: proposal.name, amount: amount, isEstimate: false,
                account: .init(spaceID: book.spaceID, id: unit.id), category: category(of: row, categories: categories),
                note: nil, schedule: try proposal.cadence.schedule(row: date), missingDay: .lastValidDay, start: start,
                timeZoneIdentifier: timeZone.identifier)
            input.id = id("repeat", row.id)
            input.direction = row.isIncome ? .receivable : .payable
            let plan = try NativeOccurrenceCommands.newPlan(
                input, metadata: metadata, rule: id("rule", row.id), terms: id("terms", row.id))
            return .repeatingPayment(plan)
        }
    }
}
