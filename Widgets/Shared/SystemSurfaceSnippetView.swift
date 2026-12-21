import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct SystemSurfaceSnippetView: View {
    enum Kind: Hashable, Sendable {
        case budgetRemaining
        case categorySpending(categoryID: UUID?, name: String)
        case subscriptionCount
        case due(title: String, answer: SystemSurfaceUpcoming.DueAnswer)
    }

    let snapshot: SystemSurfaceSnapshot?
    let kind: Kind

    init(snapshot: SystemSurfaceSnapshot?, kind: Kind) {
        self.snapshot = snapshot
        self.kind = kind
    }

    private var text: SystemSurfaceText {
        SystemSurfaceText(localeIdentifier: snapshot?.localeIdentifier ?? Locale.current.identifier)
    }

    var body: some View {
        let answer = SystemSurfaceSnippetAnswer(snapshot: snapshot, kind: kind, text: text)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(SystemSurfaceColor.tint(snapshot?.palette ?? .slate))
                    .frame(width: 24, height: 24)
                Text(verbatim: "Veyrandi").font(SystemSurfaceFigure.text(.footnote, weight: .medium)).foregroundStyle(
                    .secondary)
            }
            answer.body
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: 340, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: text("Veyrandi. \(answer.label)")))
    }
}

@MainActor
struct SystemSurfaceSnippetAnswer {
    let snapshot: SystemSurfaceSnapshot?
    let kind: SystemSurfaceSnippetView.Kind
    let text: SystemSurfaceText

    private struct Hero {
        let amount: SystemSurfaceAmount?
        let count: String?
        let caption: String
        let said: String
        let hiddenSaid: String
    }

    private struct Sentence {
        let amount: SystemSurfaceAmount?
        let category: String?
        var refundsExceed = false
        var nothing = false
    }

    private var content: SystemSurfaceContent? {
        if case .ready(let content) = snapshot?.state { return content }
        return nil
    }

    private var isHidden: Bool { snapshot?.amountsHidden == true }

    nonisolated static func today(_ snapshot: SystemSurfaceSnapshot, now: Date = Date()) -> FinancialDate? {
        SystemSurfaceDisplay.financialDay(now, timeZone: TimeZone(identifier: snapshot.timeZoneID) ?? .current)
    }

