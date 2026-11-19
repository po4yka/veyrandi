#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The paragraphs of a story with records. Each amount has a source row.
    struct NativeStoryBody: View {
        let story: NativeMonthStory
        @Environment(\.locale) private var locale
        @Environment(\.nativeAnalytics) private var analytics
        @Environment(ShellState.self) private var shell: ShellState?

        private var localizer: Localizer { Localizer(locale: locale) }

        private func span(_ quantity: ExactQuantity) -> Text {
            guard let money = OverviewPresentation.money(quantity) else { return Text.shell("Unavailable") }
            return Text(verbatim: localizer.money(money)).foregroundStyle(.primary).monospacedDigit()
        }

        var body: some View {
            flow
            if let top = story.topCategory, let percent = top.compactPercent.flatMap({ Int($0.canonicalString) }) {
                category(top, percent: percent)
            }
            if let week = story.busiestWeek { busiest(week) }
            if story.daysLeft > 0 { coverage }
            sources
        }

        /// A month in progress: the days left and the share of the month that the records cover.
        private var coverage: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text.shell("\(story.daysLeft) days left, so the month is incomplete.")
                    .modifier(NativeStoryParagraph())
                NativeStoryCoverageTrack(covered: story.coveredDays, total: story.monthDays)
            }
        }

        /// The rows that open the records and the report behind the paragraphs.
        private var sources: some View {
            VStack(spacing: 0) {
                LabeledContent {
                    Text.shell("\(story.coveredDays) of \(story.monthDays) days").monospacedDigit()
                } label: {
                    Text.shell("Days covered")
                }
                .padding(.vertical, 8)
                .accessibilityIdentifier("native.story.daysCovered")
                if let week = story.busiestWeek {
                    Divider()
                    // The records of the story week. An Analytics period route reads the Analytics scope, whose
                    // weeks are calendar weeks of another period.
                    NavigationLink {
                        NativeOverviewSourceRecords(eventIDs: week.records, title: "Operations")
                    } label: {
                        LabeledContent {
                            span(week.spending)
                        } label: {
                            Text.shell("Week with the most expense")
                        }
                        .padding(.vertical, 8)
                    }
                    .accessibilityIdentifier("native.story.busiestWeek")
                }
                Divider()
                // Cash flow reads the Analytics scope, so the scope moves to the story month before the page opens.
                // The change is in the action of the control: a gesture does not run for a VoiceOver or keyboard
                // activation.
                Button {
                    analytics?.range = .month
                    analytics?.anchor = story.period.start
                    shell?.open(.analytics(.cashFlow))
                } label: {
                    Text.shell("Cash flow").frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.story.cashFlow")
            }
            .foregroundStyle(.primary)
        }

        private var flow: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text(
                    "You earned \(span(story.income)) and spent \(span(story.spending)).",
                    bundle: VeyrandiTypography.localizationBundle
                )
                .modifier(NativeStoryParagraph())
                NativeStoryFlowTracks(story: story)
                NativeStorySourceRow(title: Text.shell("Income"), count: story.incomeRecords, amount: story.income)
                NativeStorySourceRow(
                    title: Text.shell("Spending"), count: story.spendingRecords, amount: story.spending)
            }
        }

        private func category(_ top: NativeOverviewCategory, percent: Int) -> some View {
            let kind: SummaryChip.Kind =
                top.categoryID.map { .category($0, color: OverviewColors.category(top)) } ?? .uncategorized
            let chip = SummaryChip(
                kind: kind, name: top.name ?? localizer("Uncategorized"), glyph: top.icon?.rawValue)
            return VStack(alignment: .leading, spacing: 12) {
                SummarySentence(chip: chip, trailing: ".", size: .lead) { chipText in
                    let share = Text(verbatim: "\(percent)%").foregroundStyle(.primary)
                    return Text(
                        "\(share) of the spending went to \(chipText) \(span(top.amount)).",
                        bundle: VeyrandiTypography.localizationBundle)
                }
                NativeStoryShareStrip(categories: Array(story.categories.prefix(5)), locale: locale)
                NativeStorySourceRow(
                    title: Text(verbatim: top.name ?? localizer("Uncategorized")),
                    count: top.eventIDs.count, amount: top.amount)
            }
        }

        private func busiest(_ week: NativeMonthStory.Week) -> some View {
            VStack(alignment: .leading, spacing: 12) {
                Text(
                    "The busiest week was days \(week.firstDay) to \(week.lastDay), with \(span(week.spending)).",
                    bundle: VeyrandiTypography.localizationBundle
                )
                .modifier(NativeStoryParagraph())
                NativeStoryWeekColumns(weeks: story.weeks, locale: locale)
                NativeStoryWeekSources(weeks: story.weeks)
            }
        }
    }

    private struct NativeStoryParagraph: ViewModifier {
        @ScaledMetric(relativeTo: .title2) private var scale: CGFloat = 1

        func body(content: Content) -> some View {
            content.tracking(VeyrandiTypography.tracking(.summary, scale: scale))
                .font(VeyrandiTypography.font(.summary)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// A source row: the record count and the total that back one amount of a paragraph.
    struct NativeStorySourceRow: View {
        let title: Text
        let count: Int
        let amount: ExactQuantity

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    title
                    Text.shell("\(count) records").font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                OverviewAmount(money: OverviewPresentation.money(amount))
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// The source rows of the week amounts.
    private struct NativeStoryWeekSources: View {
        let weeks: [NativeMonthStory.Week]
        var body: some View {
            ForEach(weeks.filter(\.covered), id: \.firstDay) { week in
                HStack {
                    Text.shell("Days \(week.firstDay) to \(week.lastDay)")
                    Spacer()
                    OverviewAmount(money: OverviewPresentation.money(week.spending))
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
#endif
