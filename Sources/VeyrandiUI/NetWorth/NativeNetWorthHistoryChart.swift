#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeNetWorthHistoryChart: View {
        let history: NativeNetWorthHistory
        let currency: Currency
        @Binding var selection: FinancialDate?
        let past: Binding<FinancialDate?>?
        let showList: (() -> Void)?
        let showSnapshot: (FinancialDate) -> Void
        @State private var range: NativeNetWorthHistory.Range
        @State private var held = false
        @Environment(\.amountsHidden) private var hidden

        init(
            history: NativeNetWorthHistory, currency: Currency, selection: Binding<FinancialDate?>,
            past: Binding<FinancialDate?>? = nil,
            initialRange: NativeNetWorthHistory.Range = .all, showList: (() -> Void)?,
            showSnapshot: @escaping (FinancialDate) -> Void
        ) {
            self.history = history
            self.currency = currency
            _selection = selection
            self.past = past
            _range = State(initialValue: initialRange)
            self.showList = showList
            self.showSnapshot = showSnapshot
        }

        #if DEBUG && targetEnvironment(simulator)
            @State private var trace: [LumenHemSample] = []

            private func sample(_ frame: LumenHemSample) {
                if frame.all {
                    if trace.count < 2 {
                        trace = [frame]
                    } else if trace.last?.fraction != 0 {
                        trace.append(frame)
                    }
                } else if trace.count == 1, frame.fraction >= 0.3 {
                    trace.append(frame)
                    range = .all
                }
            }
        #endif

        private var shownRows: [NativeNetWorthHistory.Row] { history.chartRows(in: range) }
        private var selectedRow: NativeNetWorthHistory.Row? {
            guard !hidden, !(held && past != nil), let selection else { return nil }
            return shownRows.first { $0.date == selection && $0.isComplete }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text.shell("Net worth history").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(
                    .isHeader)
                switch history.form {
                case .line: line
                case .comparison: NativeNetWorthComparison(history: history)
                }
                if !history.rows.isEmpty && (showList != nil || selectedRow != nil) { actions }
            }
            #if DEBUG && targetEnvironment(simulator)
                .backgroundPreferenceValue(LumenHemSample.self) { frame in
                    if let frame {
                        Color.clear.onChange(of: frame, initial: true) { sample(frame) }
                    }
                }
                .background {
                    if LumenLaunchArgument.traceMotion, trace.count > 2, trace.last?.fraction == 0, !hidden {
                        Color.clear.accessibilityElement()
                        .accessibilityIdentifier("native.test.hem")
                        .accessibilityValue(Text(verbatim: trace.map(\.coordinates).joined(separator: "|")))
                    }
                }
            #endif
            .onChange(of: hidden) { _, isHidden in
                if isHidden { selection = nil }
                past?.wrappedValue = nil
            }
            .onChange(of: range) { _, _ in clearUncoveredSelection() }
            .onChange(of: history) { _, _ in clearUncoveredSelection() }
        }

        @ViewBuilder private var line: some View {
            if history.offersRecentRange {
                NativeNetWorthRangeControl(range: $range)
            }
            NativeNetWorthHistoryReadout(history: history, range: range, selected: selectedRow, currency: currency)
            NativeNetWorthHistoryPlot(
                rows: history.rows, first: history.firstShown(in: range), recent: history.firstShown(in: .recent),
                selection: $selection, past: past, held: $held)
            if history.hasGap(in: range) {
                Text.shell("A missing snapshot breaks the line. No change is inferred across it.")
                    .font(Font.allo(.caption)).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }

        private var actions: some View {
            VStack(alignment: .leading, spacing: 4) {
                if let selectedRow {
                    Button {
                        showSnapshot(selectedRow.date)
                    } label: {
                        Text.shell("Show snapshot")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.chart.netWorthHistory.detail")
                    Button {
                        selection = nil
                        past?.wrappedValue = nil
                    } label: {
                        Text.shell("Clear selection")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.chart.netWorthHistory.clear")
                }
                if let showList {
                    Button {
                        showList()
                    } label: {
                        Text.shell("Show as list")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.chart.netWorthHistory.list")
                }
            }
        }

        private func clearUncoveredSelection() {
            if let selection, !shownRows.contains(where: { $0.date == selection && $0.isComplete }) {
                self.selection = nil
            }
            guard let past, let shown = past.wrappedValue else { return }
            if history.pageDate(after: selection, held: held, shown: shown) != shown { past.wrappedValue = nil }
        }
    }

    struct NativeNetWorthHistoryPlot: View {
        let rows: [NativeNetWorthHistory.Row]
        let first: Int
        let recent: Int
        @Binding var selection: FinancialDate?
        let past: Binding<FinancialDate?>?
        @Binding var held: Bool
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.layoutDirection) private var direction
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var index: Binding<Int?> {
            Binding {
                rows.firstIndex { $0.date == selection }
            } set: { index in
                selection = index.map { rows[$0].date }
            }
        }

        private var spoken: String {
            let localizer = Localizer(locale: locale)
            guard !hidden else {
                let hiddenText = localizer("Amounts are hidden")
                guard let date = past?.wrappedValue, let day = NativeFinancialDay.display(date) else {
                    return hiddenText
                }
                return day.formatted(.dateTime.day().month().year().shown(in: locale)) + ", " + hiddenText
            }
            guard
                let row = rows.first(where: { $0.date == selection && $0.isComplete }) ?? rows.last(where: \.isComplete)
            else { return localizer("Unavailable") }
            return NativeNetWorthHistoryText.spokenSnapshot(row, locale: locale)
        }

        var body: some View {
            LumenHem(
                snapshots: rows.map(LumenHemSnapshot.init), first: first, recent: recent,
                selection: index, hidden: hidden, held: $held
            )
            .onChange(of: selection) { _, date in
                show(NativeNetWorthHistory(rows: rows).pageDate(after: date, held: held, shown: past?.wrappedValue))
            }
            .onChange(of: held) { _, isHeld in
                guard past != nil else { return }
                if isHeld {
                    show(NativeNetWorthHistory(rows: rows).pageDate(for: selection))
                } else {
                    selection = nil
                    show(nil)
                }
            }
            .focusable()
            .onKeyPress(.leftArrow) { press(direction == .rightToLeft ? .increment : .decrement) }
            .onKeyPress(.rightArrow) { press(direction == .rightToLeft ? .decrement : .increment) }
            .onKeyPress(.escape) {
                guard past?.wrappedValue != nil else { return .ignored }
                selection = nil
                show(nil)
                return .handled
            }
            .accessibilityElement()
            .accessibilityLabel(Text.shell("Net worth history"))
            .accessibilityValue(Text(verbatim: spoken))
            .accessibilityAdjustableAction { step($0) }
            .accessibilityIdentifier("native.chart.netWorthHistory.plot")
        }

        private func press(_ direction: AccessibilityAdjustmentDirection) -> KeyPress.Result {
            step(direction)
            return .handled
        }

        private func step(_ direction: AccessibilityAdjustmentDirection) {
            let complete = rows.indices.filter { $0 >= first && rows[$0].isComplete }
            guard past != nil || !hidden, !complete.isEmpty else { return }
            let selected = complete.firstIndex { rows[$0].date == selection }
            guard selected != nil || direction == .decrement else { return }
            let place = selected ?? complete.count - 1
            let next = min(max(place + (direction == .increment ? 1 : -1), 0), complete.count - 1)
            selection = rows[complete[next]].date
            show(NativeNetWorthHistory(rows: rows).pageDate(for: selection))
        }

        private func show(_ next: FinancialDate?) {
            guard let past else { return }
            guard next != past.wrappedValue else { return }
            if reduceMotion {
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) { past.wrappedValue = next }
            } else {
                withAnimation(Motion.select) { past.wrappedValue = next }
            }
        }
    }
#endif
