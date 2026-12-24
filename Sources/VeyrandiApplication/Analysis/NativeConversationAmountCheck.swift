import Foundation
import VeyrandiCore

struct NativeConversationAmountCheck {
    let language: AppLanguage
    private let values: [String: NativeConversationValue]
    private let records: [String: NativeConversationRecord]
    private let otherIDs: Set<String>
    let currencies: Set<String>
    let limits: [Counted: Int]
    let years: ClosedRange<Int>

    enum Counted { case day, week, month, year, hour, record, category, account, subscription, budget, plan }

    init(
        values: [NativeConversationValue], context: NativeConversationContext, window: NativeSpendingWindow,
        forecast: NativeSubscriptionForecast?, language: AppLanguage
    ) {
        self.language = language
        let records = context.records
        let workValue = values.first { $0.work != nil }
        var byID = Dictionary(uniqueKeysWithValues: values.map { ($0.id, $0) })
        if let workValue { byID["workHours"] = workValue }
        self.values = byID
        self.records = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        otherIDs = Set(
            context.categories.map(\.id) + context.tags.map(\.id) + context.accounts.map(\.id)
                + context.budgets.map(\.id) + (context.subscriptions + context.planned).map(\.id))
        currencies = Set(values.map(\.money.currency.code) + records.map(\.amount.currency.code))
        let dates =
            [window.previous?.start ?? window.current.start, window.current.end]
            + records.map(\.date) + context.budgets.flatMap { [$0.period.start, $0.period.end] }
            + (context.subscriptions + context.planned).map(\.date)
        let first = dates.min() ?? window.current.start, last = dates.max() ?? window.current.end
        let days = first.days(to: last) + 1
        func named(_ kinds: Set<NativeConversationValueKind>) -> Int {
            Set(values.filter { kinds.contains($0.kind) }.map(\.name)).count
        }
        years = first.year...last.year
        limits = [
            .day: days, .week: (days + 6) / 7, .month: forecast != nil ? 12 : (days + 27) / 28,
            .year: forecast != nil ? 1 : (days + 364) / 365, .hour: workValue == nil ? days * 24 : -1,
            .record: records.count + context.subscriptions.count + context.planned.count,
            .category: max(
                context.categories.count, named([.spendingCurrent, .spendingPrevious, .spendingChange])),
            .account: max(context.accounts.count, named([.balance])),
            .subscription: forecast?.subscriptions ?? context.subscriptions.count, .budget: context.budgets.count,
            .plan: context.planned.count,
        ]
    }

    func sentence(_ sentence: NativeConversationReply.Sentence) throws -> NativeConversationSentence {
        guard !sentence.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw NativeAnalysisFailure.invalidOutput
        }
        var parts: [NativeConversationSentence.Part] = []
        var evidence: [NativeConversationSentence.Evidence] = []
        var rest = Substring(sentence.text)
        while let open = rest.firstIndex(of: "{") {
            try appendText(rest[..<open], to: &parts)
            let tail = rest[rest.index(after: open)...]
            guard let close = tail.firstIndex(of: "}") else { throw NativeAnalysisFailure.unverifiedAmount }
            let id = String(tail[..<close])
            if let value = values[id] {
                if id == "workHours", let work = value.work {
                    parts.append(.workHours(work))
                } else {
                    parts.append(.amount(value.money, estimated: value.estimated))
                }
                evidence.append(.value(value))
            } else if let record = records[id] {
                parts.append(.amount(record.amount, estimated: false))
                evidence.append(.record(record))
            } else {
                throw NativeAnalysisFailure.unverifiedAmount
            }
            rest = tail[tail.index(after: close)...]
        }
        try appendText(rest, to: &parts)
        for id in sentence.evidence where !otherIDs.contains(id) {
            if let value = values[id] {
                evidence.append(.value(value))
            } else if let record = records[id] {
                evidence.append(.record(record))
            } else {
                throw NativeAnalysisFailure.invalidOutput
            }
        }
        var unique: [NativeConversationSentence.Evidence] = []
        for item in evidence where !unique.contains(item) { unique.append(item) }
        return .init(parts: parts, evidence: unique)
    }

    private func appendText(_ text: Substring, to parts: inout [NativeConversationSentence.Part]) throws {
        guard !text.isEmpty else { return }
        guard !containsAmount(text) else { throw NativeAnalysisFailure.unverifiedAmount }
        parts.append(.text(String(text)))
    }
}
