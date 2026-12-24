#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoryEnvelopeSection: View {
        let envelope: NativeCategoryHistory.Envelope
        let today: FinancialDate
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Environment(NativeLedgerSession.self) private var ledger
        @Figures private var figures

        var body: some View {
            Section {
                NavigationLink(
                    value: ShellRoute.budget(
                        root: routeRoot, spaceID: ledger.spaceID.rawValue, budgetID: envelope.budgetID.rawValue)
                ) {
                    let over = envelope.figures.isOver
                    NativeCategoryRow(
                        name: Localizer(locale: locale)(over ? "Over in the envelope" : "Left in the envelope"),
                        detail: detail
                    ) {
                        HStack(spacing: 4) {
                            if over { Image(systemName: "exclamationmark.circle").accessibilityHidden(true) }
                            OverviewAmount(money: size, estimated: envelope.figures.isEstimated, time: time)
                        }
                        .foregroundStyle(over ? OverviewColors(palette: palette).negative : .primary)
                    }
                }
                .accessibilityIdentifier("native.category.envelope")
            }
        }

        private var size: Money? {
            envelope.figures.remaining.map { $0.isNegative ? $0.negated() : $0 }
        }

        private var time: (shown: String, spoken: String)? {
            size.flatMap {
                figures.text($0, on: today, as: .level, estimated: envelope.figures.isEstimated)
            }
        }

        private var detail: String {
            guard let end = NativeFinancialDay.display(envelope.lastDay) else { return envelope.name }
            let until = Localizer(locale: locale)("Until \(end.formatted(.dateTime.day().month().shown(in: locale)))")
            return envelope.name + " · " + until
        }
    }

    struct NativeCategoryPartsSection: View {
        let parts: [NativeCategoryHistory.Part]
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var named: Bool {
            parts.contains { if case .named = $0.kind { true } else { false } }
        }

        var body: some View {
            let text = NativeCategoryText(locale: locale, figures: figures)
            Section {
                ForEach(parts.indices, id: \.self) { index in
                    let figure = text.figure(parts[index])
                    NavigationLink {
                        NativeCategoryPartPage(name: figure.name, eventIDs: Set(parts[index].events))
                    } label: {
                        NativeCategoryRow(
                            name: figure.name, detail: Localizer(locale: locale)("\(figure.records) records")
                        ) {
                            OverviewAmount(
                                money: OverviewPresentation.money(figure.money), estimated: figure.isEstimated,
                                time: text.time(figure))
                        }
                    }
                    .accessibilityIdentifier("native.category.part.\(index)")
                }
            } header: {
                if named { Text.shell("Payees").foregroundStyle(Lumen.secondaryInk) }
            }
        }
    }

    struct NativeCategoryEarlierSection: View {
        let history: NativeCategoryHistory
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            let text = NativeCategoryText(locale: locale, figures: figures)
            Section {
                if let baseline = history.baseline, case .usual = baseline.kind {
                    NativeCategoryRow(name: Localizer(locale: locale)("Usual")) {
                        OverviewAmount(
                            money: OverviewPresentation.money(baseline.amount), estimated: baseline.isEstimated,
                            time: text.usual(history))
                    }
                }
                ForEach(history.earlier, id: \.period) { earlier in
                    NativeCategoryRow(name: text.days(earlier.compared, beside: history.period)) {
                        OverviewAmount(
                            money: OverviewPresentation.money(earlier.amount), estimated: earlier.isEstimated,
                            time: figures.spending(
                                earlier.life, money: earlier.amount, estimated: earlier.isEstimated))
                    }
                }
            } header: {
                Text.shell("Earlier periods").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    private struct NativeCategoryRow<Amount: View>: View {
        let name: String
        var detail: String?
        @ViewBuilder let amount: Amount

        var body: some View {
            NativePlannedAmountRow {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: name)
                    if let detail {
                        Text(verbatim: detail).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
            } amount: {
                amount.monospacedDigit()
            }
            .frame(minHeight: 28)
            .accessibilityElement(children: .combine)
        }
    }

    struct NativeCategoryRecordsSection: View {
        let eventIDs: Set<EntityID<LedgerEvent>>
        let titled: Bool
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            let events = (ledger.book?.events ?? [])
                .filter { eventIDs.contains($0.id) && $0.metadata.state.hasFinancialEffect }
                .sorted(by: NativeTransactionQuery.newestFirst)
            let days = events.map(\.dates.financialDate)
            let oneMonth = days.allSatisfy { $0.month == days.first?.month && $0.year == days.first?.year }
            Section {
                if events.isEmpty { Text.shell("No matching records").lumenOpenRows() }
                ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                    let leads = index == 0 || days[index - 1] != days[index]
                    let ends = index == events.count - 1 || days[index + 1] != days[index]
                    NavigationLink(
                        value: ShellRoute.transactionEvent(
                            root: routeRoot, spaceID: ledger.spaceID.rawValue, eventID: event.id.rawValue)
                    ) {
                        NativeCategoryRecordRow(event: event, leadsDay: leads, showsMonth: leads && !oneMonth)
                    }
                    .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                    .listRowSeparator(ends ? .automatic : .hidden, edges: .bottom)
                    .accessibilityIdentifier("native.overview.source." + event.id.rawValue.uuidString)
                }
            } header: {
                if titled, !events.isEmpty { Text.shell("Records").foregroundStyle(Lumen.secondaryInk) }
            }
        }
    }

    private struct NativeCategoryRecordRow: View {
        let event: LedgerEvent
        let leadsDay: Bool
        let showsMonth: Bool
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var dateWidth: CGFloat = 36

        var body: some View {
            if textSize.isAccessibilitySize {
                NativeTransactionRow(event: event, showsCategory: false)
            } else {
                HStack(alignment: .top, spacing: 12) {
                    date.frame(width: dateWidth)
                    NativeTransactionRow(event: event, showsDate: false, showsCategory: false)
                }
                .accessibilityElement(children: .combine)
            }
        }

        @ViewBuilder private var date: some View {
            let day = NativeFinancialDay.display(event.dates.financialDate)
            let spoken = day?.formatted(.dateTime.year().month(.wide).day().weekday(.wide).shown(in: locale)) ?? ""
            VStack(spacing: 4) {
                if leadsDay, let day {
                    Text(verbatim: String(event.dates.financialDate.day))
                        .font(Font.allo(.body, weight: .medium)).monospacedDigit()
                    let plain = Date.FormatStyle.dateTime
                    let style = showsMonth ? plain.month(.abbreviated) : plain.weekday(.abbreviated)
                    Text(day, format: style.shown(in: locale))
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                } else {
                    Color.clear.frame(height: 1)
                }
            }
            .lineLimit(1).fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spoken))
        }
    }
#endif
