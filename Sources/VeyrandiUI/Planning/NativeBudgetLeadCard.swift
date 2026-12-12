#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetLeadCard<Action: View, Extra: View>: View {
        let lead: NativePlanningLead
        let name: String
        @ViewBuilder let action: Action
        @ViewBuilder let extra: Extra
        @State private var selection: Int?

        private var day: NativeBudgetPace.Day? {
            selection.flatMap { lead.pace.days.indices.contains($0) ? lead.pace.days[$0] : nil }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NativeBudgetLeadHeader(name: name, lead: lead) { action }
                NativeBudgetLeadFigure(lead: lead, day: day)
                NativePlanningLeadSentence(lead: lead, selected: day)
                NativeBudgetReserve(pace: lead.pace, selection: $selection)
                if let day {
                    NativeBudgetReserveReadout(pace: lead.pace, day: day, today: lead.through)
                } else {
                    NativeBudgetEvenPaceLine(pace: lead.pace)
                }
                extra
            }
            .padding(.vertical, 4)
            .lumenHeroHandOff()
        }
    }

    struct NativeBudgetLeadHeader<Action: View>: View {
        let name: String
        var lead: NativePlanningLead?
        @ViewBuilder let action: Action
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            HStack(alignment: .center, spacing: 8) {
                if let lead, let ledger {
                    NavigationLink(
                        value: ShellRoute.budget(
                            root: .planning, spaceID: ledger.spaceID.rawValue, budgetID: lead.budgetID.rawValue)
                    ) {
                        HStack(spacing: 8) {
                            title
                            Image(systemName: "chevron.forward").font(.footnote).foregroundStyle(Lumen.secondaryInk)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .navigationLinkIndicatorVisibility(.hidden)
                    .accessibilityLabel(Text(verbatim: label(lead)))
                    .accessibilityIdentifier("native.budget.row." + lead.budgetID.rawValue.uuidString)
                } else {
                    title
                    Spacer(minLength: 8)
                }
                action
            }
        }

        private var title: some View {
            Text(verbatim: name).font(.headline).foregroundStyle(Color.primary)
                .accessibilityAddTraits(.isHeader)
        }

        private func label(_ lead: NativePlanningLead) -> String {
            guard !hidden, let amount = lead.remaining ?? lead.pace.overBy else { return name }
            let over = lead.remaining == nil
            let hours = figures.basis.flatMap { lead.pace.shownTime(in: $0, today: lead.through)?.left }
            let time = NativeBudgetPaceText.status(
                hours, money: NativeBudgetPaceText.signed(amount, over: over),
                estimated: amount.isEstimated, figures: figures)
            let status =
                over
                ? NativeBudgetPaceText.over(amount, locale: locale, spoken: true)
                : NativeBudgetPaceText.left(amount, locale: locale, spoken: true)
            return name + ", " + (time?.spoken ?? status)
        }
    }

    struct NativeBudgetLeadFigure: View {
        let lead: NativePlanningLead
        var day: NativeBudgetPace.Day?
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var timeLeft: ExactRational? {
            guard let basis = figures.basis else { return nil }
            guard let day else { return lead.pace.shownTime(in: basis, today: lead.through)?.left }
            return lead.pace.shownTime(in: basis, today: lead.through, after: day)?.left
        }
        private var isOver: Bool { day?.isOver ?? (lead.remaining == nil) }
        private var figure: NativeBudgetFigure? {
            day.flatMap { lead.pace.margin(after: $0) } ?? lead.remaining ?? lead.pace.overBy
        }
        private var time: (shown: String, spoken: String)? {
            figures.text(
                FigureEntry(
                    hours: timeLeft, money: NativeBudgetPaceText.signed(figure, over: isOver), as: .cost))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                if !hidden {
                    HStack(spacing: 4) {
                        if isOver {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundStyle(OverviewColors(palette: palette).negative)
                                .accessibilityHidden(true)
                        }
                        Text.shell(isOver ? "Over" : "Remaining")
                        if let date = day.flatMap({ NativeFinancialDay.display($0.day) }) {
                            Text(verbatim: "·").accessibilityHidden(true)
                            Text(date, format: .dateTime.day().month().locale(locale))
                        }
                    }
                    .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                }
                if let figure {
                    LumenMoneyText(money: figure.money, size: .hero, estimated: figure.isEstimated, time: time)
                        .accessibilityIdentifier("native.planning.lead.remaining")
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    struct NativeBudgetEvenPaceLine: View {
        let pace: NativeBudgetPace
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures

        var body: some View {
            if !hidden, !pace.isOver, let even = pace.even, let amount = even.amount {
                Group {
                    if textSize.isAccessibilitySize {
                        stacked(amount, even.status)
                    } else {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                evenText(amount).fixedSize()
                                Spacer(minLength: 8)
                                aheadText(even.status).fixedSize()
                            }
                            stacked(amount, even.status)
                        }
                    }
                }
                .font(.subheadline).monospacedDigit()
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.planning.lead.evenPace")
            }
        }

        private func stacked(_ amount: NativeBudgetFigure, _ status: NativeBudgetEvenPace.Status) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                evenText(amount)
                aheadText(status)
            }
        }

        private var times: (even: ExactRational, ahead: ExactRational?)? {
            guard let today = pace.today else { return nil }
            return figures.basis.flatMap { pace.evenTime(in: $0, today: today) }
        }

        private func evenText(_ amount: NativeBudgetFigure) -> some View {
            let localizer = Localizer(locale: locale)
            let time = times.flatMap {
                figures.text(
                    FigureEntry(
                        hours: $0.even, money: amount.exact.value, as: .level, estimated: amount.isEstimated,
                        phrase: true))
            }
            let shown = time.map { localizer("Even pace: \($0.shown)") }
            let spoken = time.map { localizer("Even pace: \($0.spoken)") }
            return Text(verbatim: shown ?? NativeBudgetPaceText.evenPace(amount, locale: locale))
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityLabel(
                    Text(verbatim: spoken ?? NativeBudgetPaceText.evenPace(amount, locale: locale, spoken: true)))
        }

        @ViewBuilder private func aheadText(_ status: NativeBudgetEvenPace.Status) -> some View {
            if case .ahead(let excess) = status {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(Lumen.warning)
                        .accessibilityHidden(true)
                    let localizer = Localizer(locale: locale)
                    let excessTime = times?.ahead.flatMap {
                        figures.text(
                            FigureEntry(
                                hours: $0, money: excess.exact.value, as: .level, estimated: excess.isEstimated,
                                phrase: true))
                    }
                    Text(
                        verbatim: excessTime.map { localizer("Ahead of even pace by \($0.shown)") }
                            ?? NativeBudgetPaceText.ahead(excess, locale: locale)
                    ).foregroundStyle(Color.primary)
                        .accessibilityLabel(
                            Text(
                                verbatim: excessTime.map { localizer("Ahead of even pace by \($0.spoken)") }
                                    ?? NativeBudgetPaceText.ahead(excess, locale: locale, spoken: true)))
                }
            }
        }
    }

    struct NativeBudgetLeadLoading: View {
        let name: String

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NativeBudgetLeadHeader(name: name) { EmptyView() }
                ProgressView().frame(maxWidth: .infinity, minHeight: 120)
                    .accessibilityIdentifier("native.planning.lead.loading")
            }
            .padding(.vertical, 4)
        }
    }
#endif
