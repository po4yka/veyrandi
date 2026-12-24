#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionReviewCard: View {
        let model: NativeSubscriptionReviewModel
        let names: NativeSubscriptionNames
        let today: FinancialDate
        let answering: EntityID<Subscription>?
        let failed: EntityID<Subscription>?
        let saves: Int
        @Binding var selection: EntityID<Subscription>?
        let answer: (NativeSubscriptionUsage, Bool) -> Void
        let close: (EntityID<Subscription>, SubscriptionLifecycleChoice) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.layoutDirection) private var direction
        @AccessibilityFocusState private var focused: EntityID<Subscription>?
        @AccessibilityFocusState private var headingFocused: Bool

        private var usages: [NativeSubscriptionUsage] { names.ordered(model.usages, by: \.id) }
        private var unused: [SubscriptionCostLine] { names.ordered(model.couldSave, by: \.subscription) }

        private var current: NativeSubscriptionUsage? {
            usages.first { $0.id == selection } ?? usages.question(after: nil)
        }

        private var beads: [NativeSubscriptionBead] {
            let asked = current.map { $0.answer == .notUsed ? [] : [$0.cost] } ?? []
            return NativeSubscriptionBead.string(asked, on: .question)
                + NativeSubscriptionBead.string(unused, on: .savings)
        }

        var body: some View {
            let current = self.current
            VStack(alignment: .leading, spacing: 16) {
                heading
                NativeSubscriptionReviewSteps(
                    usages: usages, names: names, current: current?.id
                ) { id in
                    withAnimation(reduceMotion ? nil : Motion.settle(Motion.long)) {
                        selection = selection == id ? nil : id
                    }
                }
                if let current { question(current).transition(.reviewStep(reduceMotion: reduceMotion)) }
                if current != nil || !unused.isEmpty {
                    if current != nil { Divider().transition(.reviewStep(reduceMotion: reduceMotion)) }
                    NativeSubscriptionSavings(
                        totals: model.couldSaveTotals, lines: unused, names: names, today: today, close: close)
                }
            }
            .padding(.vertical, 8)
            .backgroundPreferenceValue(NativeSubscriptionThreadKey.self) { threads in
                NativeSubscriptionBeads(beads: beads, threads: threads, moving: answering)
            }
            .pinnedToRowTop()
            .onChange(of: saves) {
                if let current { focused = current.id } else { headingFocused = true }
            }
        }

        private func plain(_ count: Int) -> String { count.formatted(.number.locale(locale)) }

        private var heading: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            return layout {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if current != nil {
                        Text.shell("Still using this?").transition(.reviewStep(reduceMotion: reduceMotion))
                    } else {
                        Image(systemName: "checkmark.circle").accessibilityHidden(true)
                            .transition(reduceMotion ? .opacity : AnyTransition(.symbolEffect(.drawOn)))
                        if let next = model.nextQuestion {
                            let day = NativeSubscriptionReviewText(locale: locale, hidden: false).day(next)
                            Text.shell("Next question on \(day)")
                                .transition(.reviewStep(reduceMotion: reduceMotion))
                        }
                    }
                }
                if !textSize.isAccessibilitySize { Spacer(minLength: 0) }
                Text.shell("\(plain(model.answered)) of \(plain(model.usages.count))")
                    .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(model.answered)))
            }
            .font(Font.allo(.body, weight: .medium))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($headingFocused)
        }

        @ViewBuilder private func question(_ usage: NativeSubscriptionUsage) -> some View {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: names.name(usage.id, usage.cost.name)).font(Font.allo(.title2, weight: .medium))
                            .fixedSize(horizontal: false, vertical: true)
                        if usage.cost.yearly == nil {
                            Text.shell("No price").foregroundStyle(Lumen.secondaryInk)
                            if !textSize.isAccessibilitySize { Text(verbatim: " ").accessibilityHidden(true) }
                        } else {
                            NativeSubscriptionPeriodCost(
                                money: usage.cost.yearly, today: today, suffix: "each year", prominent: true)
                            NativeSubscriptionPeriodCost(money: usage.cost.monthly, today: today, suffix: "each month")
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                    .accessibilityFocused($focused, equals: usage.id)
                    .id(usage.id)
                    .transition(
                        .reviewStep(
                            .offset(x: direction == .rightToLeft ? -24 : 24).combined(with: .opacity),
                            reduceMotion: reduceMotion))
                }
                NativeSubscriptionThreadSpace(thread: .question)
                HStack(spacing: 12) {
                    choice("No", usage, inUse: false)
                    choice("Yes", usage, inUse: true)
                }
                Text.shell("The answer does not cancel the subscription.")
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                if failed == usage.id {
                    Text.shell("Could not save the answer. Try again.").font(Font.allo(.footnote))
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.subscription.usage.\(usage.id.rawValue.uuidString)")
        }

        private func choice(_ title: LocalizedStringKey, _ usage: NativeSubscriptionUsage, inUse: Bool) -> some View {
            let chosen = usage.answer == (inUse ? .inUse : .notUsed)
            return Button {
                answer(usage, inUse)
            } label: {
                HStack(spacing: 8) {
                    if chosen { Image(systemName: "checkmark").accessibilityHidden(true) }
                    Text.shell(title)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .accessibilityAddTraits(chosen ? .isSelected : [])
            .accessibilityIdentifier("native.subscription.usage.\(inUse ? "yes" : "no")")
        }
    }

    struct NativeSubscriptionThreadSpace: View {
        let thread: NativeSubscriptionThread

        var body: some View {
            Color.clear.frame(height: NativeSubscriptionThread.height)
                .anchorPreference(key: NativeSubscriptionThreadKey.self, value: .bounds) { [thread: $0] }
                .transaction { $0.animation = nil }
                .accessibilityHidden(true)
        }
    }

    struct NativeSubscriptionPeriodCost: View {
        let money: Money?
        let today: FinancialDate
        let suffix: LocalizedStringKey
        var prominent = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let value = money.map(NativeChartValue.plotted) ?? 0
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                NativeSubscriptionCostAmount(money: money, today: today, prominent: prominent)
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: value))
                    .animation(reduceMotion ? Motion.fade : Motion.settle(Motion.long), value: value)
                Text.shell(suffix).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    private struct NativeSubscriptionReviewSteps: View {
        let usages: [NativeSubscriptionUsage]
        let names: NativeSubscriptionNames
        let current: EntityID<Subscription>?
        let choose: (EntityID<Subscription>) -> Void
        @State private var scrolled: EntityID<Subscription>?

        var body: some View {
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(usages) { usage in
                        NativeSubscriptionReviewStep(
                            usage: usage, name: names.name(usage.id, usage.cost.name),
                            mark: names.mark(usage.id, usage.cost.name), selected: usage.id == current
                        ) {
                            choose(usage.id)
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollPosition(id: $scrolled, anchor: .center)
            .padding(.horizontal, -NativeSubscriptionReviewStep.inset)
            .onChange(of: current, initial: true) { _, id in if let id { scrolled = id } }
        }
    }

    private struct NativeSubscriptionReviewStep: View {
        static let inset: CGFloat = 6
        let usage: NativeSubscriptionUsage
        let name: String
        let mark: String
        let selected: Bool
        let action: () -> Void
        @Environment(\.nativePalette) private var palette
        @NativeSubscriptionPaint private var paint
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.layoutDirection) private var direction
        @ScaledMetric(relativeTo: .subheadline) private var side: CGFloat = 32

        private var ink: Color { OverviewColors(palette: palette).ink }
        private var track: Color { ink.opacity(NativeChartStyle.trackOpacity(scheme)) }

        private var state: LocalizedStringKey {
            switch usage.answer {
            case .open: "Not answered"
            case .inUse: "In use"
            case .notUsed: "Not used"
            }
        }

        var body: some View {
            Button(action: action) {
                Text(verbatim: mark).font(Font.allo(.subheadline, weight: .medium))
                    .foregroundStyle(selected ? AnyShapeStyle(BackgroundStyle()) : AnyShapeStyle(Lumen.secondaryInk))
                    .frame(width: side, height: side)
                    .background(selected ? ink : usage.answer == .open ? .clear : track, in: .circle)
                    .overlay {
                        if !selected, usage.answer == .open {
                            Circle().strokeBorder(
                                paint.ink.opacity(paint.dim),
                                style: .init(lineWidth: paint.weight(), dash: LumenThreadPaint.dash))
                        }
                    }
                    .overlay(alignment: .bottomTrailing) { badge }
                    .padding(Self.inset)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: name))
            .accessibilityValue(Text.shell(state))
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("native.subscription.review.step.\(usage.id.rawValue.uuidString)")
        }

        @ViewBuilder private var badge: some View {
            if usage.answer != .open {
                Image(systemName: usage.answer == .inUse ? "checkmark.circle.fill" : "minus.circle.fill")
                    .font(Font.allo(.caption))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Lumen.card, ink)
                    .background(Lumen.card, in: .circle)
                    .offset(x: direction == .rightToLeft ? -3 : 3, y: 3)
                    .transition(reduceMotion ? .opacity : .scale(scale: Motion.menuFrom).combined(with: .opacity))
                    .accessibilityHidden(true)
            }
        }
    }

    private struct NativeSubscriptionSavings: View {
        let totals: [Money]
        let lines: [SubscriptionCostLine]
        let names: NativeSubscriptionNames
        let today: FinancialDate
        let close: (EntityID<Subscription>, SubscriptionLifecycleChoice) -> Void
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            VStack(alignment: .leading, spacing: 8) {
                layout {
                    Text.shell("Could save").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
                    if !textSize.isAccessibilitySize { Spacer(minLength: 0) }
                    VStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing, spacing: 4) {
                        ForEach(totals, id: \.currency.code) { total in
                            NativeSubscriptionPeriodCost(
                                money: total, today: today, suffix: "each year", prominent: true
                            )
                            .transition(.reviewStep(reduceMotion: reduceMotion))
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.subscription.couldSave.total")
                .geometryGroup()
                NativeSubscriptionThreadSpace(thread: .savings)
                if !lines.isEmpty {
                    VStack(alignment: .leading, spacing: 8) { rows(layout) }
                        .geometryGroup()
                        .transition(.reviewStep(reduceMotion: reduceMotion))
                }
            }
        }

        @ViewBuilder private func rows(_ layout: AnyLayout) -> some View {
            ForEach(lines, id: \.subscription) { line in
                layout {
                    layout {
                        Text(verbatim: names.name(line.subscription, line.name))
                        if !textSize.isAccessibilitySize { Spacer(minLength: 0) }
                        if line.yearly == nil {
                            Text.shell("No price").foregroundStyle(Lumen.secondaryInk)
                        } else {
                            NativeSubscriptionPeriodCost(money: line.yearly, today: today, suffix: "each year")
                                .layoutPriority(1)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    actions(line)
                }
                .transition(.reviewStep(reduceMotion: reduceMotion))
            }
            let unpriced = lines.count { $0.yearly == nil }
            if unpriced > 0 {
                Text.shell("\(unpriced) without a price are left out.").font(Font.allo(.footnote))
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func actions(_ line: SubscriptionCostLine) -> some View {
            Menu {
                Button {
                    close(line.subscription, .pause)
                } label: {
                    Text.shell("Pause")
                }
                .accessibilityIdentifier("native.subscription.couldSave.pause")
                Button(role: .destructive) {
                    close(line.subscription, .cancel)
                } label: {
                    Text.shell("Cancel subscription")
                }
                .accessibilityIdentifier("native.subscription.couldSave.cancel")
            } label: {
                Image(systemName: "ellipsis").frame(width: 44, height: 44).contentShape(.rect)
            }
            .padding(.vertical, -8)
            .padding(.trailing, -12)
            .accessibilityLabel(
                Text(verbatim: "\(Localizer(locale: locale)("Actions")), \(names.name(line.subscription, line.name))")
            )
            .accessibilityIdentifier("native.subscription.couldSave.actions")
        }
    }
#endif
