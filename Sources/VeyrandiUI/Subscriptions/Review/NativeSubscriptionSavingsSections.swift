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
                    ForEach(names.ordered(overlap.lines, by: \.subscription), id: \.subscription) { line in
                        row {
                            Text(verbatim: names.name(line.subscription, line.name))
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
                        Text(verbatim: account.name)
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
#endif
