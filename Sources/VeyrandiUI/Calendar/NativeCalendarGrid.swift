#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Seven columns of day cells under the weekday names.
    struct NativeCalendarGrid: View {
        let model: NativeCalendarMonth
        @Binding var selected: FinancialDate?
        let firstWeekday: Int
        @Environment(\.locale) private var locale

        private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 4), count: 7) }

        private var weekdayNames: [String] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            let names = calendar.veryShortStandaloneWeekdaySymbols
            return (0..<7).map { names[(firstWeekday - 1 + $0) % 7] }
        }

        var body: some View {
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(weekdayNames.enumerated()), id: \.offset) { _, name in
                    Text(verbatim: name).font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
                }
                ForEach(0..<model.leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 1) }
                ForEach(model.days, id: \.date) { day in
                    NativeCalendarCell(day: day, isSelected: day.date == selected) { selected = day.date }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.calendar.grid")
        }
    }

    /// One day. The amount sits under the day number and disappears in hidden mode.
    private struct NativeCalendarCell: View {
        let day: NativeCalendarDay
        let isSelected: Bool
        let select: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var money: Money? {
            guard let spending = day.spending, !spending.value.isZero else { return nil }
            return OverviewPresentation.money(spending)
        }

        var body: some View {
            Button(action: select) {
                VStack(spacing: 2) {
                    Text(verbatim: String(day.date.day)).font(.body.monospacedDigit())
                    Text(verbatim: amountText).font(.caption2).lineLimit(1).minimumScaleFactor(0.5)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(
                    isSelected ? Color.accentColor.opacity(0.18) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(day.isFuture ? Color.secondary : Color.primary)
            .accessibilityLabel(label)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.calendar.day.\(day.date.day)")
        }

        private var amountText: String {
            guard !hidden, let money else { return " " }
            return Localizer(locale: locale).money(money)
        }

        private var label: Text {
            let date = NativeFinancialDay.display(day.date) ?? Date()
            let name = Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
            guard !hidden, let money else { return name }
            return Text("\(name), \(Text(verbatim: Localizer(locale: locale).money(money)))")
        }
    }

    /// The records of the selected day, its total, and the action that adds a record on that day.
    struct NativeCalendarDaySection: View {
        let day: NativeCalendarDay
        let book: LedgerBook?
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale

        private var events: [LedgerEvent] {
            let ids = Set(day.eventIDs)
            return (book?.events ?? []).filter { ids.contains($0.id) }
                .sorted { day.eventIDs.firstIndex(of: $0.id) ?? 0 < day.eventIDs.firstIndex(of: $1.id) ?? 0 }
        }

        var body: some View {
            Section {
                if !day.isFuture {
                    HStack {
                        Text.shell("Day total")
                        Spacer()
                        OverviewAmount(money: OverviewPresentation.money(day.spending))
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.calendar.total")
                }
                if events.isEmpty {
                    Text.shell("No records on this day")
                }
                ForEach(events, id: \.id) { event in
                    Button {
                        shell.open(
                            .transactionEvent(
                                root: .transactions, spaceID: event.metadata.spaceID.rawValue,
                                eventID: event.id.rawValue))
                    } label: {
                        NativeTransactionRow(event: event).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.calendar.record.\(event.id.rawValue.uuidString)")
                }
                if !events.isEmpty {
                    Button {
                        shell.showRecords(on: day.date)
                    } label: {
                        Text.shell("Show in Transactions")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.calendar.showRecords")
                }
                Button {
                    shell.presentAdd(on: day.date, from: "native.calendar.add")
                } label: {
                    Text.shell("Add a record")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.calendar.add")
            } header: {
                if let date = NativeFinancialDay.display(day.date) {
                    Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
                }
            }
        }
    }
#endif
