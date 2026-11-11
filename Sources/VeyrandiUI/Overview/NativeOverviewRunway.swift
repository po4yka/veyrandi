#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Overview Upcoming runway (DESIGN.md section 5): fourteen day tiles from today under the weekday initials.
    /// It is one accessibility element; the rows under it stay the exact equivalent. Hidden mode keeps the schedule.
    struct NativeOverviewRunway: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var days: [NativePlannedDay] {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return [] }
            return (try? NativePlannedCalendar.runway(in: book, today: today)) ?? []
        }

        var body: some View {
            let days = self.days
            if let first = days.first, let last = days.last {
                let text = NativePlannedText(locale: locale, hidden: hidden)
                Grid(horizontalSpacing: 2, verticalSpacing: 4) {
                    GridRow {
                        ForEach(days) { day in
                            Text(verbatim: initial(day.date)).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    GridRow {
                        ForEach(days) { day in NativeRunwayTile(day: day, today: first.date) }
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: label(days, first: first, last: last, text: text)))
                .accessibilityIdentifier("native.overview.upcoming.runway")
            }
        }

        private func initial(_ date: FinancialDate) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            return calendar.veryShortStandaloneWeekdaySymbols[NativeStoryMonth.weekday(of: date) - 1]
        }

        /// "Next 14 days, 24 Sep to 7 Oct" and then each day with an item, its count, and its total.
        private func label(
            _ days: [NativePlannedDay], first: NativePlannedDay, last: NativePlannedDay, text: NativePlannedText
        ) -> String {
            let localizer = Localizer(locale: locale)
            let range = localizer("\(text.shortDate(first.date)) to \(text.shortDate(last.date))")
            let busy = days.filter { !$0.items.isEmpty }.map { text.tileLabel($0, today: first.date) }
            return ([localizer("Next 14 days") + ", " + range] + busy).joined(separator: "; ")
        }
    }

    /// One non-interactive runway day: the month grid tile language at the runway size.
    private struct NativeRunwayTile: View {
        let day: NativePlannedDay
        let today: FinancialDate
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            VStack(spacing: 2) {
                if let first = day.items.first {
                    NativeEntityMark(identity: first.identity, form: .disc).scaleEffect(0.6).frame(height: 18)
                } else {
                    Spacer(minLength: 0).frame(height: 18)
                }
                Text(verbatim: day.items.count > 1 ? "+\(day.items.count - 1)" : " ")
                    .font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(verbatim: String(day.date.day))
                    .font(.caption2.weight(day.date == today ? .bold : .medium).monospacedDigit())
                    .foregroundStyle(day.date == today ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
            }
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(fill, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        }

        private var fill: AnyShapeStyle {
            guard !hidden, let first = day.items.first else { return AnyShapeStyle(.fill.tertiary) }
            return NativeEntityStyle(first.identity).tile
        }
    }
#endif
