#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The words and the symbol of a subscription state.
    enum NativeSubscriptionStateText {
        static func word(_ state: NativeSubscriptionState, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            switch state {
            case .active: return localizer("Active")
            case .trial: return localizer("Trial")
            case .prepaid: return localizer("Prepaid")
            case .fixedTerm(let end): return localizer("Fixed term until \(NativePlanText.day(end, locale: locale))")
            case .paused: return localizer("Paused")
            case .cancelling(let end): return localizer("Cancelling on \(NativePlanText.day(end, locale: locale))")
            case .ended: return localizer("Ended")
            case .archived: return localizer("Archived")
            case .deleted: return localizer("Deleted")
            }
        }

        static func symbol(_ state: NativeSubscriptionState) -> String {
            switch state {
            case .active, .fixedTerm: "checkmark.circle"
            case .trial: "gift"
            case .prepaid: "creditcard"
            case .paused: "pause.circle"
            case .cancelling: "calendar.badge.minus"
            case .ended, .deleted: "stop.circle"
            case .archived: "archivebox"
            }
        }

        static func group(_ group: NativeSubscriptionGroup) -> LocalizedStringKey {
            switch group {
            case .active: "Active"
            case .pausedOrEnding: "Paused and ending"
            case .ended: "Ended"
            case .archived: "Archived"
            }
        }
    }

    /// The state chip: a symbol and a word.
    struct NativeSubscriptionStateChip: View {
        let state: NativeSubscriptionState
        @Environment(\.locale) private var locale

        var body: some View {
            Label {
                Text(verbatim: NativeSubscriptionStateText.word(state, locale: locale))
            } icon: {
                Image(systemName: NativeSubscriptionStateText.symbol(state)).accessibilityHidden(true)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .accessibilityIdentifier("native.subscription.state")
        }
    }

    /// The charge amount in its own currency as the hero, the state chip, Coming up and Paid this year.
    struct NativeSubscriptionPageSections: View {
        let plan: SubscriptionPlan
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    if let charge = plan.terms(on: today)?.charge
                        ?? plan.terms.last(where: { $0.metadata.state.hasFinancialEffect })?.charge
                    {
                        hero(charge)
                    }
                    NativeSubscriptionStateChip(state: NativeSubscriptionStatus.state(plan, on: today))
                }
                .accessibilityElement(children: .combine)
            }
            let items = (try? NativeSubscriptionStatus.comingUp(plan, on: today)) ?? []
            if !items.isEmpty {
                Section {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in row(item) }
                } header: {
                    Text.shell("Coming up")
                }
            }
            if let book = ledger.book,
                let paid = try? NativeSubscriptionStatus.paidThisYear(plan, read: book, on: today)
            {
                Section {
                    LabeledContent {
                        NativePlanAmount(value: paid)
                    } label: {
                        Text.shell("Paid this year")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.subscription.paidThisYear")
                }
            }
        }

        @ViewBuilder private func hero(_ charge: EstimateRange) -> some View {
            if let low = charge.low, let high = charge.high, low != high {
                HStack(spacing: 4) {
                    NativePlanAmount(value: low)
                    Text(verbatim: "–")
                    NativePlanAmount(value: high)
                }
                .font(.title.weight(.semibold))
                .accessibilityIdentifier("native.subscription.hero")
            } else if let target = charge.target {
                NativePlanAmount(value: target).font(.title.weight(.semibold))
                    .accessibilityIdentifier("native.subscription.hero")
            } else {
                Text.shell("Charge amount is unknown").font(.title3)
            }
        }

        @ViewBuilder private func row(_ item: NativeSubscriptionComingUp) -> some View {
            switch item {
            case .charge(let day, let amount, let first):
                LabeledContent {
                    if let amount { NativePlanAmount(value: amount) } else { Text.shell("Price not set") }
                } label: {
                    Text.shell(first ? "First charge" : "Renews")
                    Text(verbatim: NativePlanText.day(day, locale: locale))
                    if let charge = plan.terms(on: day)?.charge, charge.low != charge.high { Text.shell("Estimated") }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.subscription.comingUp.charge")
            case .trialEnds(let day):
                LabeledContent {
                    Text(verbatim: NativePlanText.day(day, locale: locale))
                } label: {
                    Text.shell("Trial ends")
                }
                .accessibilityElement(children: .combine)
            case .accessEnds(let day):
                LabeledContent {
                    Text(verbatim: NativePlanText.day(day, locale: locale))
                } label: {
                    Text.shell("Access ends")
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// Every subscription of the space by state, with search and Add subscription.
    struct NativeSubscriptionListPage: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var search = ""
        @State private var picker = false
        @State private var start: NativeSubscriptionStart?
        @State private var editor: SubscriptionEditorRoute?

        var body: some View {
            List {
                Section {
                    Button {
                        start = nil
                        picker = true
                    } label: {
                        Text.shell("Add subscription")
                    }
                    .disabled(ledger.financialRead == nil)
                    .accessibilityIdentifier("native.subscriptions.add").nativeWriteControl()
                }
                if let today = NativeFinancialDay.current(referenceDate) { groups(today) }
            }
            .navigationTitle(Text.shell("Subscriptions"))
            .searchable(text: $search, prompt: Text.shell("Search subscriptions"))
            .accessibilityIdentifier("native.subscriptions")
            .sheet(isPresented: $picker, onDismiss: openChosen) { NativeSubscriptionPicker { start = $0 } }
            .sheet(item: $editor) { route in
                NativeSubscriptionForm(
                    original: route.original, spaceID: route.spaceID, day: route.day, locale: locale,
                    start: route.start)
            }
        }

        @ViewBuilder private func groups(_ today: FinancialDate) -> some View {
            let groups = NativeSubscriptionStatus.groups(
                ledger.book?.planning.subscriptions ?? [], on: today, matching: search)
            if groups.isEmpty {
                Text.shell(search.isEmpty ? "No subscriptions yet" : "No matching subscriptions")
                    .accessibilityIdentifier("native.subscriptions.none")
            }
            ForEach(groups, id: \.group) { group in
                Section {
                    ForEach(group.plans, id: \.subscription.id) { plan in
                        NavigationLink(
                            value: ShellRoute.subscription(
                                root: root, spaceID: ledger.spaceID.rawValue,
                                ownerID: plan.subscription.id.rawValue)
                        ) {
                            VStack(alignment: .leading) {
                                if hidden {
                                    Text.shell("Subscription")
                                } else {
                                    Text(verbatim: plan.subscription.name)
                                }
                                Text(
                                    verbatim: NativeSubscriptionStateText.word(
                                        NativeSubscriptionStatus.state(plan, on: today), locale: locale)
                                )
                                .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityIdentifier(
                            "native.subscriptions.row.\(plan.subscription.id.rawValue.uuidString)")
                    }
                } header: {
                    Text.shell(NativeSubscriptionStateText.group(group.group))
                }
            }
        }

        private func openChosen() {
            guard let chosen = start, let day = NativeFinancialDay.current(referenceDate) else { return }
            start = nil
            editor = .init(original: nil, spaceID: ledger.spaceID, day: day, start: chosen)
        }
    }
#endif
