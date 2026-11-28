#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionDetail: View {
        let ownerID: EntityID<Subscription>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var editor: SubscriptionEditorRoute?
        @State private var lifecycle: SubscriptionLifecycleRoute?
        private func categoryColor(_ owner: SubscriptionPlan) -> Color? {
            guard let book = ledger.book,
                let category = NativeEntityIdentity.subscriptionCategory(owner.subscription, in: book)
            else { return nil }
            return OverviewColors.category(category.color)
        }
        private var owner: SubscriptionPlan? {
            ledger.book?.planning.subscriptions.first {
                $0.subscription.id == ownerID && $0.subscription.metadata.state.hasFinancialEffect
            }
        }
        var body: some View {
            LumenList {
                if let owner {
                    NativeTitleChip(
                        chip: .init(
                            kind: .subscription(color: hidden ? nil : categoryColor(owner)),
                            name: hidden ? Localizer(locale: locale)("Subscription") : owner.subscription.name))
                    if let today = NativeFinancialDay.current(referenceDate) {
                        NativeSubscriptionPageSections(plan: owner, today: today)
                    }
                    NativeSubscriptionFacts(plan: owner, scope: "native.subscription", calculation: calculation(owner))
                    if let day = NativeFinancialDay.from(referenceDate ?? Date()) {
                        NativeSubscriptionPriceHistorySection(plan: owner, today: day)
                    }
                    NativeSubscriptionDetailsSection(plan: owner)
                    Section {
                        if let day = endedDay(owner) {
                            Button {
                                editor = .init(original: owner, spaceID: ledger.spaceID, day: day, reactivate: true)
                            } label: {
                                Text.shell("Reactivate")
                            }
                            .buttonStyle(.actionCapsule)
                            .accessibilityIdentifier("native.subscription.reactivate")
                        }
                        if owner.subscription.metadata.state.isActive {
                            action(.pause, owner: owner); action(.resume, owner: owner)
                            if let cancel = owner.subscription.profile.cancellation, endedDay(owner) == nil {
                                if cancel.reversible { action(.keep, owner: owner) }
                            } else if endedDay(owner) == nil {
                                action(.cancel, owner: owner)
                            }
                            action(.archive, owner: owner)
                        } else if owner.subscription.metadata.state == .archived {
                            action(.restore, owner: owner)
                            action(.delete, owner: owner)
                        }
                    }
                } else {
                    Text.shell("Unavailable")
                }
            }
            .accessibilityIdentifier("native.subscription.detail")
            .navigationTitle(Text.shell("Subscription"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if let owner, owner.subscription.metadata.state.isActive {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            if let day = NativeFinancialDay.current(referenceDate) {
                                editor = .init(original: owner, spaceID: ledger.spaceID, day: day)
                            }
                        } label: {
                            Text.shell("Edit")
                        }.accessibilityIdentifier("native.subscription.edit").nativeWriteControl()
                    }
                }
            }
            .sheet(item: $editor) { route in
                NativeSubscriptionForm(
                    original: route.original, spaceID: route.spaceID, day: route.day, locale: locale,
                    start: route.start, reactivate: route.reactivate)
            }
            .sheet(item: $lifecycle) { route in
                NativeSubscriptionLifecycleForm(original: route.original, choice: route.choice, day: route.day)
            }
        }
        private func endedDay(_ owner: SubscriptionPlan) -> FinancialDate? {
            guard let day = NativeFinancialDay.current(referenceDate), owner.subscription.metadata.state.isActive,
                !owner.isLive(on: day)
            else { return nil }
            return day
        }

        private func action(_ choice: SubscriptionLifecycleChoice, owner: SubscriptionPlan) -> some View {
            Button {
                if let day = NativeFinancialDay.current(referenceDate) {
                    lifecycle = .init(original: owner, choice: choice, day: day)
                }
            } label: {
                Text.shell(LocalizedStringKey(choice.rawValue))
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.subscription.lifecycle.\(String(describing: choice))")
        }
        private func calculation(_ plan: SubscriptionPlan) -> FinancialCalculationResult<SubscriptionCostCalculation>? {
            guard let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate) else {
                return nil
            }
            do {
                return try NativeSubscriptionPreparation.evaluate(plan, read: read, cutoff: cutoff)
            } catch {
                NativeFailureLog.record("subscription cost calculation", error)
                return nil
            }
        }
    }
    struct SubscriptionEditorRoute: Identifiable {
        let id = UUID()
        let original: SubscriptionPlan?
        let spaceID: SpaceID
        let day: FinancialDate
        var start: NativeSubscriptionStart?
        var reactivate = false
    }
    struct SubscriptionLifecycleRoute: Identifiable {
        let id = UUID()
        let original: SubscriptionPlan
        let choice: SubscriptionLifecycleChoice
        let day: FinancialDate
    }
#endif
