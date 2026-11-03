#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The spending explanation of one validated run. Every amount and sentence comes from the finance core; the
    /// model only chose which categories are drivers and offsets. All categories shows the full report.
    struct NativeSpendingExplanation: View {
        let spending: NativeSpendingFacts
        let selection: NativeAnalysisSelection
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            Text(verbatim: periods).font(.footnote).foregroundStyle(.secondary)
                .accessibilityIdentifier("native.analysis.spending.periods")
            Text(verbatim: summary).accessibilityIdentifier("native.analysis.spending.summary")
            if !spending.complete {
                Text.shell("Some amounts are missing or rounded, so the totals are approximate.")
                    .font(.footnote)
            }
            block(.drivers, title: "Up the most")
            block(.offsets, title: "Down the most")
            if selection.blocks.isEmpty { Text.shell("No category changed against the previous period.") }
            DisclosureGroup {
                ForEach(spending.categories, id: \.id) { NativeSpendingCategoryRow(fact: $0) }
            } label: {
                Text.shell("All categories (\(spending.categories.count))")
            }
            .accessibilityIdentifier("native.analysis.spending.all")
        }

        @ViewBuilder private func block(_ section: NativeAnalysisSection, title: LocalizedStringKey) -> some View {
            if let block = selection.blocks.first(where: { $0.section == section }) {
                Text.shell(title).font(.subheadline.weight(.semibold))
                ForEach(block.factIDs, id: \.self) { id in
                    if let fact = spending.categories.first(where: { $0.id == id }) {
                        NativeSpendingCategoryRow(fact: fact)
                    }
                }
            }
        }

        private var text: Localizer { Localizer(locale: locale) }

        private var periods: String {
            let style = Date.FormatStyle.dateTime.day().month(.abbreviated).locale(locale)
            func range(_ value: FinancialDateRange) -> String {
                guard let start = NativeFinancialDay.display(value.start),
                    let end = NativeFinancialDay.display(value.end)
                else { return "" }
                return start.formatted(style) + " – " + end.formatted(style)
            }
            return text("\(range(spending.window.current)) compared with \(range(spending.window.previous))")
        }

        private var summary: String {
            guard let current = try? spending.current, let previous = try? spending.previous,
                let change = try? spending.change
            else { return "" }
            if hidden { return text("Spending of this period. Amounts are hidden.") }
            let now = text.money(current), before = text.money(previous)
            if change.isPositive {
                return text("Spending is \(now), up \(text.money(change)) from \(before).")
            }
            if change.isNegative, let drop = try? change.negated() {
                return text("Spending is \(now), down \(text.money(drop)) from \(before).")
            }
            return text("Spending is \(now), the same as before.")
        }
    }

    /// One category: its spending now, the change, and how many records it has.
    struct NativeSpendingCategoryRow: View {
        let fact: NativeSpendingCategoryFact
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    if fact.name.isEmpty {
                        Text.shell("No category")
                    } else {
                        Text(verbatim: fact.name)
                    }
                    Text.shell("\(fact.events.count) records").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    if hidden {
                        Text.shell("Amount hidden")
                    } else {
                        Text(verbatim: Localizer(locale: locale).money(fact.current))
                        Text(verbatim: change).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .monospacedDigit()
            }
            .accessibilityElement(children: .combine)
        }

        private var change: String {
            guard let value = try? fact.change else { return "" }
            let money = Localizer(locale: locale).money(value)
            return value.isPositive ? "+" + money : money
        }
    }

    /// The consent names what the question reads: account facts, and for spending also activity by category.
    struct NativeAnalysisConsentLabel: View {
        let question: NativeAnalysisQuestion
        var body: some View {
            if question == .spending {
                Text.shell("I approve this account and spending context.")
            } else {
                Text.shell("I approve this account-only context.")
            }
        }
    }

    struct NativeAnalysisConsentFooter: View {
        let question: NativeAnalysisQuestion
        var body: some View {
            if question == .spending {
                Text.shell(LocalizedStringKey(Self.spending))
            } else {
                Text.shell(
                    "Selected accounts and date only. Notes, attachments, locations and other spaces are excluded.")
            }
        }

        private static let spending =
            "Selected accounts, their spending by category this month and last month, and the date. "
            + "Notes, attachments, locations and other spaces are excluded."
    }

    struct NativeAnalysisSpendingNote: View {
        private static let text =
            "The request also uses spending by category of these accounts. The model gets no names or amounts."
        var body: some View { Text.shell(LocalizedStringKey(Self.text)).font(.footnote) }
    }
#endif
