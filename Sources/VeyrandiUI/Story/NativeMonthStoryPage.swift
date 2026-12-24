#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeMonthStoryPage: View {
        let year: Int
        let month: Int
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var story: NativeMonthStory?
        @State private var life: NativeMonthStoryLife?
        @State private var failed = false

        private var storyMonth: NativeStoryMonth? { NativeStoryMonth.ifValid(year: year, month: month) }
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        private var input: NativeMonthReportInput? {
            guard let storyMonth else { return nil }
            return .make(
                ledger: ledger, currency: currencySession?.value, reference: referenceDate, month: storyMonth,
                wholeMonth: false)
        }

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if let storyMonth, let today {
                        NativeStoryCover(month: storyMonth, today: today)
                        content(today: today)
                    }
                }
                .padding(16)
            }
            .accessibilityIdentifier("native.story.page")
            .lumenPage()
            .navigationTitle(title).toolbarTitleDisplayMode(.inline)
            .task(id: input) { await load() }
        }

        private var title: Text {
            guard let date = storyMonth?.displayDate(in: .current) else { return Text.shell("Month story") }
            return Text(date, format: .dateTime.month(.wide))
        }

        @ViewBuilder private func content(today: FinancialDate) -> some View {
            if hidden {
                NativeStoryLine(key: "This story shows amounts. Amounts are hidden.")
            } else if let story {
                if !story.hasRecords {
                    NativeStoryLine(key: "There are no records in this month.")
                } else if !story.isComplete {
                    NativeStoryLine(key: "Incomplete. A rate is missing, so the figures are not final.")
                } else {
                    NativeStoryBody(story: story, life: life)
                }
            } else if failed {
                NativeStoryLine(key: "The report could not be calculated. Check its source and period.")
            } else if input == nil {
                NativeStoryLine(key: "Choose a reporting currency and a valid report period.")
            } else {
                LumenWaitBlock()
            }
        }

        private func load() async {
            failed = false; story = nil; life = nil
            guard let input else { return }
            let report = await input.report()
            guard !Task.isCancelled else { return }
            if let report, let built = NativeMonthStoryCalculation.makeIfAvailable(report: report, today: input.today) {
                let parts = await offMainActor { NativeLifeTimeReportParts(report: report) }
                guard !Task.isCancelled else { return }
                let hours = figures.measureLife { NativeMonthStoryHours(story: built, parts: parts, basis: $0) }
                story = built
                let converted = parts.parts.contains { $0.kind != .income && $0.currency != input.currency }
                let income = parts.parts.contains { $0.kind == .income && $0.currency != input.currency }
                life = .init(parts: parts, estimated: converted, incomeEstimated: income, hours: hours)
            } else {
                failed = true
            }
        }
    }

    struct NativeStoryLine: View {
        let key: LocalizedStringKey
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .title2) private var scale: CGFloat = 1

        var body: some View {
            Text.shell(key).tracking(VeyrandiTypography.tracking(.summary, scale: scale, locale: locale))
                .font(VeyrandiTypography.font(.summary)).foregroundStyle(Lumen.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private struct NativeStoryCover: View {
        let month: NativeStoryMonth
        let today: FinancialDate
        @ScaledMetric(relativeTo: .largeTitle) private var glyph: CGFloat = 64

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "calendar").font(.system(size: glyph)).foregroundStyle(.primary)
                    .accessibilityHidden(true)
                if let date = month.displayDate(in: .current) {
                    Text(date, format: .dateTime.month(.wide).year()).font(Font.allo(.largeTitle, weight: .medium))
                        .accessibilityAddTraits(.isHeader)
                }
                caption.font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
            }
            .frame(maxWidth: .infinity, minHeight: 188, alignment: .leading)
            .lumenCard(padding: 16)
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private var caption: some View {
            if month.isCompleteIfAvailable(today: today) {
                Text.shell("The month is complete.")
            } else if let date = NativeFinancialDay.display(today) {
                Text(
                    "Incomplete month, through \(Text(date, format: .dateTime.day().month(.wide))).",
                    bundle: Bundle.veyrandiUI)
            }
        }
    }
#endif
