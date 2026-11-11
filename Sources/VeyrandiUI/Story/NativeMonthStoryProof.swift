#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The part of `value` in `whole` for drawing only. The exact values stay in the source rows.
    private func drawingRatio(_ value: ExactRational, of whole: ExactRational) -> Double {
        guard whole.isPositive, !value.isNegative, let share = try? value.divided(by: whole),
            let top = Double(share.canonicalNumerator), let bottom = Double(share.canonicalDenominator), bottom > 0
        else { return 0 }
        return min(1, top / bottom)
    }

    /// The days of the month that the records cover, as a track from the first to the last day.
    struct NativeStoryCoverageTrack: View {
        let covered: Int
        let total: Int

        var body: some View {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(uiColor: .tertiarySystemFill))
                    Capsule().fill(Color.primary)
                        .frame(width: max(10, proxy.size.width * Double(covered) / Double(max(total, 1))))
                }
            }
            .frame(height: 10)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("\(covered) of \(total) days covered"))
        }
    }

    /// Two capsule tracks: income and spending, drawn against the larger of the two.
    struct NativeStoryFlowTracks: View {
        let story: NativeMonthStory
        @Environment(\.locale) private var locale

        private var whole: ExactRational {
            let order = try? story.income.value.compared(to: story.spending.value)
            return order == .orderedAscending ? story.spending.value : story.income.value
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                track("Income", drawingRatio(story.income.value, of: whole))
                track("Spending", drawingRatio(story.spending.value, of: whole))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Income and spending"))
            .accessibilityValue(Text(verbatim: value))
        }

        private var value: String {
            let localizer = Localizer(locale: locale)
            let income = OverviewPresentation.money(story.income).map { localizer.money($0) } ?? ""
            let spending = OverviewPresentation.money(story.spending).map { localizer.money($0) } ?? ""
            let bundle = VeyrandiTypography.localizationBundle
            let incomeTitle = String(localized: "Income", bundle: bundle, locale: locale)
            let spendingTitle = String(localized: "Spending", bundle: bundle, locale: locale)
            return "\(incomeTitle) \(income), \(spendingTitle) \(spending)"
        }

        private func track(_ title: LocalizedStringKey, _ ratio: Double) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell(title).font(.footnote).foregroundStyle(.secondary)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(uiColor: .tertiarySystemFill))
                        Capsule().fill(Color.primary).frame(width: max(10, proxy.size.width * ratio))
                    }
                }
                .frame(height: 10)
            }
        }
    }

    /// The category share strip: one segment for each category, in the category colors.
    struct NativeStoryShareStrip: View {
        let categories: [NativeOverviewCategory]
        let locale: Locale

        var body: some View {
            GeometryReader { proxy in
                HStack(spacing: 2) {
                    ForEach(Array(categories.enumerated()), id: \.offset) { _, category in
                        let ratio = category.share.map { drawingRatio($0, of: .one) } ?? 0
                        Capsule().fill(OverviewColors.category(category))
                            .frame(width: max(6, proxy.size.width * ratio))
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(height: 16)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Largest categories"))
            .accessibilityValue(Text(verbatim: value))
        }

        private var value: String {
            categories.compactMap { category in
                guard let percent = category.compactPercent?.canonicalString else { return nil }
                return "\(category.name ?? Localizer(locale: locale)("Uncategorized")) \(percent)%"
            }
            .joined(separator: ", ")
        }
    }

    /// Week columns on tracks: seven-day blocks counted from the first day of the month.
    struct NativeStoryWeekColumns: View {
        let weeks: [NativeMonthStory.Week]
        let locale: Locale

        private var largest: ExactRational {
            weeks.reduce(ExactRational.zero) { best, week in
                (try? week.spending.value.compared(to: best)) == .orderedDescending ? week.spending.value : best
            }
        }

        var body: some View {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(weeks, id: \.firstDay) { week in
                    VStack(spacing: 4) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 6).fill(Color(uiColor: .tertiarySystemFill))
                            RoundedRectangle(cornerRadius: 6).fill(Color.primary)
                                .frame(height: 56 * drawingRatio(week.spending.value, of: largest))
                        }
                        .frame(width: 16, height: 56)
                        Text(verbatim: String(week.firstDay)).font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Spending by week"))
            .accessibilityValue(Text(verbatim: value))
        }

        private var value: String {
            let localizer = Localizer(locale: locale)
            return weeks.filter(\.covered).map { week in
                let amount = OverviewPresentation.money(week.spending).map { localizer.money($0) } ?? ""
                return "\(week.firstDay)–\(week.lastDay): \(amount)"
            }
            .joined(separator: ", ")
        }
    }
#endif
