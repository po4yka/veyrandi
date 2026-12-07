#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCalendarGrid: View {
        let model: NativeCalendarMonth
        @Binding var selected: FinancialDate?
        let firstWeekday: Int

        private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 4), count: 7) }

        var body: some View {
            LazyVGrid(columns: columns, spacing: 4) {
                NativeWeekdayHeader(firstWeekday: firstWeekday)
                ForEach(0..<model.leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 1) }
                ForEach(model.days, id: \.date) { day in
                    NativeCalendarCell(day: day, isSelected: day.date == selected) { selected = day.date }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.calendar.grid")
        }
    }

    private struct NativeCalendarCell: View {
        let day: NativeCalendarDay
        let isSelected: Bool
        let select: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        private var time: (shown: String, spoken: String)? {
            money == nil ? nil : figures.spending(day.life, money: day.spending)
        }

        private var money: Money? {
            guard let spending = day.spending, !spending.value.isZero else { return nil }
            return OverviewPresentation.money(spending)
        }

        var body: some View {
            Button(action: select) {
                VStack(spacing: 2) {
                    Text(verbatim: String(day.date.day)).font(.body.monospacedDigit())
                    Text(verbatim: amountText).font(.caption2).lineLimit(1).minimumScaleFactor(0.5)
                        .foregroundStyle(Lumen.secondaryInk)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(
                    isSelected ? Color.accentColor.opacity(0.18) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(day.isFuture ? Lumen.secondaryInk : Color.primary)
            .accessibilityLabel(label)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.calendar.day.\(day.date.day)")
        }

        private var amountText: String {
            guard !hidden, let money else { return " " }
            return time?.shown ?? Localizer(locale: locale).money(money)
        }

        private var label: Text {
            let date = NativeFinancialDay.display(day.date) ?? Date()
            let name = Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
            guard !hidden, let money else { return name }
            return Text("\(name), \(Text(verbatim: time?.spoken ?? Localizer(locale: locale).money(money)))")
        }
    }

    struct NativeCalendarDaySection: View {
        let day: NativeCalendarDay
        let book: LedgerBook?
        var leave: (@escaping () -> Void) -> Void = { $0() }
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Figures private var figures

        private var events: [LedgerEvent] {
            let ids = Set(day.eventIDs)
            return (book?.events ?? []).filter { ids.contains($0.id) }
                .sorted { day.eventIDs.firstIndex(of: $0.id) ?? 0 < day.eventIDs.firstIndex(of: $1.id) ?? 0 }
        }

        private var total: (shown: String, spoken: String)? {
            guard OverviewPresentation.money(day.spending) != nil else { return nil }
            return figures.spending(day.life, money: day.spending)
        }

        private var rowsFollow: Bool {
            do {
                let entries = try events.flatMap { event in
                    try event.components.compactMap {
                        try NativeTransactionRow.entry($0, in: event, refunds: ledger?.lifeTimeRefunds)
                    }
                }
                return entries.isEmpty || figures.times(entries) != nil
            } catch {
                NativeFailureLog.record("calendar day time", error)
                return false
            }
        }

        var body: some View {
            let time = figures.showsTime && (day.isFuture || total != nil) && rowsFollow
            Section {
                if !day.isFuture {
                    HStack {
                        Text.shell("Day total")
                        Spacer()
                        OverviewAmount(money: OverviewPresentation.money(day.spending), time: time ? total : nil)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.calendar.total")
                }
                if events.isEmpty {
                    Text.shell("No records on this day")
                }
                ForEach(events, id: \.id) { event in
                    Button {
                        leave {
                            shell.open(
                                .transactionEvent(
                                    root: .transactions, spaceID: event.metadata.spaceID.rawValue,
                                    eventID: event.id.rawValue))
                        }
                    } label: {
                        NativeTransactionRow(event: event, showsDate: false).contentShape(Rectangle())
                            .environment(\.lifeTimeUnit, time)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.calendar.record.\(event.id.rawValue.uuidString)")
                }
                actions
            } header: {
                if let date = NativeFinancialDay.display(day.date) {
                    Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
                }
            }
        }

        @ViewBuilder private var actions: some View {
            if !events.isEmpty {
                Button {
                    leave { shell.showRecords(on: day.date) }
                } label: {
                    Text.shell("Show in Transactions")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.calendar.showRecords")
            }
            Button {
                leave { shell.presentAdd(on: day.date, from: "native.calendar.add") }
            } label: {
                Text.shell("Add a record")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.calendar.add").nativeWriteControl()
        }
    }
#endif
