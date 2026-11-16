#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Cash flow hero of the Overview (docs/design/overview-visual-foundation.md, widget 1). The lead hero sits
    /// on a frosted plate over the Lumen light; a hero in the page flow sits on its card. The words, the actions,
    /// and the accessible label come from `DifferenceCardContent`, as in the Difference card.
    struct NativeOverviewHero: View {
        let summary: DifferenceSummary
        let snapshot: NativeOverviewSnapshot
        let surface: DifferenceCardSurface
        let onIntent: (DifferenceCardIntent) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativeBookWritable) private var writable
        @ScaledMetric(relativeTo: .caption) private var legendDot: CGFloat = 7

        var body: some View {
            let content = DifferenceCardContent(summary: summary, locale: locale)
            VStack(alignment: .leading, spacing: 16) {
                if surface == .page {
                    Button {
                        onIntent(.openDetail)
                    } label: {
                        LumenCardHeader(title: "Cash flow", symbol: "arrow.left.arrow.right")
                    }
                    .buttonStyle(.plain)
                }
                region(content)
                if let action = content.action, writable || action.intent != .addTransaction {
                    Button {
                        onIntent(action.intent)
                    } label: {
                        Label {
                            Text(verbatim: action.title)
                        } icon: {
                            content.image(action.glyph)
                        }
                        .font(.headline)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.capsule)
                }
            }
            .modifier(HeroSurface(lead: surface == .lead, opaque: reduceTransparency || contrast == .increased))
            .transaction(value: summary.isHidden) { transaction in
                transaction.animation = summary.isHidden || reduceMotion ? nil : Motion.fade
            }
            .transaction { transaction in
                if reduceMotion { transaction.animation = nil }
            }
        }

        private func region(_ content: DifferenceCardContent) -> some View {
            Button {
                onIntent(.openDetail)
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    if content.state == .loading {
                        LumenPlaceholder(width: 150, height: 14)
                    } else {
                        content.captionText
                    }
                    figure(content)
                        .id(content.motionIdentity)
                        .transition(.opacity)
                        .frostOnShow(hidden: hidden)
                    DifferenceCardText(content: content, size: surface == .lead ? .lead : .card)
                    if let flow, content.state != .loading {
                        flowBar(flow, amounts: !content.sentences.contains { $0.form.hasPrefix("flow") })
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.lumenPress)
            .accessibilityIdentifier("summary.difference")
            .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
            .accessibilityActions {
                ForEach(content.menu, id: \.self) { item in
                    Button {
                        onIntent(item.intent)
                    } label: {
                        Text(verbatim: item.title)
                    }
                }
            }
            .contextMenu {
                ForEach(content.menu, id: \.self) { item in
                    Button {
                        onIntent(item.intent)
                    } label: {
                        Label {
                            Text(verbatim: item.title)
                        } icon: {
                            content.image(item.glyph)
                        }
                    }
                }
            }
        }

        @ViewBuilder private func figure(_ content: DifferenceCardContent) -> some View {
            switch content.hero {
            case .value(let money):
                LumenMoneyText(money: money, size: surface == .lead ? .hero : .card, signed: true)
            case .hidden(let currency):
                LumenMoneyText(money: nil, currency: currency, size: surface == .lead ? .hero : .card)
            case .word(let word):
                Text(verbatim: word)
                    .font(VeyrandiTypography.font(surface == .lead ? .stateWordLead : .stateWord))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            case .placeholder:
                LumenPlaceholder(width: 220, height: surface == .lead ? 52 : 34)
            }
        }

        // MARK: Income and spending

        private struct Flow {
            let income: Money
            let spending: Money
            let estimated: Bool
            var incomeShare: Double {
                let sum = OverviewPresentation.geometry(income) + OverviewPresentation.geometry(spending)
                return sum > 0 ? OverviewPresentation.geometry(income) / sum : 0
            }
        }

        /// The month totals, only when they are complete, the amounts show, and one side is not zero.
        private var flow: Flow? { Self.flow(of: snapshot, hidden: hidden) }

        /// The Cash flow readout repeats the month totals only when the hero cannot show them.
        static func showsFlow(of snapshot: NativeOverviewSnapshot, hidden: Bool) -> Bool {
            flow(of: snapshot, hidden: hidden) != nil
        }

        private static func flow(of snapshot: NativeOverviewSnapshot, hidden: Bool) -> Flow? {
            guard !hidden, let report = snapshot.report.value, report.flowTotalsComplete,
                let income = OverviewPresentation.money(report.totals.income),
                let spending = OverviewPresentation.money(report.totals.netSpending),
                !(income.amount.isZero && spending.amount.isZero),
                !spending.amount.isNegative
            else { return nil }
            return Flow(
                income: income, spending: spending,
                estimated: snapshot.overviewEstimate(report.totals.income)
                    || snapshot.overviewEstimate(report.totals.netSpending))
        }

        /// The bar always shows the ratio. The amounts show under it unless the sentence already says them.
        private func flowBar(_ flow: Flow, amounts: Bool) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenSplitBar(incomeShare: flow.incomeShare)
                if amounts { flowAmounts(flow) } else { flowLegend }
            }
            .padding(.top, 4)
        }

        /// The names of the two parts of the bar, at its two ends, when the sentence already gives the amounts.
        private var flowLegend: some View {
            HStack {
                legendItem("Income", color: Lumen.income)
                Spacer(minLength: 12)
                legendItem("Spent", color: Color.primary.opacity(0.82))
            }
            .accessibilityHidden(true)
        }

        private func legendItem(_ label: LocalizedStringKey, color: Color) -> some View {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: legendDot, height: legendDot)
                Text(label, bundle: .module).font(.caption.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func flowAmounts(_ flow: Flow) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    flowSide("Income", money: flow.income, estimated: flow.estimated, income: true)
                    Spacer(minLength: 12)
                    flowSide("Spent", money: flow.spending, estimated: flow.estimated, income: false)
                }
                VStack(alignment: .leading, spacing: 6) {
                    flowSide("Income", money: flow.income, estimated: flow.estimated, income: true)
                    flowSide("Spent", money: flow.spending, estimated: flow.estimated, income: false)
                }
            }
        }

        private func flowSide(_ label: LocalizedStringKey, money: Money, estimated: Bool, income: Bool) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: income ? "arrow.down.left" : "arrow.up.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(income ? Lumen.income : Color.primary)
                    .accessibilityHidden(true)
                Text(label, bundle: .module).font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: money, size: .row, estimated: estimated)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// The lead plate: a frosted material with a sheen on its edge over the Lumen light. Reduce Transparency and
    /// Increase Contrast make it the opaque card. A hero in the page flow sits on the card of its block.
    private struct HeroSurface: ViewModifier {
        let lead: Bool
        let opaque: Bool

        func body(content: Content) -> some View {
            if lead {
                let shape = RoundedRectangle(cornerRadius: Lumen.cardRadius + 4, style: .continuous)
                content
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        if opaque {
                            shape.fill(Lumen.card)
                        } else {
                            shape.fill(.regularMaterial)
                                .overlay(shape.fill(Lumen.card.opacity(0.45)))
                        }
                    }
                    .overlay { NativeOverviewHeroSheen(cornerRadius: Lumen.cardRadius + 4) }
                    .lumenPlateShadow()
            } else {
                content
            }
        }
    }

    /// Reads the tilt in its own view, so a tilt redraws only the edge.
    private struct NativeOverviewHeroSheen: View {
        let cornerRadius: CGFloat
        @Environment(LumenTilt.self) private var tilt: LumenTilt?

        var body: some View {
            LumenSheen(tilt: tilt?.value ?? .zero, cornerRadius: cornerRadius)
        }
    }
#endif
