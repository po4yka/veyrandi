#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWorkDaysPage: View {
        let session: NativeAnalyticsSession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var selection: WorkDays.Choice?

        private var text: Localizer { Localizer(locale: locale) }

        var body: some View {
            LumenList {
                if let report = session.report {
                    Section {
                        Text(verbatim: OverviewPresentation.period(report.covered, locale: locale))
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

        @ViewBuilder private func content(_ report: NativeAnalyticsReport) -> some View {
            if hidden {
                Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
            } else if !figures.hasBasis {
                ThreadRateRow()
            } else if let work = WorkDays(report, figures.inTime) {
                let chosen = selection.flatMap(work.choices.firstIndex)
                VStack(alignment: .leading, spacing: 20) {
                    readout(work, report, chosen)
                    if !work.thread.spans.isEmpty { mark(work, chosen) }
                }
                .padding(.vertical, 8)
                .listRowSeparator(.hidden)
                rows(work)
            } else {
                Text.shell("Unavailable").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func readout(_ work: WorkDays, _ report: NativeAnalyticsReport, _ chosen: Int?) -> some View {
            guard let chosen else {
                return ThreadReadout(label: text("Spent"), figure: work.spent.text, details: summary(work, report))
            }
            let days = work.thread.days(of: chosen)
            let span =
                days.count == 1
                ? text("Day \(days.lowerBound)") : text("Days \(days.lowerBound) to \(days.upperBound)")
            let place = FigureWords(shown: span, spoken: span)
            guard work.parts.indices.contains(chosen) else {
                return ThreadReadout(
                    label: text("Difference"), figure: work.difference?.text ?? work.spent.text,
                    details: [amount(report.difference, estimated: report.estimate.difference), place]
                        .compactMap(\.self), tint: Lumen.income)
            }
            let part = work.parts[chosen]
            return ThreadReadout(
                label: part.category?.displayName(locale) ?? text("Spent"), figure: part.time,
                details: [
                    amount(
                        part.category?.amount ?? report.expense,
                        estimated: part.category?.isEstimated ?? report.estimate.expense), place,
                ].compactMap(\.self), tint: color(part))
        }

        private func summary(_ work: WorkDays, _ report: NativeAnalyticsReport) -> [FigureWords] {
            guard let earned = work.earned else {
                let reason = text(
                    report.income?.value.isZero == true
                        ? "No income is recorded for this period" : "Earned: \(text("Unavailable"))")
                return [.init(shown: reason, spoken: reason)]
            }
            var lines = [words(earned.phrase) { text("Earned: \($0)") }]
            if work.isDeficit, let difference = work.difference {
                lines.append(words(difference.phrase) { text("Deficit: \($0)") })
            } else if let day = work.thread.firstOwnDay {
                let number = "\(day)"
                let estimated = report.estimate.expense
                lines.append(
                    words(
                        .init(
                            shown: estimated ? "\u{2248}\u{00A0}\(number)" : number,
                            spoken: estimated ? text("life.about \(number)") : number)
                    ) { text("From day \($0) you work for yourself") })
            }
            return lines
        }

        private func words(_ words: FigureWords, in sentence: (String) -> String) -> FigureWords {
            .init(shown: sentence(words.shown), spoken: sentence(words.spoken))
        }

        private func amount(_ quantity: ExactQuantity?, estimated: Bool) -> FigureWords? {
            OverviewPresentation.money(quantity).map {
                .init(
                    shown: NativeAnalyticsText.amount($0, estimated: estimated, locale: locale),
                    spoken: OverviewPresentation.spoken($0, estimated: estimated, locale: locale))
            }
        }

        private func color(_ part: WorkDays.Part) -> Color? {
            part.category.map { OverviewColors.category($0) }
        }

        private func mark(_ work: WorkDays, _ chosen: Int?) -> some View {
            let thread = work.thread
            let width = max(CGFloat(thread.passes) * WorkDaysMark.widestPass, 44)
            let longest = thread.left > 0 ? work.earned ?? work.spent : work.spent
            let end = ThreadAxisLabel(place: thread.passes < 5 ? 0 : 1, text: longest.shown)
            let choice = Binding {
                chosen
            } set: { index in
                selection = index.map { work.choices[$0] }
            }
            return VStack(alignment: .leading, spacing: 8) {
                ThreadMark(
                    drawing: WorkDaysMark(thread: thread, colors: work.parts.map(color), selected: chosen),
                    height: WorkDaysMark.height
                )
                .threadScrub(choice, holds: true) { thread.span(at: $0) }
                ThreadAxis(labels: end.place == 0 ? [end] : [.init(place: 0, text: "1"), end])
            }
            .frame(maxWidth: width, alignment: .leading)
        }

        @ViewBuilder private func rows(_ work: WorkDays) -> some View {
            ForEach(work.parts.indices.filter { work.parts[$0].category != nil }, id: \.self) { index in
                let part = work.parts[index]
                row(part.category?.displayName(locale) ?? "", part.time, color(part), work, index)
            }
            if let difference = work.difference, work.thread.left > 0 {
                let index = work.parts.count
                row(text("Difference"), difference.text, Lumen.income, work, index)
            }
        }

        private func row(
            _ name: String, _ value: (shown: String, spoken: String), _ tint: Color?, _ work: WorkDays, _ index: Int
        ) -> some View {
            let selected = selection == work.choices[index]
            return ThreadRow(name: name, value: value, tint: tint, selected: selected) {
                selection = selected ? nil : work.choices[index]
            } below: {
                EmptyView()
            }
            .accessibilityIdentifier("native.workDays.part.\(index)")
        }
    }
#endif
