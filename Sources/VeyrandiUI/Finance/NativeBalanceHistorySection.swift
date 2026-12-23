#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativeBalanceHistoryLoad {
        case loaded(NativeBalanceHistory, checks: Int)
        case unavailable
    }

    struct NativeBalanceHistorySection: View {
        let balance: Money?
        let currency: Currency
        let today: FinancialDate?
        let opening: AccountOpening?
        var states: [String] = []
        let load: NativeBalanceHistoryLoad?
        @State private var drawn: NativeBalanceHistoryPlot?
        @State private var old: NativeBalanceLevel?
        @State private var turn = 0
        @State private var motion: Animation?
        @State private var seenChecks: Int?
        @State private var confirmed = 0
        @State private var selection: Int?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenCover) private var cover
        @Figures private var figures

        private struct Change: Equatable {
            let history: NativeBalanceHistory?
            let figures: FigureRenderer
            let checks: Int
            let covered: Bool
        }

        private var history: NativeBalanceHistory? {
            if case .loaded(let history, _)? = load { history } else { nil }
        }

        private var checks: Int {
            if case .loaded(_, let checks)? = load { checks } else { 0 }
        }

        private var selected: NativeBalanceHistoryPoint? {
            guard !hidden, let selection, let points = drawn?.history.points, points.indices.contains(selection)
            else { return nil }
            return points[selection]
        }

        private var shown: NativeBalanceHistoryPoint? {
            balance == nil ? nil : selected ?? drawn?.history.points.last
        }

        private var notes: [String] {
            let isDeficit = !hidden && (shown?.balance ?? balance)?.isNegative == true
            return (isDeficit ? [Localizer(locale: locale)("Deficit")] : []) + states
        }

        var body: some View {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        caption
                        figure.animation(motion, value: turn).geometryGroup()
                        if !notes.isEmpty { note(notes.joined(separator: " · ")) }
                    }
                    if balance == nil {
                        if !hidden, today != nil, opening != nil {
                            note(Localizer(locale: locale)("Balance is unavailable before the opening date."))
                        }
                    } else if case .unavailable? = load {
                        note(
                            Localizer(locale: locale)("Balance history") + " · "
                                + Localizer(locale: locale)("Unavailable")
                        )
                        .accessibilityIdentifier("native.chart.balanceHistory.unavailable")
                    } else {
                        NativeBalanceLevelView(
                            plot: drawn, old: old, turn: turn, confirmed: confirmed, selection: $selection
                        )
                        .animation(motion, value: turn)
                        .geometryGroup()
                    }
                    NativeBalanceMilestones(
                        opening: opening, balance: balance, plot: balance == nil ? nil : drawn)
                }
                .padding(.vertical, 4)
            }
            .task(
                id: Change(
                    history: history, figures: figures, checks: checks, covered: cover?.isCovered == true)
            ) { await play() }
        }

        private var caption: some View {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 4) {
                    Text.shell("Balance").fontWeight(.medium)
                    if let date {
                        Text(verbatim: "·").accessibilityHidden(true)
                        date
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Balance").fontWeight(.medium)
                    date
                }
            }
            .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
            .accessibilityElement(children: .combine)
        }

        private var date: Text? {
            (shown?.day ?? today).map {
                Text.shell("As of \(NativeNetWorthHistoryText.date($0, locale: locale))")
            }
        }

        private var figure: some View {
            LumenMoneyText(
                money: shown?.balance ?? balance, currency: currency, size: .hero,
                time: stored(shown?.balance ?? balance, on: shown?.day ?? today)
            )
            .accessibilityRepresentation {
                LumenMoneyText(
                    money: selected?.balance ?? balance, currency: currency, size: .hero,
                    time: stored(selected?.balance ?? balance, on: selected?.day ?? today))
            }
            .accessibilityIdentifier("native.account.detail.balance")
        }

        private func stored(_ money: Money?, on day: FinancialDate?) -> (shown: String, spoken: String)? {
            guard let money, let time = figures.text(money, on: day, as: .level, estimated: false) else { return nil }
            let text = Localizer(locale: locale)
            return (text("\(time.shown) stored"), text("\(time.spoken) stored"))
        }

        private func note(_ text: String) -> some View {
            Text(verbatim: text).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private func play() async {
            guard let history else {
                drawn = nil
                return
            }
            let figures = figures
            let plot = await offMainActor { NativeBalanceHistoryPlot(history, figures: figures) }
            guard !Task.isCancelled else { return }
            let isChecked = checks > seenChecks ?? checks
            guard let drawn, let plot, !hidden, drawn.showsTime == plot.showsTime,
                drawn.points.last?.day == plot.points.last?.day, drawn.history != plot.history || isChecked
            else {
                show(plot)
                return
            }
            guard cover?.isCovered != true else { return }
            guard !reduceMotion else {
                show(plot, motion: Motion.settle(Motion.reduced))
                return
            }
            do { try await Task.sleep(for: Motion.long) } catch { return }
            if plot == drawn { confirmed += 1 }
            show(plot, motion: Motion.settle(Motion.long))
        }

        private func show(_ plot: NativeBalanceHistoryPlot?, motion: Animation? = nil) {
            seenChecks = checks
            guard plot != drawn else { return }
            self.motion = motion
            old = drawn?.level
            drawn = plot
            turn += 1
        }
    }

    private struct NativeBalanceMilestones: View {
        let opening: AccountOpening?
        let balance: Money?
        let plot: NativeBalanceHistoryPlot?
        @Environment(\.amountsHidden) private var hidden

        private var lowest: NativeBalanceHistory.Row? {
            guard !hidden, let history = plot?.history, let row = history.lowest, let latest = history.latest,
                let opening = history.opening, row.balance.amount < latest.balance.amount,
                row.balance.amount < opening.balance.amount
            else { return nil }
            return row
        }

        private var isLevel: Bool {
            guard !hidden, let opening else { return false }
            guard let plot else { return balance == opening.amount }
            return plot.level.steps.count == 1 && plot.history.points.allSatisfy { $0.balance == opening.amount }
        }

        var body: some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 24) { milestones }.fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading, spacing: 12) { milestones }
            }
        }

        @ViewBuilder private var milestones: some View {
            if let opening {
                NativeBalanceMilestone(
                    title: "Opening balance", money: opening.amount, day: opening.date, showsAmount: !isLevel,
                    identifier: "native.account.detail.opening")
            }
            if let lowest {
                NativeBalanceMilestone(
                    title: "Lowest balance", money: lowest.balance, day: lowest.day, showsAmount: true,
                    identifier: "native.chart.balanceHistory.lowest")
            }
        }
    }

    private struct NativeBalanceMilestone: View {
        let title: LocalizedStringKey
        let money: Money
        let day: FinancialDate
        let showsAmount: Bool
        let identifier: String
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell(title).font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                if showsAmount {
                    OverviewAmount(money: money, time: figures.text(money, on: day, as: .level, estimated: false))
                }
                Text(verbatim: NativeNetWorthHistoryText.date(day, locale: locale))
                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(identifier)
        }
    }
#endif
