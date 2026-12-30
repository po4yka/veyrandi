#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCapitalLead: View {
        let snapshot: NativeOverviewSnapshot?
        let failed: Bool
        @Binding var past: FinancialDate?
        let showList: (() -> Void)?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var selection: FinancialDate?
        @State private var basisPresented = false
        @Environment(\.locale) private var locale

        var body: some View {
            if let snapshot {
                Section { content(snapshot) }
            } else if failed {
                Section { Text.shell("Unavailable").accessibilityIdentifier("native.capital.lead.unavailable") }
            } else {
                Section { LumenWaitBlock(chart: 485) }
            }
        }

        @ViewBuilder private func content(_ snapshot: NativeOverviewSnapshot) -> some View {
            let capital = snapshot.capital
            let history = NativeNetWorthHistory(points: capital.monthly, today: snapshot.query.today)
            let point = past.flatMap { date in capital.monthly.first { $0.date == date } }
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 12) {
                        state(capital)
                        hero(capital, currency: snapshot.query.reportingCurrency)
                    }
                    .opacity(point == nil ? 1 : 0)
                    .accessibilityHidden(point != nil)
                    .allowsHitTesting(point == nil)
                    if let point {
                        VStack(alignment: .leading, spacing: 12) {
                            pastState(point, tall: capital.netWorth == nil || capital.estimates.netWorth)
                            pastHero(point, currency: snapshot.query.reportingCurrency)
                        }
                    }
                }
                Group {
                    NativeNetWorthSentence(capital: capital, period: snapshot.query.period)
                    if capital.netWorth == nil { NativeCapitalMissingValues(capital: capital, root: .capital) }
                }
                .opacity(point == nil ? 1 : 0)
                .accessibilityHidden(point != nil)
                .allowsHitTesting(point == nil)
                if !hidden && (!capital.liabilities.isEmpty || hadLiabilities(capital)) {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 24) {
                            totals(capital, point)
                        }.fixedSize(horizontal: true, vertical: false)
                        VStack(alignment: .leading, spacing: 12) { totals(capital, point) }
                    }
                }
            }
            .padding(.vertical, 4)
            .lumenHeroHandOff()
            if history.form == .line || history.comparison.count > 1 {
                NativeNetWorthHistoryChart(
                    history: history, currency: snapshot.query.reportingCurrency, selection: $selection,
                    past: $past, showList: showList,
                    showSnapshot: { shell.open(ledger.spaceID.overviewRoute(.capitalSnapshot($0))) }
                )
                .lumenHeroHandOff()
            }
        }

        private func hadLiabilities(_ capital: NativeOverviewCapital) -> Bool {
            capital.monthly.contains { point in point.liabilities.map { !$0.amount.isZero } ?? false }
        }

        @ViewBuilder private func totals(_ capital: NativeOverviewCapital, _ point: NativeOverviewCapitalPoint?)
            -> some View
        {
            if let point {
                figure("Assets", point.assets, estimated: point.estimates.assets, incomplete: false)
                figure("Liabilities", point.liabilities, estimated: point.estimates.liabilities, incomplete: false)
            } else {
                todayTotals(capital)
            }
        }

        @ViewBuilder private func todayTotals(_ capital: NativeOverviewCapital) -> some View {
            figure(
                "Assets", capital.assetTotal ?? capital.partial?.assets,
                estimated: capital.assetTotal == nil
                    ? capital.partial?.estimates.assets == true : capital.estimates.assets,
                incomplete: capital.assetTotal == nil && capital.partial != nil)
            figure(
                "Liabilities", capital.liabilityTotal ?? capital.partial?.liabilities,
                estimated: capital.liabilityTotal == nil
                    ? capital.partial?.estimates.liabilities == true : capital.estimates.liabilities,
                incomplete: capital.liabilityTotal == nil && capital.partial != nil)
        }

        @ViewBuilder private func hero(_ capital: NativeOverviewCapital, currency: Currency) -> some View {
            if hidden {
                LumenMoneyText(money: nil, currency: currency, size: .hero)
                    .accessibilityIdentifier("native.capital.netWorth")
            } else if let worth = capital.netWorth {
                LumenMoneyText(money: worth, size: .hero, estimated: capital.estimates.netWorth)
                    .accessibilityIdentifier("native.capital.netWorth")
            } else if let partial = capital.partial {
                VStack(alignment: .leading, spacing: 4) {
                    LumenMoneyText(money: partial.netWorth, size: .hero, estimated: partial.estimates.netWorth)
                        .accessibilityIdentifier("native.capital.netWorth")
                    Text.shell("Known amounts only").font(Font.allo(.subheadline)).foregroundStyle(
                        OverviewColors.secondaryLabel
                    )
                    .accessibilityIdentifier("native.capital.partial")
                }
            } else {
                Text(verbatim: "—").font(Font.allo(.largeTitle, weight: .medium)).accessibilityLabel(
                    Text.shell("Unavailable")
                )
                .accessibilityIdentifier("native.capital.netWorth")
            }
        }

        private func state(_ capital: NativeOverviewCapital) -> some View {
            ViewThatFits(in: .horizontal) {
                if !textSize.isAccessibilitySize {
                    HStack(spacing: 6) { stateLabels(capital, stacked: false) }
                        .fixedSize(horizontal: true, vertical: false)
                }
                VStack(alignment: .leading, spacing: 4) { stateLabels(capital, stacked: true) }
            }
            .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
        }

        @ViewBuilder private func stateLabels(_ capital: NativeOverviewCapital, stacked: Bool) -> some View {
            Text.shell("Net worth").fontWeight(.medium)
            if capital.netWorth == nil || capital.estimates.netWorth {
                if !stacked { Text(verbatim: "·").accessibilityHidden(true) }
                HStack(spacing: 4) {
                    Text.shell(capital.netWorth == nil ? "Incomplete" : "Estimate")
                        .accessibilityIdentifier("native.capital.state")
                    Button {
                        basisPresented = true
                    } label: {
                        Image(systemName: "info.circle").frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                            .accessibilityLabel(Text.shell("Valuation basis"))
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $basisPresented) {
                        if let snapshot {
                            NativeCapitalBasisSheet(snapshot: snapshot).presentationDetents([.medium, .large])
                        }
                    }
                    .accessibilityIdentifier("native.capital.basis")
                }
            }
            if let date = NativeFinancialDay.display(capital.asOf) {
                if !stacked { Text(verbatim: "·").accessibilityHidden(true) }
                Text.shell("As of \(date.formatted(.dateTime.shown(in: locale).day().month()))")
            }
        }

        private func figure(_ key: LocalizedStringKey, _ money: Money?, estimated: Bool, incomplete: Bool)
            -> some View
        {
            VStack(alignment: .leading, spacing: 2) {
                Text.shell(key).font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                OverviewAmount(money: money, estimated: estimated)
                if incomplete {
                    Text.shell("Incomplete").font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    extension NativeCapitalLead {
        private func pastState(_ point: NativeOverviewCapitalPoint, tall: Bool) -> some View {
            ViewThatFits(in: .horizontal) {
                if !textSize.isAccessibilitySize {
                    HStack(spacing: 6) { pastLabels(point, stacked: false) }
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(minHeight: tall ? 44 : nil, alignment: .leading)
                }
                VStack(alignment: .leading, spacing: 4) { pastLabels(point, stacked: true) }
            }
            .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private func pastLabels(_ point: NativeOverviewCapitalPoint, stacked: Bool) -> some View {
            Text.shell("Net worth").fontWeight(.medium)
            if point.estimates.netWorth {
                if !stacked { Text(verbatim: "·").accessibilityHidden(true) }
                Text.shell("Estimate")
            }
            if !stacked { Text(verbatim: "·").accessibilityHidden(true) }
            Text(verbatim: pastDate(point.date)).fontWeight(.semibold)
                .accessibilityIdentifier("native.capital.pastDate")
        }

        private func pastDate(_ date: FinancialDate) -> String {
            guard let day = NativeFinancialDay.display(date) else { return "" }
            let style = Date.FormatStyle.dateTime.day().month()
            return day.formatted(
                (date.year == snapshot?.query.today.year ? style : style.year()).shown(in: locale))
        }

        @ViewBuilder private func pastHero(_ point: NativeOverviewCapitalPoint, currency: Currency) -> some View {
            LumenMoneyText(
                money: hidden ? nil : point.netWorth, currency: currency, size: .hero,
                estimated: point.estimates.netWorth
            )
            .contentTransition(reduceMotion ? .identity : .numericText())
            .accessibilityIdentifier("native.capital.netWorth")
        }
    }

    struct NativeCapitalBasisSheet: View {
        let snapshot: NativeOverviewSnapshot
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var rates = false

        private var positions: [NativeOverviewPosition] {
            let all = snapshot.capital.assets + snapshot.capital.liabilities
            return hidden ? all.sorted { $0.id < $1.id } : all
        }
        private var missing: [NativeOverviewPosition] { positions.filter { $0.amount == nil } }
        private var converted: [NativeOverviewPosition] { positions.filter(\.isConverted) }
        private var rounded: [NativeOverviewPosition] { positions.filter { $0.isEstimated && !$0.isConverted } }

        var body: some View {
            NavigationStack {
                LumenList {
                    scope
                    missingSection
                    values(converted, title: "Converted values")
                    values(rounded, title: "Rounded values")
                    if !hidden && (!converted.isEmpty || missing.contains(where: { $0.gap == .rate })) {
                        ratesSection
                    }
                }
                .lumenSheetTitle("Valuation basis")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                    }
                }
                .sheet(isPresented: $rates) { NativeOverviewCurrencySheet(addRate: false) }
            }
        }

        private var scope: some View {
            Section {
                if let day = NativeFinancialDay.display(snapshot.capital.asOf) {
                    let date = day.formatted(.dateTime.day().month().year().shown(in: locale))
                    Text.shell("Current valuation · as of \(date) · \(snapshot.query.reportingCurrency.code)")
                        .accessibilityIdentifier("native.capital.basis.scope")
                }
            }
        }
        @ViewBuilder private var missingSection: some View {
            if !missing.isEmpty {
                Section {
                    ForEach(missing, id: \.id) { position in row(position) }
                } header: {
                    Text.shell("Without a value").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
        @ViewBuilder private func values(_ items: [NativeOverviewPosition], title: LocalizedStringKey) -> some View {
            if !items.isEmpty {
                Section {
                    ForEach(items, id: \.id) { position in row(position) }
                } header: {
                    Text.shell(title).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
        private var ratesSection: some View {
            Section {
                if snapshot.query.rates.isEmpty {
                    Text.shell("No rates").accessibilityIdentifier("native.capital.basis.noRates")
                }
                ForEach(snapshot.query.rates, id: \.id) { rate in
                    NativeManualRateSummary(basis: rate)
                        .accessibilityIdentifier("native.capital.basis.rate.\(rate.id.rawValue)")
                }
                Button {
                    rates = true
                } label: {
                    Text.shell("Currency and rates")
                }
                .buttonStyle(.actionCapsule)
            } header: {
                Text.shell("Rates").foregroundStyle(Lumen.secondaryInk)
            }
        }
        private func reason(_ position: NativeOverviewPosition) -> String? {
            let text = Localizer(locale: locale)
            switch position.gap {
            case .price: return text("No price")
            case .rate: return text("No rate")
            case .notOpened where position.kind == .account: return text("An opening balance is missing.")
            case .notOpened: return text("Balance is unavailable before the opening date.")
            case nil: return nil
            }
        }

        private func row(_ position: NativeOverviewPosition) -> some View {
            NativePositionRow(
                name: NativeNameMask.name(position.name, hidden: hidden), amount: position.amount,
                isEstimated: position.isEstimated, caption: reason(position)
            )
            .accessibilityIdentifier("native.capital.basis.position.\(position.id)")
        }
    }
#endif
