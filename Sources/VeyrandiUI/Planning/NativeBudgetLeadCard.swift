#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetLeadCard<Action: View, Extra: View>: View {
        let lead: NativePlanningLead
        let name: String
        let shares: NativeBudgetBarShares?
        @ViewBuilder let action: Action
        @ViewBuilder let extra: Extra

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NativeBudgetLeadHeader(name: name) { action }
                NativeBudgetLeadFigure(lead: lead)
                NativePlanningLeadSentence(lead: lead)
                if let shares { NativeBudgetBar(shares: shares, style: .lead) }
                NativeBudgetPaceChart(pace: lead.pace, showsReadout: false)
                NativeBudgetEvenPaceLine(pace: lead.pace)
                extra
            }
            .padding(.vertical, 4)
        }
    }

    struct NativeBudgetLeadHeader<Action: View>: View {
        let name: String
        @ViewBuilder let action: Action

        var body: some View {
            HStack(alignment: .center, spacing: 8) {
                Text(verbatim: name).font(.headline).foregroundStyle(Color.primary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                action
            }
        }
    }

    struct NativeBudgetLeadFigure: View {
        let lead: NativePlanningLead
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden

        private var figure: NativeBudgetFigure? { lead.remaining ?? lead.pace.overBy }

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                if !hidden {
                    HStack(spacing: 4) {
                        if lead.remaining == nil {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundStyle(OverviewColors(palette: palette).negative)
                                .accessibilityHidden(true)
                        }
                        Text.shell(lead.remaining == nil ? "Over" : "Remaining")
                    }
                    .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                }
                if let figure {
                    LumenMoneyText(money: figure.money, size: .hero, estimated: figure.isEstimated)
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

        private func evenText(_ amount: NativeBudgetFigure) -> some View {
            Text(verbatim: NativeBudgetPaceText.evenPace(amount, locale: locale))
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityLabel(Text(verbatim: NativeBudgetPaceText.evenPace(amount, locale: locale, spoken: true)))
        }

        @ViewBuilder private func aheadText(_ status: NativeBudgetEvenPace.Status) -> some View {
            if case .ahead(let excess) = status {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(Lumen.warning)
                        .accessibilityHidden(true)
                    Text(verbatim: NativeBudgetPaceText.ahead(excess, locale: locale)).foregroundStyle(Color.primary)
                        .accessibilityLabel(
                            Text(verbatim: NativeBudgetPaceText.ahead(excess, locale: locale, spoken: true)))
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
