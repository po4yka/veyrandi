#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private func drawingRatio(_ value: ExactRational, of whole: ExactRational) -> Double {
        guard whole.isPositive, !value.isNegative, let share = value.dividedIfAvailable(by: whole),
            let top = Double(share.canonicalNumerator), let bottom = Double(share.canonicalDenominator), bottom > 0
        else { return 0 }
        return min(1, top / bottom)
    }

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

    struct NativeStoryFlowTime {
        let income: ExactRational
        let spending: ExactRational
        let spoken: (income: String, spending: String)
    }

    struct NativeStoryFlowTracks: View {
        let story: NativeMonthStory
        var time: NativeStoryFlowTime?
        @Environment(\.locale) private var locale

        private var values: (income: ExactRational, spending: ExactRational) {
            time.map { ($0.income, $0.spending) } ?? (story.income.value, story.spending.value)
        }

        private var whole: ExactRational {
            values.income.comparedIfAvailable(to: values.spending) == .orderedAscending
                ? values.spending : values.income
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                track("Income", drawingRatio(values.income, of: whole))
                track("Spent", drawingRatio(values.spending, of: whole))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Income and spending"))
            .accessibilityValue(Text(verbatim: value))
        }

        private var value: String {
            let localizer = Localizer(locale: locale)
            let income =
                time?.spoken.income ?? OverviewPresentation.money(story.income).map { localizer.money($0) } ?? ""
            let spending =
                time?.spoken.spending ?? OverviewPresentation.money(story.spending).map { localizer.money($0) } ?? ""
            let bundle = Bundle.veyrandiUI
            let incomeTitle = String(localized: "Income", bundle: bundle, locale: locale)
            let spendingTitle = String(localized: "Spent", bundle: bundle, locale: locale)
            return "\(incomeTitle) \(income), \(spendingTitle) \(spending)"
        }

        private func track(_ title: LocalizedStringKey, _ ratio: Double) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell(title).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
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
                guard let value = category.compactPercent else { return nil }
                let percent = OverviewPresentation.percentage(value, locale: locale, compact: true)
                return "\(category.name ?? Localizer(locale: locale)("No category")) \(percent)"
            }
            .joined(separator: ", ")
        }
    }

    struct NativeStoryWeekColumns: View {
        let weeks: [NativeMonthStory.Week]
        let locale: Locale
        var times: [Int: (hours: ExactRational, spoken: String)]?

        private func spending(_ week: NativeMonthStory.Week) -> ExactRational {
            guard let times else { return week.spending.value }
            return times[week.firstDay]?.hours ?? .zero
        }

        private var largest: ExactRational {
            weeks.reduce(ExactRational.zero) { best, week in
                spending(week).comparedIfAvailable(to: best) == .orderedDescending ? spending(week) : best
            }
        }

        var body: some View {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(weeks, id: \.firstDay) { week in
                    VStack(spacing: 4) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 6).fill(Color(uiColor: .tertiarySystemFill))
                            RoundedRectangle(cornerRadius: 6).fill(Color.primary)
                                .frame(height: 56 * drawingRatio(spending(week), of: largest))
                        }
                        .frame(width: 16, height: 56)
                        Text(verbatim: String(week.firstDay)).font(Font.allo(.footnote)).foregroundStyle(
                            Lumen.secondaryInk)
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
                let amount =
                    times?[week.firstDay]?.spoken
                    ?? OverviewPresentation.money(week.spending).map { localizer.money($0) } ?? ""
                return "\(week.firstDay)–\(week.lastDay): \(amount)"
            }
            .joined(separator: ", ")
        }
    }
#endif
