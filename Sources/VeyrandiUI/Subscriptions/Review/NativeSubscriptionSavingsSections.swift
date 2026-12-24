#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionSavingsSections: View {
        let model: NativeSubscriptionReviewModel
        let names: NativeSubscriptionNames
        let accounts: [Account]
        let today: FinancialDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            ForEach(model.overlaps, id: \.kind) { overlap in
                Section {
                    ForEach(overlap.lines, id: \.subscription) { line in
                        row {
                            Text(verbatim: names.name(line.name))
                        } amounts: {
                            if line.monthly == nil {
                                Text.shell("No price").foregroundStyle(Lumen.secondaryInk)
                            } else {
                                NativeSubscriptionPeriodCost(money: line.monthly, today: today, suffix: "each month")
                            }
                        }
                    }
                } header: {
                    Text.shell("Overlap: \(Text.shell(overlap.kind.label))")
                }
            }
            if !model.exposure.isEmpty {
                Section {
                    ForEach(model.exposure, id: \.account) { group in exposure(group) }
                } header: {
                    Text.shell("Paid from")
                }
            }
        }

        private func exposure(_ group: SubscriptionExposure) -> some View {
            row {
                VStack(alignment: .leading, spacing: 2) {
                    if let id = group.account, let account = accounts.first(where: { $0.id == id }) {
                        Text(verbatim: names.name(account.name))
                    } else {
                        Text.shell("No paying account")
                    }
                    Text.shell("\(group.lines.count) subscriptions").font(Font.allo(.footnote))
                        .foregroundStyle(Lumen.secondaryInk)
                    if group.unpriced > 0 {
                        Text.shell("\(group.unpriced) without a price are left out.").font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk)
                    }
                }
            } amounts: {
                if !hidden {
                    ForEach(group.monthlyTotals, id: \.currency.code) { total in
                        NativeSubscriptionPeriodCost(money: total, today: today, suffix: "each month")
                    }
                }
            }
        }

        private func row(
            @ViewBuilder _ label: () -> some View, @ViewBuilder amounts: () -> some View
        ) -> some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            return layout {
                label()
                if !textSize.isAccessibilitySize { Spacer(minLength: 0) }
                VStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) { amounts() }
                    .layoutPriority(1)
            }
            .accessibilityElement(children: .combine)
        }
    }

    struct NativeSubscriptionSavings: View {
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
                    VStack(alignment: .leading, spacing: 0) { rows(layout) }
                        .geometryGroup()
                        .transition(.reviewStep(reduceMotion: reduceMotion))
                }
            }
        }

        @ViewBuilder private func rows(_ layout: AnyLayout) -> some View {
            ForEach(lines, id: \.subscription) { line in
                layout {
                    layout {
                        Text(verbatim: names.name(line.name))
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
            .padding(.trailing, -12)
            .accessibilityLabel(
                Text(verbatim: "\(Localizer(locale: locale)("Actions")), \(names.name(line.name))")
            )
            .accessibilityIdentifier("native.subscription.couldSave.actions")
        }
    }
#endif
