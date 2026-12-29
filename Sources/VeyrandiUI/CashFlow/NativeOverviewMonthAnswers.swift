#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewMonthAnswers: View {
        let snapshot: NativeOverviewSnapshot
        var shadow: Binding<Bool>?
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            let month = hidden ? nil : snapshot.month.flatMap { $0.hasPreviousSpending ? $0 : nil }
            if month != nil || snapshot.left != nil {
                VStack(alignment: .leading, spacing: 12) {
                    if let left = snapshot.left {
                        NativeOverviewLeftRow(left: left, today: snapshot.query.today)
                    }
                    if let month {
                        if let shadow, month.shadowDays != nil {
                            NativeOverviewMonthShadowLine(month: month, shown: shadow)
                        } else {
                            NativeOverviewMonthChangeLine(snapshot: snapshot, month: month)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
            }
        }
    }

    enum NativeOverviewMonthText {
        static func unbroken(_ sentence: String, periods: [FinancialDateRange], locale: Locale) -> String {
            periods.map { OverviewPresentation.period($0, locale: locale) }.reduce(sentence) { sentence, period in
                sentence.replacing(
                    period,
                    with:
                        period
                        .replacing(" ", with: "\u{00A0}", maxReplacements: 1)
                        .replacing("\u{2009}", with: "\u{202F}")
                        .replacing(/[–—]/) { "\u{2060}\($0.output)\u{2060}" })
            }
        }

        static func change(
            _ month: NativeOverviewMonthChange, locale: Locale, spoken: Bool
        ) -> String {
            let localizer = Localizer(locale: locale)
            let period = OverviewPresentation.period(month.comparisonPeriod, locale: locale)
            if month.isIncomplete { return incomplete(period, missing: month.missingRates, locale: locale) }
            guard let money = OverviewPresentation.money(month.change) else {
                return localizer("No expenses in \(period) to compare.")
            }
            let magnitude = money.isNegative ? money.negated() : money
            let amount =
                spoken
                ? OverviewPresentation.spoken(magnitude, estimated: month.estimates.change, locale: locale)
                : NativeAnalyticsText.amount(magnitude, estimated: month.estimates.change, locale: locale)
            return sentence(
                period, amount: amount, isLess: money.isNegative, isZero: money.amount.isZero, locale: locale)
        }

        static func incomplete(_ period: String, missing: [Currency], locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            guard !missing.isEmpty else { return localizer("The comparison with \(period) is incomplete.") }
            let codes = missing.map(\.code).formatted(.list(type: .and).locale(locale))
            return localizer("The comparison with \(period) is incomplete: no rate for \(codes).")
        }

        static func sentence(
            _ period: String, amount: String, isLess: Bool, isZero: Bool, locale: Locale
        ) -> String {
            let localizer = Localizer(locale: locale)
            if isZero { return localizer("Spent the same as in \(period).") }
            return isLess
                ? localizer("Spent \(amount) less than in \(period).")
                : localizer("Spent \(amount) more than in \(period).")
        }

        static func largest(
            _ row: NativeOverviewMonthChange.Category, locale: Locale, spoken: Bool
        ) -> String? {
            guard let money = OverviewPresentation.money(row.change) else { return nil }
            let localizer = Localizer(locale: locale)
            let name = row.name ?? localizer("No category")
            let estimated = row.estimates.change
            let amount =
                spoken
                ? OverviewPresentation.spoken(money, estimated: estimated, locale: locale, signed: true)
                : NativeAnalyticsText.amount(money, estimated: estimated, signed: true, locale: locale)
            return largest(name, amount: amount, locale: locale)
        }

        static func largest(_ name: String, amount: String, locale: Locale) -> String {
            Localizer(locale: locale)("Largest change: \(name) \(amount)")
        }
    }

    struct NativeOverviewMonthChangeLine: View {
        let snapshot: NativeOverviewSnapshot
        let month: NativeOverviewMonthChange
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .monthChange)) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: NativeOverviewMonthText.change(month, locale: locale, spoken: false))
                            .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                        if let top = month.categories.first,
                            let line = NativeOverviewMonthText.largest(
                                top, locale: locale, spoken: false)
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
                    top, locale: locale, spoken: true)
            else { return sentence }
            return sentence + " " + line
        }
    }

    struct NativeOverviewMonthShadowLine: View {
        let month: NativeOverviewMonthChange
        @Binding var shown: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.locale) private var locale

        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                Button {
                    withAnimation(reduceMotion ? nil : Motion.settle()) { shown.toggle() }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: NativeOverviewMonthText.change(month, locale: locale, spoken: false))
                            .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.down").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            .rotationEffect(.degrees(shown ? 180 : 0)).accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: NativeOverviewMonthText.change(month, locale: locale, spoken: true)))
                .accessibilityValue(Text.shell(shown ? "On" : "Off"))
                .accessibilityHint(Text.shell("Shows the previous month behind the columns of the days."))
                .accessibilityAddTraits(.isToggle)
                .accessibilityIdentifier("native.overview.month.shadow")
                if let top = month.categories.first,
                    let line = NativeOverviewMonthText.largest(top, locale: locale, spoken: false)
                {
                    largest(top, line: line)
                }
            }
        }

        private func largest(_ top: NativeOverviewMonthChange.Category, line: String) -> some View {
            NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .monthChange)) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: line).font(Font.allo(.subheadline))
                        .foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                        .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                Text(verbatim: NativeOverviewMonthText.largest(top, locale: locale, spoken: true) ?? line))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("native.overview.month.change")
        }
    }

    struct NativeOverviewLeftRow: View {
        static func shown(_ figure: NativeBudgetFigure, locale: Locale) -> String {
            let text = Localizer(locale: locale).money(figure.money)
            return figure.isEstimated ? "≈\u{00A0}" + text : text
        }

        let left: NativeOverviewLeft
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var creating = false
        @State private var selection: Int?

        var body: some View {
            switch left {
            case let .budget(lead, name):
                budget(lead, name: name)
            case .noBudget:
                noBudget
            }
        }

        private func budget(_ lead: NativePlanningLead, name: String) -> some View {
            let over = lead.remaining == nil
            let day = selection.flatMap { lead.pace.days.indices.contains($0) ? lead.pace.days[$0] : nil }
            return VStack(alignment: .leading, spacing: 8) {
                NavigationLink(
                    value: ShellRoute.budget(
                        root: .overview, spaceID: ledger.spaceID.rawValue, budgetID: lead.budgetID.rawValue)
                ) {
                    HStack(alignment: .center, spacing: 8) {
                        caption(lead, name: name, day: day)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: spoken(lead, name: name)))
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("native.overview.left")
                if !hidden {
                    Group {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: 12) { figure(lead, day: day, over: over) }
                            VStack(alignment: .leading, spacing: 4) { figure(lead, day: day, over: over) }
                        }
                        if textSize.isAccessibilitySize, let end = NativeFinancialDay.display(lead.pace.period.end) {
                            Text.shell("Until \(end.formatted(.dateTime.day().month().shown(in: locale)))")
                                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                    }
                    .accessibilityHidden(true)
                    NativeBudgetReserve(pace: lead.pace, selection: $selection)
                }
            }
            .onChange(of: lead.budgetID) { selection = nil }
        }

        @ViewBuilder private func caption(
            _ lead: NativePlanningLead, name: String, day: NativeBudgetPace.Day?
        ) -> some View {
            let over = day?.isOver ?? (lead.remaining == nil)
            let stressed = over && !hidden
            Group {
                if hidden {
                    Text(verbatim: NativeNameMask.name(name, hidden: hidden))
                } else if let date = day.flatMap({ NativeFinancialDay.display($0.day) }) {
                    Text(verbatim: [
                        Localizer(locale: locale)(over ? "Over" : "Left"),
                        date.formatted(.dateTime.day().month().shown(in: locale)),
                    ].joined(separator: " · "))
                } else {
                    Text.shell(over ? "Over in the budget: \(name)" : "Left in the budget: \(name)")
                }
            }
            .font(Font.allo(.subheadline, weight: stressed ? .medium : .regular))
            .foregroundStyle(stressed ? Color.primary : OverviewColors.secondaryLabel)
        }

        @ViewBuilder private func figure(
            _ lead: NativePlanningLead, day: NativeBudgetPace.Day?, over: Bool
        ) -> some View {
            NativeBudgetLeadFigure(lead: lead, day: day, size: .card, labeled: false)
            if day == nil, !over, let perDay = lead.perDay {
                Text.shell("\(Self.shown(perDay, locale: locale)) a day")
                    .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Color.primary)
            }
        }

        private func spoken(_ lead: NativePlanningLead, name: String) -> String {
            let localizer = Localizer(locale: locale)
            guard !hidden else { return NativeNameMask.name(name, hidden: hidden) }
            let over = lead.remaining == nil
            var parts = [over ? localizer("Over in the budget: \(name)") : localizer("Left in the budget: \(name)")]
            if let figure = lead.remaining ?? lead.pace.overBy {
                parts.append(OverviewPresentation.spoken(figure.money, estimated: figure.isEstimated, locale: locale))
            }
            if !over, let perDay = lead.perDay {
                parts.append(localizer("\(localizer.spokenMoney(perDay.money, estimated: perDay.isEstimated)) a day"))
            }
            if let end = NativeFinancialDay.display(lead.pace.period.end) {
                parts.append(localizer("Until \(end.formatted(.dateTime.day().month(.wide).shown(in: locale)))"))
            }
            return parts.joined(separator: ", ")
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
