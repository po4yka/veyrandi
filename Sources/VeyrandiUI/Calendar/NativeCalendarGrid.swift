#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCalendarGrid: View {
        let model: NativeCalendarMonth
        let selected: FinancialDate?
        let firstWeekday: Int
        let today: FinancialDate?
        let now: Date
        let select: (FinancialDate, Bool) -> Void
        @Figures private var figures

        static func times(
            _ model: NativeCalendarMonth, figures: FigureRenderer
        ) -> [FinancialDate: (shown: String, spoken: String)] {
            let shown = model.days.filter { day in day.spending.map { OverviewPresentation.money($0) != nil } == true }
            guard let times = figures.spending(shown.map { ($0.life, $0.spending, $0.estimated) }) else { return [:] }
            return Dictionary(uniqueKeysWithValues: zip(shown.map(\.date), times.map(\.text)))
        }

        var body: some View {
            let times = Self.times(model, figures: figures)
            NativeCalendarColumns(
                days: model.days, firstWeekday: firstWeekday, selected: selected, blanks: model.leadingBlanks
            ) { day, stacked, indicator in
                NativeCalendarCell(
                    day: day, time: times[day.date], isSelected: day.date == selected, isToday: day.date == today,
                    stacked: stacked, indicator: indicator, now: now
                ) {
                    select(day.date, stacked)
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
        let isToday: Bool
        let stacked: Bool
        let indicator: Namespace.ID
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
                if stacked {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(
                                NativeFinancialDay.display(day.date) ?? now,
                                format: .dateTime.weekday(.abbreviated).day().month(.abbreviated)
                            )
                            .font(Font.allo(.subheadline, weight: isSelected || isToday ? .medium : .regular))
                            Spacer(minLength: 0)
                            if isSelected { Image(systemName: "checkmark") }
                        }
                        if isToday { Text.shell("Today").font(Font.allo(.footnote)).foregroundStyle(.tint) }
                        if !hidden, money != nil {
                            Text(verbatim: amountText).font(Font.allo(.footnote).monospacedDigit()).fittedFigure()
                        } else if !day.eventIDs.isEmpty {
                            Text.shell("\(day.eventIDs.count) records").font(Font.allo(.footnote))
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                } else {
                    LumenCalendarTile(
                        date: day.date, today: isToday, selected: isSelected, indicator: indicator
                    ) { _ in
                        ViewThatFits(in: .horizontal) {
                            if !hidden, money != nil {
                                Text(verbatim: amountText).font(Font.allo(.footnote).monospacedDigit()).fixedSize()
                            }
                            Circle().fill(Color.primary).frame(width: 5, height: 5)
                                .opacity(day.eventIDs.isEmpty ? 0 : 1)
                        }
                    }
                }
            }
            .buttonStyle(LumenCalendarPress(stacked: stacked))
            .foregroundStyle(day.isFuture ? Lumen.secondaryInk : Color.primary)
            .accessibilityLabel(label)
            .accessibilityValue(
                day.eventIDs.isEmpty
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
            let fullDate = Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
            let name = isToday ? Text("\(fullDate), \(Text.shell("Today"))") : fullDate
            guard !hidden, let money else { return name }
            let amount = time?.spoken ?? OverviewPresentation.spoken(money, estimated: day.estimated, locale: locale)
            return Text("\(name), \(Text(verbatim: amount))")
        }
    }

    struct NativeCalendarDaySection: View {
        let day: NativeCalendarDay
        let book: LedgerBook?
        var focus: AccessibilityFocusState<FinancialDate?>.Binding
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
            let records = events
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
                if records.isEmpty {
                    Text.shell("No records on this day")
                        .accessibilityFocused(focus, equals: day.date)
                        .id(day.date)
                }
                ForEach(records, id: \.id) { event in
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
                    let title = Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
                    if records.isEmpty {
                        title
                    } else {
                        title.accessibilityFocused(focus, equals: day.date).id(day.date)
                    }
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
