#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWorkDaysPage: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var selection: WorkDays.Choice?

        var body: some View {
            LumenList {
                if let report = session.report {
                    Section {
                        Text(verbatim: caption(report))
                            .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                        NativeAnalyticsReportNotice(report: report)
                        if report.holdsImported { NativeImportedHistoryLine() }
                        content(report)
                    }
                } else if session.failed {
                    Text.shell("The report could not be calculated. Check its source and period.").lumenOpenRows()
                } else {
                    ProgressView()
                }
            }
            .accessibilityIdentifier("native.analytics.workDays")
            .navigationTitle(Text.shell("Work days")).toolbarTitleDisplayMode(.inline)
        }

        private func caption(_ report: NativeAnalyticsReport) -> String {
            guard let today = ledger.financialDay(referenceDate),
                let scope = session.scope(today: today, referenceDate: referenceDate, locale: locale)
            else { return OverviewPresentation.period(report.covered, locale: locale) }
            return NativeAnalyticsText.caption(
                status: scope.status(today: today), covered: report.covered, locale: locale)
        }

        @ViewBuilder private func content(_ report: NativeAnalyticsReport) -> some View {
            if hidden {
                Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
            } else if !figures.hasBasis {
                ThreadRateRow()
            } else if let work = WorkDays(report, figures.inTime) {
                NativeWorkDaysContent(work: work, report: report, selection: $selection)
            } else {
                Text.shell("Unavailable").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    private struct NativeWorkDaysContent: View {
        let work: WorkDays
        let report: NativeAnalyticsReport
        @Binding var selection: WorkDays.Choice?
        @Environment(\.locale) private var locale

        private var text: Localizer { Localizer(locale: locale) }
        private var chosen: Int? { selection.flatMap(work.choices.firstIndex) }

        var body: some View {
            VStack(alignment: .leading, spacing: 20) {
                readout
                if !work.choices.isEmpty { mark }
            }
            .padding(.vertical, 8)
            .listRowSeparator(.hidden)
            ForEach(Array(work.parts.enumerated()), id: \.element.category.selectionKey) { index, part in
                let key = part.category.selectionKey
                row(
                    part.category.displayName(locale), part.time, OverviewColors.category(part.category), .cost(key),
                    id: "part.\(index)")
                if selection == .cost(key) { records(part) }
            }
            if let difference = work.difference, work.thread.left > 0 {
                row(text("Earned, not spent"), difference.text, Lumen.income, .difference, id: "difference")
            }
        }

        private var readout: ThreadReadout {
            var readout = figure
            readout.cause = selection
            if chosen != nil || work.part(selection) != nil { readout.clear = { selection = nil } }
            return readout
        }

        private var figure: ThreadReadout {
            if selection == .difference, let difference = work.difference, chosen != nil {
                return ThreadReadout(
                    label: text("Earned, not spent"), figure: difference.text,
                    details: amount(work.differenceAmount, estimated: report.estimate.difference), tint: Lumen.income)
            }
            if let part = work.part(selection) {
                return ThreadReadout(
                    label: part.category.displayName(locale), figure: part.time,
                    details: amount(part.amount, estimated: part.category.isEstimated),
                    tint: OverviewColors.category(part.category))
            }
            if chosen != nil {
                return ThreadReadout(
                    label: text("Spent"), figure: work.spent.text,
                    details: amount(report.expense, estimated: report.estimate.expense))
            }
            let short = work.isDeficit ? work.difference?.phrase.mapped { text("Deficit: \($0)") } : nil
            return ThreadReadout(label: text("Spent"), figure: work.spent.text, details: summary, warning: short)
        }

        private var summary: [FigureWords] {
            guard let earned = work.earned else {
                let reason = text(
                    report.income?.value.isZero == true
                        ? "No income is recorded for this period" : "Earned: \(text("Unavailable"))")
                return [.init(shown: reason, spoken: reason)]
            }
            var lines = [earned.phrase.mapped { text("Earned: \($0)") }]
            if let day = work.thread.coveredDay {
                let number = day.formatted(.number.locale(locale))
                let words =
                    report.estimate.expense
                    ? FigureWords(shown: "\u{2248}\u{00A0}\(number)", spoken: text("life.about \(number)"))
                    : FigureWords(shown: number, spoken: number)
                lines.append(words.mapped { text("Costs covered: work day \($0)") })
            }
            return lines
        }

        private func amount(_ quantity: ExactQuantity?, estimated: Bool) -> [FigureWords] {
            OverviewPresentation.money(quantity).map {
                [
                    .init(
                        shown: NativeAnalyticsText.amount($0, estimated: estimated, locale: locale),
                        spoken: OverviewPresentation.spoken($0, estimated: estimated, locale: locale))
                ]
            } ?? []
        }

        private func records(_ part: WorkDays.Part) -> some View {
            let route: AnalyticsRoute =
                switch part.category.selectionKey {
                case .category(let id): .categoryRecords(categoryID: id.rawValue, filtered: false)
                case .uncategorized: .categoryRecords(categoryID: nil, filtered: false)
                case .other: .categories
                }
            return NavigationLink(value: ShellRoute.analytics(route)) {
                Text.shell(route == .categories ? "Categories" : "Transactions")
                    .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    .padding(.leading, ThreadRow.inset)
            }
            .accessibilityIdentifier("native.workDays.records")
        }

        private var mark: some View {
            let thread = work.thread
            let width = max(CGFloat(thread.passes) * WorkDaysMark.widestPass, 44)
            let costs = work.isSplit ? work.parts.map { OverviewColors.category($0.category) } : [nil]
            let choice = Binding {
                chosen
            } set: { index in
                selection = index.map { work.choices[$0] }
            }
            return VStack(alignment: .leading, spacing: 8) {
                ThreadMark(
                    drawing: WorkDaysMark(thread: thread, colors: costs, selected: chosen), height: WorkDaysMark.height
                )
                .threadScrub(choice) { thread.span(at: $0.x, height: 1 - $0.y) }
                .frame(maxWidth: width, alignment: .leading)
                if let line = work.line { ThreadLegend(text: line) }
            }
        }

        private func row(
            _ name: String, _ value: (shown: String, spoken: String), _ tint: Color, _ choice: WorkDays.Choice,
            id: String
        ) -> some View {
            let selected = selection == choice
            return ThreadRow(name: name, value: value, tint: tint, selected: selected) {
                selection = selected ? nil : choice
            }
            .listRowInsets(.vertical, 4)
            .accessibilityIdentifier("native.workDays.\(id)")
        }
    }
#endif