    @ViewBuilder var body: some View {
        if case .locked = snapshot?.state {
            Label {
                Text(verbatim: text("Locked"))
            } icon: {
                Image(systemName: "lock.fill")
            }
            .font(SystemSurfaceFigure.text(.body, weight: .medium))
            Text(verbatim: text("Open to unlock")).font(SystemSurfaceFigure.text(.footnote)).foregroundStyle(.secondary)
        } else if case .due(let title, let answer) = kind, content != nil {
            dueView(answer, title: title)
        } else if let content, let hero = hero(content) {
            if let count = hero.count {
                Text(verbatim: count).font(SystemSurfaceFigure.font(face: "Allo-Bold", size: 34)).lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else if !isHidden, hero.amount == nil {
                Text(verbatim: text("Not available")).font(SystemSurfaceFigure.text(.body, weight: .medium))
            } else {
                SystemSurfaceFigure(
                    isHidden ? nil : hero.amount, currencyCode: content.reportingCurrency, text: text,
                    precision: .exact, size: 34)
            }
            Text(verbatim: isHidden ? text("Amounts are hidden") : hero.caption)
                .font(SystemSurfaceFigure.text(.footnote))
                .foregroundStyle(.secondary)
        } else if let content, let sentence = sentence(content) {
            sentenceView(sentence)
        } else {
            Text(verbatim: text("No data yet")).font(SystemSurfaceFigure.text(.body, weight: .medium))
            Text(verbatim: text("Open Veyrandi to update")).font(SystemSurfaceFigure.text(.footnote)).foregroundStyle(
                .secondary)
        }
    }

    var label: String {
        if case .locked = snapshot?.state { return text("locked") }
        guard let content else { return text("No data yet") }
        if case .due(let title, let answer) = kind {
            return dueLabel(answer, title: title)
        }
        if let hero = hero(content) { return isHidden ? hero.hiddenSaid : hero.said }
        guard let sentence = sentence(content) else { return text("No data yet") }
        if isHidden { return text("\(sentence.category ?? text("Expense")) this month, amounts hidden") }
        if sentence.nothing, let category = sentence.category {
            return text("You spent nothing on \(category) this month")
        }
        let value = sentence.amount.map { text.spoken($0) } ?? text("not available")
        if sentence.refundsExceed {
            return sentence.category.map { text("Refunds exceeded spending on \($0) this month by \(value)") }
                ?? text("Refunds exceeded spending this month by \(value)")
        }
        return sentence.category.map { text("You spent \(value) on \($0) this month") }
            ?? text("You spent \(value) this month")
    }

    private func hero(_ content: SystemSurfaceContent) -> Hero? {
        switch kind {
        case .budgetRemaining: budgetHero(content)
        case .subscriptionCount: subscriptionHero(content)
        case .categorySpending, .due: nil
        }
    }

    private func budgetHero(_ content: SystemSurfaceContent) -> Hero? {
        guard let snapshot, let budget = content.budget,
            let elapsed = FinancialDateRange(
                checkedStart: budget.period.start, end: min(snapshot.day, budget.period.end))
        else { return nil }
        let today = Self.today(snapshot) ?? snapshot.day
        let daysPhrase = text("\(SystemSurfaceDisplay.daysLeft(in: budget.period, on: today)) days left")
        let range = text.range(elapsed)
        let value = budget.remaining.map { text.spoken($0) } ?? text("not available")
        let caption = text.facts([text("Remaining"), range, daysPhrase])
        return Hero(
            amount: budget.remaining, count: nil, caption: caption,
            said: text("\(value), Remaining, \(range), \(daysPhrase)"), hiddenSaid: text("\(caption), amounts hidden"))
    }

    private func subscriptionHero(_ content: SystemSurfaceContent) -> Hero? {
        guard let day = snapshot?.day else { return nil }
        let countPhrase = text("\(content.subscriptions.activeCount) subscriptions")
        let month = text.monthYear(day)
        let monthly = content.subscriptions.monthlyCost
        let caption =
            monthly.map { text.facts([text("\(text.money($0, precision: .exact)) a month"), month]) } ?? month
        let said =
            monthly.map { text("\(countPhrase), \(text.spoken($0)) a month, \(month)") }
            ?? text("\(countPhrase), \(month)")
        return Hero(
            amount: nil, count: countPhrase, caption: caption, said: said,
            hiddenSaid: text("\(countPhrase), \(month), amounts hidden"))
    }

    private func sentence(_ content: SystemSurfaceContent) -> Sentence? {
        guard case .categorySpending(let id, let name) = kind, let flow = content.cashFlow else { return nil }
        let sentence: Sentence?
        if isHidden {
            sentence = Sentence(amount: nil, category: nil)
        } else if let category = flow.categories.first(where: { $0.categoryID == id }) {
            sentence = Sentence(amount: category.amount, category: category.name ?? name)
        } else {
            sentence = Sentence(amount: nil, category: name, nothing: true)
        }
        guard let sentence, let amount = sentence.amount, amount.money.isNegative else { return sentence }
        let excess = amount.money.negated()
        return Sentence(
            amount: SystemSurfaceAmount(excess, isEstimated: amount.isEstimated), category: sentence.category,
            refundsExceed: true)
    }

    @ViewBuilder private func sentenceView(_ sentence: Sentence) -> some View {
        let value = isHidden ? nil : sentence.amount.map { text.money($0, precision: .exact) }
        if sentence.nothing, let category = sentence.category {
            Text(verbatim: text("You spent nothing on \(category) this month."))
                .font(SystemSurfaceFigure.font(face: "Allo-SemiBold", size: 22))
        } else if let value {
            Text(sentenceText(value: value, category: sentence.category, refundsExceed: sentence.refundsExceed))
        } else {
            Text(verbatim: sentence.category ?? text("Expense"))
                .font(SystemSurfaceFigure.font(face: "Allo-SemiBold", size: 22))
            Text(verbatim: isHidden ? text("Amounts are hidden") : text("Not available"))
                .font(SystemSurfaceFigure.text(.footnote))
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private func dueView(_ answer: SystemSurfaceUpcoming.DueAnswer, title: String) -> some View {
        switch answer {
        case .payment(let item):
            Text(dueSentence(item))
            if isHidden {
                Text(verbatim: text("Amounts are hidden")).font(SystemSurfaceFigure.text(.footnote)).foregroundStyle(
                    .secondary)
            }
        case .needsUpdate:
            Text(verbatim: text("Open to view"))
        case .noneDue:
            Text(verbatim: text("Nothing named \(title) is due in the next 14 days.")).font(
                SystemSurfaceFigure.text(.body, weight: .medium))
        }
    }

    private func dueSentence(_ item: SystemSurfaceUpcoming.Item) -> AttributedString {
        let date = text.dayMonth(item.date)
        let value = isHidden ? nil : item.amount.map { text.money($0, precision: .exact) }
        let plain =
            switch (value, item.accountName) {
            case (let value?, let account?): text("\(item.title) of \(value) is due on \(date) from \(account).")
            case (let value?, nil): text("\(item.title) of \(value) is due on \(date).")
            case (nil, let account?): text("\(item.title) is due on \(date) from \(account).")
            case (nil, nil): text("\(item.title) is due on \(date).")
            }
        var sentence = AttributedString(plain)
        sentence.font = SystemSurfaceFigure.font(face: "Allo-SemiBold", size: 22)
        if let range = sentence.range(of: date) {
            sentence[range].font = SystemSurfaceFigure.font(face: "Allo-Medium", size: 19)
            sentence[range].backgroundColor = SystemSurfaceColor.tint(snapshot?.palette ?? .slate).opacity(0.15)
        }
        return sentence
    }

    private func dueLabel(_ answer: SystemSurfaceUpcoming.DueAnswer, title: String) -> String {
        let item: SystemSurfaceUpcoming.Item
        switch answer {
        case .payment(let value): item = value
        case .needsUpdate: return text("Open to view")
        case .noneDue: return text("Nothing named \(title) is due in the next 14 days.")
        }
        let date = text.dayMonth(item.date)
        guard !isHidden, let amount = item.amount else {
            return text("\(item.title) is due on \(date)") + (isHidden ? ", " + text("amounts hidden") : "")
        }
        return text("\(item.title) of \(text.spoken(amount)) is due on \(date)")
    }

}

extension SystemSurfaceSnippetAnswer {
    private func sentenceText(value: String, category: String?, refundsExceed: Bool) -> AttributedString {
        let plain =
            refundsExceed
            ? category.map { text("Refunds exceeded spending on \($0) this month by \(value).") }
                ?? text("Refunds exceeded spending this month by \(value).")
            : category.map { text("You spent \(value) on \($0) this month.") }
                ?? text("You spent \(value) this month.")
        var sentence = AttributedString(plain)
        sentence.font = SystemSurfaceFigure.font(face: "Allo-SemiBold", size: 22)
        if let category, let range = sentence.range(of: category) {
            sentence[range].font = SystemSurfaceFigure.font(face: "Allo-Medium", size: 19)
            sentence[range].backgroundColor = SystemSurfaceColor.tint(snapshot?.palette ?? .slate).opacity(0.15)
        }
        return sentence
    }
}
