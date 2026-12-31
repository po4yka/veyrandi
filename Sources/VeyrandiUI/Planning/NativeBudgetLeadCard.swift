#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            HStack(alignment: .center, spacing: 8) {
                if let lead, let ledger {
                    Button {
                        shell?.open(
                            .budget(
                                root: .planning, spaceID: ledger.spaceID.rawValue, budgetID: lead.budgetID.rawValue))
                    } label: {
                        HStack(spacing: 8) {
                            title
                            Image(systemName: "chevron.forward").font(Font.allo(.footnote)).foregroundStyle(
                                Lumen.secondaryInk)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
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
            Text(verbatim: name).font(Font.allo(.body, weight: .medium)).foregroundStyle(Color.primary)
                .accessibilityAddTraits(.isHeader)
        }

        private func label(_ lead: NativePlanningLead) -> String {
            guard !hidden, let amount = lead.remaining ?? lead.pace.overBy else { return name }
            let over = lead.remaining == nil
            let time = figures.block({ basis in
                FigureBlock(entries: [
                    NativeBudgetPaceText.margin(
                        basis.budget(lead.pace, today: lead.through)?.left,
                        money: NativeBudgetPaceText.signed(amount, over: over), estimated: amount.isEstimated)
                ])
            })?.first.map { NativeBudgetPaceText.status($0, over: over, locale: locale) }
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
        var size: LumenMoneyText.Size = .hero
        var labeled = true
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var isOver: Bool { day?.isOver ?? (lead.remaining == nil) }
        private var figure: NativeBudgetFigure? {
            day.flatMap { lead.pace.margin(after: $0) } ?? lead.remaining ?? lead.pace.overBy
        }
        private var time: (shown: String, spoken: String)? {
            figures.block({ basis in
                let left =
                    if let day {
                        basis.budget(lead.pace, today: lead.through, after: day)?.left
                    } else {
                        basis.budget(lead.pace, today: lead.through)?.left
                    }
                return FigureBlock(entries: [
                    FigureEntry(
                        hours: left, money: NativeBudgetPaceText.signed(figure, over: isOver), as: .cost,
                        estimated: figure?.isEstimated == true)
                ])
            })?.first?.text
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                if !hidden, labeled {
                    HStack(spacing: 4) {
                        if isOver {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundStyle(OverviewColors(palette: palette).negative)
                                .accessibilityHidden(true)
                        }
                        Text.shell(isOver ? "Over" : "Left")
                        if let date = day.flatMap({ NativeFinancialDay.display($0.day) }) {
                            Text(verbatim: "·").accessibilityHidden(true)
                            Text(date, format: .dateTime.day().month().shown(in: locale))
                        }
                    }
                    .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                }
                if let figure {
                    LumenMoneyText(
                        money: figure.money, size: size, estimated: figure.isEstimated, time: time,
                        ink: !labeled && isOver ? OverviewColors(palette: palette).negative : .primary
                    )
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
                let time = times(amount, even.status)
                Group {
                    if textSize.isAccessibilitySize {
                        stacked(amount, even.status, time)
                    } else {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                evenText(amount, time?.even).fixedSize()
                                Spacer(minLength: 8)
                                aheadText(even.status, time?.ahead).fixedSize()
                            }
                            stacked(amount, even.status, time)
                        }
                    }
                }
                .font(Font.allo(.subheadline)).monospacedDigit()
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.planning.lead.evenPace")
            }
        }

        private func stacked(
            _ amount: NativeBudgetFigure, _ status: NativeBudgetEvenPace.Status,
            _ time: (even: FigureTime, ahead: FigureTime?)?
        ) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                evenText(amount, time?.even)
                aheadText(status, time?.ahead)
            }
        }

        private func times(
            _ amount: NativeBudgetFigure, _ status: NativeBudgetEvenPace.Status
        ) -> (even: FigureTime, ahead: FigureTime?)? {
            guard let today = pace.today else { return nil }
            let excess: NativeBudgetFigure? = if case .ahead(let excess) = status { excess } else { nil }
            guard
                let times = figures.block({ basis in
                    guard let time = basis.even(pace, today: today) else { return nil }
                    let even = FigureEntry(
                        hours: time.even, money: amount.exact.value, as: .level, estimated: amount.isEstimated,
                        phrase: true)
                    let ahead = excess.map {
                        FigureEntry(
                            hours: time.ahead, money: $0.exact.value, as: .level, estimated: $0.isEstimated,
                            phrase: true)
                    }
                    return FigureBlock(entries: [even] + (ahead.map { [$0] } ?? []))
                })
            else { return nil }
            return (times[0], times.count > 1 ? times[1] : nil)
        }

        private func evenText(_ amount: NativeBudgetFigure, _ time: FigureTime?) -> some View {
            let localizer = Localizer(locale: locale)
            let shown = time.map { localizer("Even pace: \($0.shown)") }
            let spoken = time.map { localizer("Even pace: \($0.spoken)") }
            return Text(verbatim: shown ?? NativeBudgetPaceText.evenPace(amount, locale: locale))
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityLabel(
                    Text(verbatim: spoken ?? NativeBudgetPaceText.evenPace(amount, locale: locale, spoken: true)))
        }

        @ViewBuilder private func aheadText(_ status: NativeBudgetEvenPace.Status, _ time: FigureTime?) -> some View {
            if case .ahead(let excess) = status {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(Lumen.warning)
                        .accessibilityHidden(true)
                    let localizer = Localizer(locale: locale)
                    let excessTime = time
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
                LumenWaitBlock(chart: 265)
                    .accessibilityIdentifier("native.planning.lead.loading")
            }
            .padding(.vertical, 4)
        }
    }
#endif
