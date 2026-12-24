#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTransactionDayLineRow: View {
        let data: NativeTransactionDayLine
        @Binding var query: NativeTransactionQuery
        let book: LedgerBook
        let today: FinancialDate?
        var landing: NativeFirstMark?
        var covered = false
        var landed: () -> Void = {}
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var heightClass
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var release = 0.0
        @State private var caption: CGFloat = 0

        private var selection: Int? { data.slot(of: query.day) }
        private var quiet: Bool { hidden || figures.showsTime }

        var body: some View {
            control
                .accessibilityLabel(Text.shell("Days of the period"))
                .accessibilityValue(Text(verbatim: spoken))
                .accessibilityAdjustableAction { direction in
                    guard let next = data.line.step(from: selection, forward: direction == .increment) else { return }
                    choose(next, toggles: false)
                }
                .accessibilityIdentifier("native.transactions.dayLine")
        }

        @ViewBuilder private var control: some View {
            if let slot = onlySlot, let dates = data.dates(of: slot) {
                Button {
                    choose(slot, toggles: true)
                } label: {
                    singleDay(slot, dates: dates)
                }
                .buttonStyle(.borderless)
                .accessibilityAddTraits(selection == slot ? .isSelected : [])
            } else {
                mark.accessibilityElement()
            }
        }

        private var onlySlot: Int? {
            data.line.marked == 1 ? data.line.step(from: nil, forward: true) : nil
        }

        private func singleDay(_ slot: Int, dates: FinancialDateRange) -> some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 12))
            return layout {
                HStack(spacing: 8) {
                    Image(systemName: selection == slot ? "checkmark.circle.fill" : "calendar")
                    Text(verbatim: name(dates)).fixedSize(horizontal: false, vertical: true)
                }
                .font(Font.allo(.subheadline))
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    caption = $0
                }
                .modifier(NativeFirstMarkCaption(width: caption, release: waits ? release : 1))
                .layoutPriority(1)
                mark
                    .modifier(
                        NativeFirstMarkStage(
                            line: data.line, slot: waits ? slot : nil, hidden: hidden,
                            room: caption + 12, release: release)
                    )
                    .frame(minWidth: 80)
                    .allowsHitTesting(false)
            }
            .frame(minHeight: 44, alignment: .leading)
            .contentShape(.rect)
            .task(id: landing != nil && !covered) { await land() }
        }

        private var waits: Bool {
            landing != nil && !reduceMotion && !textSize.isAccessibilitySize && heightClass != .compact
        }

        private func land() async {
            guard let landing, !covered else { return }
            guard waits else {
                landed()
                return
            }
            do {
                try await Task.sleep(for: Motion.long)
            } catch { return }
            withAnimation(landing.ofBook ? Motion.lumen : Motion.settle(Motion.long)) {
                release = 1
            } completion: {
                landed()
                release = 0
            }
        }

        private var mark: some View {
            LumenDayLineMark(
                line: data.line, selection: selection, hidden: hidden, kinds: colors, amount: quiet ? nil : peak
            ) { choose($0, toggles: true) }
        }

        private var colors: [Color] {
            let stored = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.color) })
            return data.categories.map { OverviewColors.category(stored[$0]) }
        }

        private var peak: String? {
            guard let slot = data.line.slots.indices.first(where: data.line.breaks), let totals = data.totals(of: slot)
            else { return nil }
            guard
                let amount = OverviewPresentation.peak(
                    totals.exactExpense, estimated: totals.expenseEstimated, locale: locale)
            else { return nil }
            return Localizer(locale: locale)("Peak expense: \(amount)")
        }

        private func name(_ dates: FinancialDateRange) -> String {
            let text = NativeTransactionDayText(locale: locale)
            guard dates.start != dates.end, let from = NativeFinancialDay.display(dates.start),
                let until = NativeFinancialDay.display(dates.end)
            else { return text.label(dates.start, today: today) }
            return (from..<until).formatted(.interval.day().month(.abbreviated).shown(in: locale))
        }

        private var spoken: String {
            let localizer = Localizer(locale: locale)
            guard let slot = selection, let dates = data.dates(of: slot) else {
                let count = data.line.marked
                return data.line.weeks
                    ? localizer("\(count) weeks with records") : localizer("\(count) days with records")
            }
            var parts = [name(dates), localizer("\(data.line.slots[slot].records) records")]
            guard !quiet else { return parts.joined(separator: ", ") }
            if let totals = data.totals(of: slot) {
                let expense = OverviewPresentation.spoken(
                    totals.expense, estimated: totals.expenseEstimated, locale: locale)
                let income = OverviewPresentation.spoken(
                    totals.income, estimated: totals.incomeEstimated, locale: locale)
                parts += [localizer("Spent") + " " + expense, localizer("Income") + " " + income]
            } else {
                parts.append(localizer("Incomplete"))
            }
            return parts.joined(separator: ", ")
        }

        private func choose(_ slot: Int, toggles: Bool) {
            guard let dates = data.dates(of: slot) else { return }
            if data.line.weeks {
                query.day = nil
                query.start = dates.start
                query.end = dates.end
            } else {
                query.day = toggles && query.day == dates.start ? nil : dates.start
            }
        }
    }
#endif
