import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore

/// The read-only Siri and Shortcuts snippet. It draws one answer from the snapshot: a hero with a caption, or one
/// sentence with a category chip. It has no button; the whole snippet opens the app.
struct SystemSurfaceSnippetView: View {
    enum Kind: Hashable, Sendable {
        case budgetRemaining
        /// Nil asks for the expense of the month in all categories.
        case categorySpending(categoryID: UUID?)
        case subscriptionCount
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
                Text(verbatim: "Veyrandi").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            }
            answer.body
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: 340, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: text("Veyrandi. \(answer.label)")))
    }
}

/// The answer of a snippet for one snapshot state.
@MainActor
struct SystemSurfaceSnippetAnswer {
    let snapshot: SystemSurfaceSnapshot?
    let kind: SystemSurfaceSnippetView.Kind
    let text: SystemSurfaceText

    /// A hero answer: a figure or a count, a caption, and the spoken text.
    private struct Hero {
        let amount: SystemSurfaceAmount?
        /// A count in place of an amount. A count stays in hidden mode.
        let count: String?
        let caption: String
        let said: String
        let hiddenSaid: String
    }

    /// A sentence answer with its category chip.
    private struct Sentence {
        let amount: SystemSurfaceAmount?
        let category: String?
        /// True when refunds are larger than spending; `amount` then holds the excess as a positive value.
        var refundsExceed = false
    }

    private var content: SystemSurfaceContent? {
        if case .ready(let content) = snapshot?.state { return content }
        return nil
    }

    private var isHidden: Bool { snapshot?.amountsHidden == true }

    @ViewBuilder var body: some View {
        if case .locked = snapshot?.state {
            Label {
                Text(verbatim: text("Locked"))
            } icon: {
                Image(systemName: "lock.fill")
            }
            .font(.title2.weight(.semibold))
            Text(verbatim: text("Open to unlock")).font(.footnote).foregroundStyle(.secondary)
        } else if let content, let hero = hero(content) {
            if let count = hero.count {
                Text(verbatim: count).font(SystemSurfaceFigure.font(face: "Geist-Bold", size: 34)).lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else if !isHidden, hero.amount == nil {
                Text(verbatim: text("Not available")).font(.title2.weight(.semibold))
            } else {
                SystemSurfaceFigure(
                    isHidden ? nil : hero.amount, currencyCode: content.reportingCurrency, text: text,
                    precision: .exact, size: 34)
            }
            Text(verbatim: isHidden ? text("Amounts are hidden") : hero.caption)
                .font(.footnote)
                .foregroundStyle(.secondary)
        } else if let content, let sentence = sentence(content) {
            sentenceView(sentence)
        } else {
            Text(verbatim: text("No data yet")).font(.title3.weight(.semibold))
            Text(verbatim: text("Open Veyrandi to update")).font(.footnote).foregroundStyle(.secondary)
        }
    }

    var label: String {
        if case .locked = snapshot?.state { return text("locked") }
        guard let content else { return text("No data yet") }
        if let hero = hero(content) { return isHidden ? hero.hiddenSaid : hero.said }
        guard let sentence = sentence(content) else { return text("No data yet") }
        if isHidden { return text("\(sentence.category ?? text("Expense")) this month, amounts hidden") }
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
        case .categorySpending: nil
        }
    }

    private func budgetHero(_ content: SystemSurfaceContent) -> Hero? {
        guard let budget = content.budget, let day = snapshot?.day,
            let elapsed = try? FinancialDateRange(start: budget.period.start, end: min(day, budget.period.end))
        else { return nil }
        let daysPhrase = text("\(SystemSurfaceDisplay.daysLeft(in: budget.period, on: day)) days left")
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
        guard case .categorySpending(let id) = kind, let flow = content.cashFlow else { return nil }
        let sentence: Sentence?
        if isHidden {
            // A hidden snapshot has no category rows, and the answer does not say which ones have spending.
            sentence = Sentence(amount: nil, category: nil)
        } else if let id {
            let category = flow.categories.first { $0.categoryID == id }
            sentence = category.map { Sentence(amount: $0.amount, category: $0.name ?? text("Uncategorized")) }
        } else {
            sentence = Sentence(amount: flow.expense, category: nil)
        }
        // Net spending is negative when refunds are larger than spending; say that instead of "spent −€20".
        guard let sentence, let amount = sentence.amount, amount.money.isNegative,
            let excess = try? amount.money.negated()
        else { return sentence }
        return Sentence(
            amount: SystemSurfaceAmount(excess, isEstimated: amount.isEstimated), category: sentence.category,
            refundsExceed: true)
    }

    @ViewBuilder private func sentenceView(_ sentence: Sentence) -> some View {
        let value = isHidden ? nil : sentence.amount.map { text.money($0, precision: .exact) }
        if let value {
            Text(sentenceText(value: value, category: sentence.category, refundsExceed: sentence.refundsExceed))
        } else {
            Text(verbatim: sentence.category ?? text("Expense"))
                .font(SystemSurfaceFigure.font(face: "Geist-SemiBold", size: 22))
            Text(verbatim: isHidden ? text("Amounts are hidden") : text("Not available"))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    /// The sentence at Title 2 in Geist, with the category as a decorative chip on a light tint fill.
    private func sentenceText(value: String, category: String?, refundsExceed: Bool) -> AttributedString {
        let plain =
            refundsExceed
            ? category.map { text("Refunds exceeded spending on \($0) this month by \(value).") }
                ?? text("Refunds exceeded spending this month by \(value).")
            : category.map { text("You spent \(value) on \($0) this month.") }
                ?? text("You spent \(value) this month.")
        var sentence = AttributedString(plain)
        sentence.font = SystemSurfaceFigure.font(face: "Geist-SemiBold", size: 22)
        if let category, let range = sentence.range(of: category) {
            sentence[range].font = SystemSurfaceFigure.font(face: "Geist-Medium", size: 19)
            sentence[range].backgroundColor = SystemSurfaceColor.tint(snapshot?.palette ?? .slate).opacity(0.15)
        }
        return sentence
    }
}
