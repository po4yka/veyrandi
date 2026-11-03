#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The spending explanation of one validated run. Every amount and sentence comes from the finance core; the
    /// model only chose which categories are drivers and offsets. All categories shows the full report.
    struct NativeSpendingExplanation: View {
        let spending: NativeSpendingFacts
        let selection: NativeAnalysisSelection
        /// The selected accounts have another currency than the totals, so their amounts were converted.
        var converted = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            Text(verbatim: periods).font(.footnote).foregroundStyle(.secondary)
                .accessibilityIdentifier("native.analysis.spending.periods")
            Text(verbatim: summary).accessibilityIdentifier("native.analysis.spending.summary")
            if converted {
                Text.shell("Converted to \(spending.currency.code) at the exchange rates of the review.")
                    .font(.footnote).accessibilityIdentifier("native.analysis.spending.converted")
            }
            if !spending.complete {
                Text.shell("Some amounts are missing or rounded, so the totals are approximate.")
                    .font(.footnote)
            }
            block(.drivers, title: "Up the most")
            block(.offsets, title: "Down the most")
            if selection.blocks.isEmpty { Text.shell("No category changed against the previous period.") }
            DisclosureGroup {
                ForEach(spending.categories, id: \.id) { NativeSpendingCategoryRecords(fact: $0, place: "all") }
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
                        NativeSpendingCategoryRecords(fact: fact, place: section.rawValue)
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

    /// A category that opens its records. Each record opens its record page; a record removed after the review is
    /// not listed.
    struct NativeSpendingCategoryRecords: View {
        let fact: NativeSpendingCategoryFact
        /// Where the row is, so a category in a section and in All categories has distinct identifiers.
        let place: String
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell

        var body: some View {
            DisclosureGroup {
                let book = ledger.book
                let events = fact.events.compactMap { reference in
                    book?.events.first { $0.id == reference.id && $0.metadata.state.isActive }
                }
                ForEach(events, id: \.id) { event in
                    Button {
                        shell.open(
                            .transactionEvent(
                                root: shell.selection, spaceID: event.metadata.spaceID.rawValue,
                                eventID: event.id.rawValue))
                    } label: {
                        NativeTransactionRow(event: event).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(
                        "native.analysis.spending.record.\(place).\(event.id.rawValue.uuidString)")
                }
                if book != nil, events.count < fact.events.count {
                    Text.shell("Some records changed after this request.").font(.footnote)
                }
            } label: {
                NativeSpendingCategoryRow(fact: fact)
            }
            .accessibilityIdentifier("native.analysis.spending.category.\(place).\(fact.id)")
        }
    }

    /// The period of the spending question. A chosen start day runs through the cutoff.
    enum NativeSpendingPeriodChoice: String, CaseIterable, Hashable {
        case month, week, thirtyDays, since

        var title: LocalizedStringKey {
            switch self {
            case .month: "This month"
            case .week: "Last 7 days"
            case .thirtyDays: "Last 30 days"
            case .since: "From a chosen day"
            }
        }

        func period(start: Date) -> NativeSpendingRequest.Period? {
            switch self {
            case .month: .month
            case .week: .days(7)
            case .thirtyDays: .days(30)
            case .since: NativeAnalysisConsent.day(start).map { .since($0) }
            }
        }
    }

    struct NativeSpendingPeriodPicker: View {
        /// The start days that give a period of at most `NativeSpendingRequest.longestPeriod` days.
        static func range(_ cutoff: Date) -> ClosedRange<Date> {
            guard let day = NativeAnalysisConsent.day(cutoff),
                let first = try? NativeSpendingRequest.earliestStart(cutoff: day),
                let start = NativeFinancialDay.display(first), start <= cutoff
            else { return cutoff...cutoff }
            return start...cutoff
        }

        /// A start day inside the allowed range of the cutoff.
        static func clamped(_ start: Date, cutoff: Date) -> Date {
            let range = range(cutoff)
            return min(max(start, range.lowerBound), range.upperBound)
        }

        @Binding var choice: NativeSpendingPeriodChoice
        @Binding var start: Date
        let cutoff: Date

        var body: some View {
            Picker(selection: $choice) {
                ForEach(NativeSpendingPeriodChoice.allCases, id: \.self) { Text.shell($0.title).tag($0) }
            } label: {
                Text.shell("Period")
            }
            .accessibilityIdentifier("native.analysis.spending.period")
            if choice == .since {
                DatePicker(selection: $start, in: Self.range(cutoff), displayedComponents: .date) {
                    Text.shell("Start day")
                }
                .accessibilityIdentifier("native.analysis.spending.start")
            }
        }
    }

    /// What else the review uses, and on a cloud route the dated estimate of the request.
    struct NativeAnalysisPreparedNotes: View {
        let prepared: NativeAnalysisPrepared
        let pricing: NativeAIPricing?

        var body: some View {
            if prepared.spending != nil { NativeAnalysisSpendingNote() }
            if prepared.model.provider != nil {
                // The prompt bytes bound the input; the estimate adds the instructions and the schema.
                NativeAIEstimateText(pricing: pricing, inputBytes: (try? prepared.modelInput.prompt().count) ?? 0)
            }
        }
    }
#endif
