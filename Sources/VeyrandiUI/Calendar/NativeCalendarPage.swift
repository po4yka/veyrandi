#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The month calendar of the current space. A day shows its spending; selecting it lists its records.
    struct NativeCalendarPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.locale) private var locale
        @State private var month: NativeStoryMonth?
        @State private var selected: FinancialDate?
        @State private var model: NativeCalendarMonth?
        @State private var failed = false

        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }
        private var shownMonth: NativeStoryMonth? { month ?? today.map(NativeStoryMonth.init(containing:)) }

        private var input: NativeMonthReportInput? {
            guard let shownMonth else { return nil }
            return .make(
                ledger: ledger, currency: currencySession?.value, reference: referenceDate, month: shownMonth,
                wholeMonth: true)
        }

        var body: some View {
            List {
                if let model {
                    Section {
                        NativeCalendarHeader(month: model.month, move: move)
                        NativeCalendarGrid(
                            model: model, selected: $selected, firstWeekday: locale.calendar.firstWeekday)
                    }
                    if let day = model.days.first(where: { $0.date == selected }) {
                        NativeCalendarDaySection(day: day, book: ledger.book)
                    }
                } else if failed {
                    Text.shell("The report could not be calculated. Check its source and period.")
                } else if input == nil {
                    Text.shell("Choose a reporting currency and a valid report period.")
                } else {
                    ProgressView()
                }
            }
            .accessibilityIdentifier("native.calendar.page")
            .navigationTitle(Text.shell("Calendar"))
            .toolbarTitleDisplayMode(.inline)
            .task(id: input) { await load() }
        }

        private func move(_ step: Int) {
            guard let shownMonth else { return }
            month = try? step < 0 ? shownMonth.previous() : shownMonth.next()
            selected = nil
        }

        private func load() async {
            failed = false
            guard let input, let shownMonth else { model = nil; return }
            let report = await input.report()
            guard !Task.isCancelled else { return }
            guard let report,
                let built = try? NativeCalendarCalculation.make(
                    report: report, month: shownMonth, today: input.today, firstWeekday: locale.calendar.firstWeekday)
            else { model = nil; failed = true; return }
            model = built
            if selected == nil, shownMonth == NativeStoryMonth(containing: input.today) { selected = input.today }
        }
    }

    /// The month name with the previous and next controls.
    private struct NativeCalendarHeader: View {
        let month: NativeStoryMonth
        let move: (Int) -> Void

        var body: some View {
            HStack {
                Button {
                    move(-1)
                } label: {
                    Label {
                        Text.shell("Previous month")
                    } icon: {
                        Image(systemName: "chevron.backward")
                    }
                    .labelStyle(.iconOnly)
                }
                .accessibilityIdentifier("native.calendar.previous")
                Spacer()
                if let date = month.displayDate(in: .current) {
                    Text(date, format: .dateTime.month(.wide).year()).font(.headline)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer()
                Button {
                    move(1)
                } label: {
                    Label {
                        Text.shell("Next month")
                    } icon: {
                        Image(systemName: "chevron.forward")
                    }
                    .labelStyle(.iconOnly)
                }
                .accessibilityIdentifier("native.calendar.next")
            }
            .buttonStyle(.borderless)
        }
    }
#endif
