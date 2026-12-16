#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCalendarGrid: View {
        let model: NativeCalendarMonth
        @Binding var selected: FinancialDate?
        let firstWeekday: Int
        let now: Date
        @Figures private var figures

        static func times(
            _ model: NativeCalendarMonth, figures: FigureRenderer
        ) -> [FinancialDate: (shown: String, spoken: String)] {
            let shown = model.days.filter { day in day.spending.map { OverviewPresentation.money($0) != nil } == true }
            guard let times = figures.spending(shown.map { ($0.life, $0.spending, $0.estimated) }) else { return [:] }
            return Dictionary(uniqueKeysWithValues: zip(shown.map(\.date), times.map(\.text)))
        }

        private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 4), count: 7) }

        var body: some View {
            LazyVGrid(columns: columns, spacing: 4) {
                NativeWeekdayHeader(firstWeekday: firstWeekday)
                ForEach(0..<model.leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 1) }
                let times = Self.times(model, figures: figures)
                ForEach(model.days, id: \.date) { day in
                    NativeCalendarCell(day: day, time: times[day.date], isSelected: day.date == selected, now: now) {
                        selected = day.date
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.calendar.grid")
        }
    }

    private struct NativeCalendarCell: View {
        let day: NativeCalendarDay
        let time: (shown: String, spoken: String)?
        let isSelected: Bool
        let now: Date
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
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    ViewThatFits(in: .horizontal) {
                        if !hidden, money != nil {
                            Text(verbatim: amountText).font(.caption).fixedSize().foregroundStyle(Color.primary)
                                .padding(.horizontal, 4)
                        }
                        Circle().fill(Color.primary).frame(width: 5, height: 5)
                            .opacity(day.eventIDs.isEmpty ? 0 : 1)
                    }
                    .frame(minHeight: 16)
                }
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(
                    isSelected ? Color.accentColor.opacity(0.18) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(day.isFuture ? Lumen.secondaryInk : Color.primary)
            .accessibilityLabel(label)
            .accessibilityValue(
                day.eventIDs.isEmpty || (!hidden && money != nil)
                    ? Text(verbatim: "") : Text.shell("\(day.eventIDs.count) records")
            )
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.calendar.day.\(day.date.day)")
        }

        private var amountText: String {
            guard !hidden, let money else { return " " }
            return time?.shown ?? ((day.estimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(money))
        }

        private var label: Text {
            let date = NativeFinancialDay.display(day.date) ?? now
            let name = Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
            guard !hidden, let money else { return name }
            let amount = time?.spoken ?? OverviewPresentation.spoken(money, estimated: day.estimated, locale: locale)
            return Text("\(name), \(Text(verbatim: amount))")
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
            return figures.spending(day.life, money: day.spending, estimated: day.estimated)
        }

        private var rowsFollow: Bool {
            Self.rowsFollow(events, refunds: ledger?.lifeTimeRefunds, figures: figures)
        }

        static func rowsFollow(
            _ events: [LedgerEvent], refunds: NativeLifeTimeRefunds?, figures: FigureRenderer
        ) -> Bool {
            do {
                let entries = try events.flatMap { event in
                    try event.components.compactMap { try NativeTransactionRow.entry($0, in: event, refunds: refunds) }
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
                    NativePlannedAmountRow {
                        Text.shell("Day total")
                    } amount: {
                        OverviewAmount(
                            money: OverviewPresentation.money(day.spending), estimated: day.estimated,
                            time: time ? total : nil)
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
