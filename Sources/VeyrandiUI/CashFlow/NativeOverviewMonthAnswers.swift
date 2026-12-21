#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewMonthAnswers: View {
        let snapshot: NativeOverviewSnapshot
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if snapshot.month != nil || snapshot.left != nil {
                VStack(alignment: .leading, spacing: 12) {
                    if let month = snapshot.month, !hidden {
                        NativeOverviewMonthChangeLine(snapshot: snapshot, month: month)
                    }
                    if let left = snapshot.left {
                        NativeOverviewLeftRow(left: left, today: snapshot.query.today)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    enum NativeOverviewMonthText {
        static func change(
            _ month: NativeOverviewMonthChange, locale: Locale, spoken: Bool
        ) -> String {
            let localizer = Localizer(locale: locale)
            let period = OverviewPresentation.period(month.comparisonPeriod, locale: locale)
            if month.isIncomplete, month.missingRates.isEmpty {
                return localizer("The comparison with \(period) is incomplete.")
            }
            if month.isIncomplete {
                let codes = month.missingRates.map(\.code).formatted(.list(type: .and).locale(locale))
                return localizer("The comparison with \(period) is incomplete: no rate for \(codes).")
            }
            guard let change = month.change, let money = OverviewPresentation.money(change) else {
                return localizer("No expenses in \(period) to compare.")
            }
            if money.amount.isZero { return localizer("Spent the same as in \(period).") }
            let magnitude = money.isNegative ? money.negated() : money
            let amount =
                spoken
                ? OverviewPresentation.spoken(magnitude, estimated: month.estimates.change, locale: locale)
                : NativeAnalyticsText.amount(magnitude, estimated: month.estimates.change, locale: locale)
            return money.isNegative
                ? localizer("Spent \(amount) less than in \(period).")
                : localizer("Spent \(amount) more than in \(period).")
        }

        static func largest(
            _ row: NativeOverviewMonthChange.Category, estimated: Bool, locale: Locale, spoken: Bool
        ) -> String? {
            guard let money = OverviewPresentation.money(row.change) else { return nil }
            let localizer = Localizer(locale: locale)
            let name = row.name ?? localizer("No category")
            let amount =
                spoken
                ? OverviewPresentation.spoken(money, estimated: estimated, locale: locale, signed: true)
                : NativeAnalyticsText.amount(money, estimated: estimated, signed: true, locale: locale)
            return localizer("Largest change: \(name) \(amount)")
        }
    }

    struct NativeOverviewMonthChangeLine: View {
        let snapshot: NativeOverviewSnapshot
        let month: NativeOverviewMonthChange
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.locale) private var locale

        var body: some View {
            if month.change == nil && !month.isIncomplete {
                Text(verbatim: NativeOverviewMonthText.change(month, locale: locale, spoken: false))
                    .font(Font.allo(.subheadline, weight: .medium)).foregroundStyle(Color.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityLabel(Text(verbatim: spoken))
                    .accessibilityIdentifier("native.overview.month.change")
            } else {
                link
            }
        }

        private var link: some View {
            NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .monthChange)) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: NativeOverviewMonthText.change(month, locale: locale, spoken: false))
                            .font(Font.allo(.subheadline, weight: .medium)).foregroundStyle(Color.primary)
                        if let top = month.categories.first,
                            let line = NativeOverviewMonthText.largest(
                                top, estimated: month.estimates.change, locale: locale, spoken: false)
                        {
                            Text(verbatim: line).font(Font.allo(.subheadline)).foregroundStyle(
                                OverviewColors.secondaryLabel)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spoken))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("native.overview.month.change")
        }

        private var spoken: String {
            let sentence = NativeOverviewMonthText.change(month, locale: locale, spoken: true)
            guard let top = month.categories.first,
                let line = NativeOverviewMonthText.largest(
                    top, estimated: month.estimates.change, locale: locale, spoken: true)
            else { return sentence }
            return sentence + " " + line
        }
    }

    struct NativeOverviewMonthChangePage: View {
        let snapshot: NativeOverviewSnapshot
        let month: NativeOverviewMonthChange
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            LumenList {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Section {
                        Text(verbatim: NativeOverviewMonthText.change(month, locale: locale, spoken: false))
                            .accessibilityLabel(
                                Text(verbatim: NativeOverviewMonthText.change(month, locale: locale, spoken: true)))
                        total(month.period, month.total, estimated: month.estimates.current)
                        total(month.comparisonPeriod, month.previousTotal, estimated: month.estimates.previous)
                    } footer: {
                        Text.shell("Spent on the same days of each month, by financial date.")
                            .foregroundStyle(Lumen.secondaryInk)
                    }
                    if !month.categories.isEmpty {
                        Section {
                            ForEach(month.categories, id: \.categoryID) { row in
                                category(row)
                            }
                        } header: {
                            Text.shell("Change by category").foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                }
            }
            .accessibilityIdentifier("native.overview.month.page")
            .navigationTitle(Text.shell("Compared with last month")).toolbarTitleDisplayMode(.inline)
        }

        private func total(_ period: FinancialDateRange, _ total: ExactQuantity?, estimated: Bool) -> some View {
            LabeledContent {
                if let money = OverviewPresentation.money(total) {
                    OverviewAmount(money: money, estimated: estimated)
                } else {
                    Text.shell("Unavailable").foregroundStyle(OverviewColors.secondaryLabel)
                }
            } label: {
                Text(verbatim: OverviewPresentation.period(period, locale: locale))
            }
        }

        @ViewBuilder private func category(_ row: NativeOverviewMonthChange.Category) -> some View {
            let label = LabeledContent {
                OverviewAmount(money: OverviewPresentation.money(row.change), signed: true, estimated: estimated)
            } label: {
                Text(verbatim: row.name ?? Localizer(locale: locale)("No category"))
                Text(verbatim: values(row)).font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            }
            if let current = snapshot.categories.first(where: { $0.categoryID == row.categoryID && !$0.isOther }) {
                NavigationLink(
                    value: ledger.spaceID.overviewRoute(
                        in: routeRoot, .categoryRecords(OverviewRouteResolution.selector(for: current, scope: .month)))
                ) { label }
            } else {
                label
            }
        }

        private var estimated: Bool { month.estimates.change }

        private func values(_ row: NativeOverviewMonthChange.Category) -> String {
            [(row.previous, month.estimates.previous), (row.current, month.estimates.current)]
                .compactMap { quantity, estimated in
                    OverviewPresentation.money(quantity).map {
                        NativeAnalyticsText.amount($0, estimated: estimated, locale: locale)
                    }
                }
                .joined(separator: " → ")
        }
    }

    struct NativeOverviewLeftRow: View {
        let left: NativeOverviewLeft
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @State private var creating = false

        var body: some View {
            switch left {
            case let .budget(lead, name):
                NavigationLink(
                    value: ShellRoute.budget(
                        root: .overview, spaceID: ledger.spaceID.rawValue, budgetID: lead.budgetID.rawValue)
                ) {
                    budget(lead, name: name)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.overview.left")
            case .noBudget:
                noBudget
            }
        }

        private func budget(_ lead: NativePlanningLead, name: String) -> some View {
            let over = lead.remaining == nil
            let figure = lead.remaining ?? lead.pace.overBy
            return HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Group {
                        if hidden {
                            Text(verbatim: name)
                        } else {
                            Text.shell(over ? "Over in the budget: \(name)" : "Left in the budget: \(name)")
                        }
                    }
                    .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                    if let figure {
                        LumenMoneyText(money: figure.money, size: .card, estimated: figure.isEstimated)
                            .foregroundStyle(
                                over && !hidden ? OverviewColors(palette: palette).negative : Color.primary)
                    }
                    if let end = NativeFinancialDay.display(lead.pace.period.end) {
                        Text.shell("Until \(end.formatted(.dateTime.day().month().locale(locale)))")
                            .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.forward").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private var budgetInput: NativeBudgetInput? {
            do {
                return try NativeBudgetInput(spaceID: ledger.spaceID, monthOf: today)
            } catch {
                NativeFailureLog.record("overview left budget", error)
                return nil
            }
        }

        @ViewBuilder private var noBudget: some View {
            if writable {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text.shell("Left this month").font(Font.allo(.subheadline)).foregroundStyle(
                        OverviewColors.secondaryLabel)
                    Spacer(minLength: 4)
                    Button {
                        creating = true
                    } label: {
                        Text.shell("Set a budget")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(ledger.financialRead == nil || budgetInput == nil)
                    .accessibilityIdentifier("native.overview.left.setBudget")
                }
                .sheet(isPresented: $creating) {
                    if let input = budgetInput {
                        NativeBudgetForm(input: input, locale: locale, draft: nil)
                    }
                }
            } else {
                Text.shell("No budget").font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityIdentifier("native.overview.left.none")
            }
        }
    }
#endif
