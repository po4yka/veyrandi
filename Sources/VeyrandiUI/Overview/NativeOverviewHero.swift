#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Cash flow hero of the Overview (docs/design/overview-visual-foundation.md, widget 1). The lead hero is
    /// on the open page over the aurora, with no plate; a hero in the page flow sits on its card. The words, the
    /// actions, and the accessible label come from `DifferenceCardContent`, as in the Difference card.
    struct NativeOverviewHero: View {
        let summary: DifferenceSummary
        let snapshot: NativeOverviewSnapshot
        let surface: DifferenceCardSurface
        let onIntent: (DifferenceCardIntent) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.dynamicTypeSize) private var textSize
        // The loading placeholders grow with the text that they stand for, so the hero keeps its height on load.
        @ScaledMetric(relativeTo: .caption) private var captionLine: CGFloat = 14
        @ScaledMetric(relativeTo: .largeTitle) private var figureLine: CGFloat = 60
        @ScaledMetric(relativeTo: .title3) private var sentenceLine: CGFloat = 18
        /// The space from the top of the arch to the caption and from its sides to the figure, and the widest
        /// caption line that fits under the shoulders of the arch.
        @ScaledMetric(relativeTo: .caption) private var haloCrown: CGFloat = 28
        private let haloInset: CGFloat = 24
        private let haloCaption: CGFloat = 224

        /// The lead hero at a standard text size: the arc is an arch around the caption and the figure.
        private var halo: Bool { surface == .lead && !textSize.isAccessibilitySize }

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
                if halo { haloBody(content) } else { stackBody(content) }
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
            .modifier(HeroSurface(lead: surface == .lead))
            .transaction(value: summary.isHidden) { transaction in
                transaction.animation = summary.isHidden || reduceMotion ? nil : Motion.fade
            }
            .transaction { transaction in
                if reduceMotion { transaction.animation = nil }
            }
        }

    }

    // MARK: Layouts

    extension NativeOverviewHero {
        /// The halo: the caption and the figure under the arch, the names of its two ends, then the summary text.
        /// The arch shows in each state, so the hero keeps its height; it has light only with complete totals.
        fileprivate func haloBody(_ content: DifferenceCardContent) -> some View {
            VStack(alignment: .leading, spacing: 14) {
                NativeOverviewHeroFlow(
                    flow: content.state == .loading ? nil : flow, query: snapshot.query, mood: content.lumenMood,
                    amounts: showsAmounts(content), form: .halo, onOpen: { onIntent(.openDetail) },
                    inner: {
                        // The button has the size of its text, so the arch stays out of its frame; the area
                        // around it opens the detail too.
                        summaryButton(content) {
                            VStack(spacing: 2) {
                                caption(content).frame(maxWidth: haloCaption)
                                // The line height of the figure, so a state word keeps the height of the arch.
                                figure(content).frame(minHeight: figureLine * 1.25)
                            }
                            .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, haloInset).padding(.top, haloCrown).padding(.bottom, 4)
                        .frame(maxWidth: .infinity)
                    }
                )
                // A wide window keeps the arch the size of a phone hero.
                .frame(maxWidth: 420)
                // The summary button speaks this text; here it repeats for sight and touch only.
                text(content)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture { onIntent(.openDetail) }
                    .contextMenu { menu(content) }
                    .accessibilityHidden(true)
            }
        }

        /// The stack: the caption, the figure, and the summary text, then the arc as a band with its names.
        fileprivate func stackBody(_ content: DifferenceCardContent) -> some View {
            VStack(alignment: .leading, spacing: 14) {
                summaryButton(content) {
                    VStack(alignment: .leading, spacing: 10) {
                        caption(content)
                        figure(content)
                        text(content)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if content.state == .loading {
                    // The height of the arc and its legend, so the hero keeps its height on load.
                    LumenPlaceholder(height: 10).padding(.top, 22).padding(.bottom, 52)
                } else if let flow {
                    NativeOverviewHeroFlow(
                        flow: flow, query: snapshot.query, mood: content.lumenMood, amounts: showsAmounts(content),
                        form: .band, onOpen: { onIntent(.openDetail) }, inner: { EmptyView() }
                    )
                    .transition(.opacity)
                }
            }
        }

        /// A sentence without the amounts of the two sides: the names under the arc show them.
        private func showsAmounts(_ content: DifferenceCardContent) -> Bool {
            !content.sentences.contains { if case .flow = $0 { true } else { false } }
        }

        /// The one button of the summary: it opens the detail, speaks the whole summary, and keeps the actions.
        private func summaryButton(
            _ content: DifferenceCardContent, @ViewBuilder label: () -> some View
        ) -> some View {
            Button {
                onIntent(.openDetail)
            } label: {
                label().contentShape(Rectangle())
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
            .contextMenu { menu(content) }
        }

        private func menu(_ content: DifferenceCardContent) -> some View {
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

        @ViewBuilder private func caption(_ content: DifferenceCardContent) -> some View {
            if content.state == .loading {
                LumenPlaceholder(width: min(captionLine * 11, 200), height: captionLine)
            } else {
                content.captionText
            }
        }

        /// The figure with its motion: a new sign, currency, or state crossfades; a new value rolls its digits.
        private func figure(_ content: DifferenceCardContent) -> some View {
            figureContent(content)
                .id(content.motionIdentity)
                .transition(.opacity)
                .frostOnShow(hidden: hidden)
                .animation(reduceMotion ? nil : Motion.settle(), value: content.hero)
                .lumenHeroFigureRoll(trigger: snapshot.query.period)
        }

        @ViewBuilder private func text(_ content: DifferenceCardContent) -> some View {
            if content.state == .loading {
                loadingText
            } else {
                DifferenceCardText(content: content, size: surface == .lead ? .lead : .card)
            }
        }

    }

    // MARK: Parts

    extension NativeOverviewHero {
        @ViewBuilder private func figureContent(_ content: DifferenceCardContent) -> some View {
            switch content.hero {
            case .value(let money):
                LumenMoneyText(
                    money: money, size: surface == .lead ? .hero : .card, signed: true,
                    estimated: content.state == .estimate)
            case .hidden(let currency):
                LumenMoneyText(money: nil, currency: currency, size: surface == .lead ? .hero : .card)
            case .word(let word):
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    if let glyph = Self.attentionGlyph(content.state) {
                        Image(systemName: glyph)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(Lumen.warning)
                            .accessibilityHidden(true)
                    }
                    Text(verbatim: word)
                        .font(VeyrandiTypography.font(surface == .lead ? .stateWordLead : .stateWord))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            case .placeholder:
                LumenPlaceholder(
                    width: min(figureLine * 4, 260), height: surface == .lead ? figureLine : figureLine * 0.65)
            }
        }

        /// A state that asks the person to act shows a warning mark before its word; a calm state shows the word only.
        private static func attentionGlyph(_ state: DifferenceCardContent.State) -> String? {
            switch state {
            case .error: "exclamationmark.triangle.fill"
            case .incomplete: "exclamationmark.circle.fill"
            case .values, .estimate, .empty, .future, .loading: nil
            }
        }

        /// The summary text while it loads: lines of the sentence width with the loading band.
        private var loadingText: some View {
            VStack(alignment: .leading, spacing: 9) {
                ForEach([1.0, 0.86, 0.6], id: \.self) { fraction in
                    Color.clear.frame(height: sentenceLine)
                        .overlay(alignment: .leading) {
                            GeometryReader { proxy in
                                LumenPlaceholder(width: proxy.size.width * fraction, height: sentenceLine)
                            }
                        }
                }
            }
        }

        /// The month totals, only when they are complete, the amounts show, and one side is not zero.
        private var flow: NativeOverviewHeroTotals? { Self.flow(of: snapshot, hidden: hidden) }

        /// The Cash flow readout repeats the month totals only when the hero cannot show them.
        static func showsFlow(of snapshot: NativeOverviewSnapshot, hidden: Bool) -> Bool {
            flow(of: snapshot, hidden: hidden) != nil
        }

        private static func flow(
            of snapshot: NativeOverviewSnapshot, hidden: Bool
        ) -> NativeOverviewHeroTotals? {
            guard !hidden, let report = snapshot.report.value, report.flowTotalsComplete,
                let income = OverviewPresentation.money(report.totals.income),
                let spending = OverviewPresentation.money(report.totals.netSpending),
                !(income.amount.isZero && spending.amount.isZero),
                !spending.amount.isNegative
            else { return nil }
            return NativeOverviewHeroTotals(
                income: income, spending: spending,
                incomeEstimated: snapshot.overviewEstimate(report.totals.income),
                spendingEstimated: snapshot.overviewEstimate(report.totals.netSpending))
        }
    }

    /// The lead hero sits on the open page over the aurora: no plate and no card. As it leaves the top of the
    /// screen it falls back, slows, and fades, so the first card rises over it. Reduce Motion keeps the fade only;
    /// an accessibility text size keeps the hero as it is. A hero in the page flow sits on the card of its block.
    private struct HeroSurface: ViewModifier {
        let lead: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        func body(content: Content) -> some View {
            if lead {
                let large = textSize.isAccessibilitySize
                let moves = !reduceMotion && !large
                content
                    .padding(.horizontal, 4).padding(.bottom, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .scrollTransition(.interactive, axis: .vertical) { view, phase in
                        let leaving = phase == .topLeading ? -phase.value : 0
                        return
                            view
                            // At an accessibility text size the hero is taller than the screen, so it never dims.
                            .opacity(large ? 1 : 1 - 0.55 * leaving)
                            .scaleEffect(moves ? 1 - 0.06 * leaving : 1, anchor: .bottom)
                            .offset(y: moves ? LumenHeroMotion.handOff * leaving : 0)
                            .blur(radius: moves ? 6 * leaving : 0)
                    }
            } else {
                content
            }
        }
    }
#endif
