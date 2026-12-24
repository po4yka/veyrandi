#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionSavingsSections: View {
        let model: NativeSubscriptionReviewModel
        let accounts: [Account]
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var lifecycle: SubscriptionLifecycleRoute?
        @Figures private var figures

        var body: some View {
            if !model.couldSave.isEmpty {
                Section {
                    ForEach(model.couldSave, id: \.subscription) { line in
                        row(line.name, amount: line.yearly, suffix: "each year")
                            .swipeActions { actions(line.subscription) }
                            .contextMenu { actions(line.subscription) }
                    }
                } header: {
                    Text.shell("Could save")
                } footer: {
                    Text.shell("Subscriptions that you do not use, with their yearly cost.")
                }
                .sheet(item: $lifecycle) { route in
                    NativeSubscriptionLifecycleForm(original: route.original, choice: route.choice, day: route.day)
                }
            }
            ForEach(model.overlaps, id: \.kind) { overlap in
                Section {
                    ForEach(overlap.lines, id: \.subscription) { line in
                        row(line.name, amount: line.monthly, suffix: "each month")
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
            if !model.reminders.isEmpty {
                Section {
                    ForEach(model.reminders.prefix(10)) { reminder in
                        LabeledContent {
                            Text(verbatim: text.day(reminder.remindOn)).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text(verbatim: reminder.name)
                            Text.shell("Charge on \(text.day(reminder.charge))")
                        }
                    }
                } header: {
                    Text.shell("Reminders")
                } footer: {
                    Text.shell("The planned reminder days of the next 60 days. Change them on each subscription.")
                }
            }
        }

        private var text: NativeSubscriptionReviewText { .init(locale: locale, hidden: hidden) }

        private func row(_ name: String, amount: Money?, suffix: LocalizedStringKey) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let amount {
                    HStack(spacing: 4) {
                        price(amount)
                        Text.shell(suffix)
                    }
                } else {
                    Text.shell("No price")
                }
            } label: {
                Text(verbatim: name)
            }
        }

        @ViewBuilder private func price(_ amount: Money) -> some View {
            let today = ledger.financialDay(referenceDate)
            if let today, let time = figures.text(amount, on: today, as: .cost, estimated: false) {
                Text(verbatim: time.shown).monospacedDigit().accessibilityLabel(Text(verbatim: time.spoken))
            } else {
                Text(verbatim: text.money(amount)).monospacedDigit()
            }
        }

        private func exposure(_ group: SubscriptionExposure) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                if let id = group.account, let account = accounts.first(where: { $0.id == id }) {
                    Text(verbatim: account.name).font(Font.allo(.body, weight: .medium))
                } else {
                    Text.shell("No paying account").font(Font.allo(.body, weight: .medium))
                }
                Text.shell("\(group.lines.count) subscriptions").font(Font.allo(.footnote))
                if !hidden {
                    ForEach(group.monthlyTotals, id: \.currency.code) { total in
                        HStack(spacing: 4) {
                            price(total)
                            Text.shell("each month")
                        }
                        .font(Font.allo(.subheadline))
                    }
                }
                if group.unpriced > 0 {
                    Text.shell("\(group.unpriced) without a price are left out.").font(Font.allo(.footnote))
                }
            }
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private func actions(_ id: EntityID<Subscription>) -> some View {
            if let plan = ledger.book?.planning.subscriptions.first(where: { $0.subscription.id == id }),
                plan.subscription.metadata.state.isActive, let day = ledger.financialDay(referenceDate)
            {
                Button {
                    lifecycle = .init(original: plan, choice: .pause, day: day)
                } label: {
                    Text.shell("Pause")
                }
                .tint(ShellTint.solid(for: palette))
                .accessibilityIdentifier("native.subscription.couldSave.pause")
                Button(role: .destructive) {
                    lifecycle = .init(original: plan, choice: .cancel, day: day)
                } label: {
                    Text.shell("Cancel subscription")
                }
                .tint(ShellTint.destructive)
                .accessibilityIdentifier("native.subscription.couldSave.cancel")
            }
        }
    }
#endif
