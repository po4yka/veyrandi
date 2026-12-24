#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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

    struct NativeSubscriptionStateChip: View {
        let state: NativeSubscriptionState
        @Environment(\.locale) private var locale

        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Image(systemName: NativeSubscriptionStateText.symbol(state)).accessibilityHidden(true)
                Text(verbatim: NativeSubscriptionStateText.word(state, locale: locale))
            }
            .font(Font.allo(.subheadline))
            .foregroundStyle(Lumen.secondaryInk)
            .accessibilityIdentifier("native.subscription.state")
        }
    }

    struct NativeSubscriptionPageSections: View {
        let plan: SubscriptionPlan
        let today: FinancialDate
        let held: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var paying: NativeSubscriptionPaidRoute?

        var body: some View {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let charge = plan.terms(on: today)?.charge
                            ?? plan.terms.last(where: { $0.metadata.state.hasFinancialEffect })?.charge
                        {
                            hero(charge)
                        }
                        if let schedule = plan.recurrence(on: today) ?? plan.recurrences.last {
                            Text(
                                verbatim: NativeRepeatingPaymentText(locale: locale, hidden: hidden)
                                    .schedule(schedule.terms.settings.schedule)
                            )
                            .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        }
                        NativeSubscriptionStateChip(state: NativeSubscriptionStatus.state(plan, on: today))
                    }
                    .accessibilityElement(children: .combine)
                    if let course, !(course.past + course.planned).isEmpty {
                        NativeChargeCourseView(course: course, income: false, held: held || paying != nil)
                    }
                }
                .padding(.vertical, 4)
                .sheet(item: $paying) { route in NativeSubscriptionPaidSheet(route: route, today: today) }
            }
            due
            let items = NativeSubscriptionStatus.comingUpIfAvailable(plan, on: today) ?? []
            if !items.isEmpty {
                Section {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in row(item) }
                } header: {
                    Text.shell("Coming up")
                }
            }
            if let read = ledger.financialRead {
                let paid = NativeSubscriptionStatus.paidThisYearIfAvailable(
                    plan, read: read, on: today, rates: currency?.value?.activeRates ?? [])
                Section {
                    LabeledContent {
                        if let paid {
                            NativePlanAmount(value: paid)
                        } else {
                            Text.shell("Not available")
                        }
                    } label: {
                        Text.shell("Paid this year")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.subscription.paidThisYear")
                    NavigationLink {
                        NativeSubscriptionPaymentsPage(owner: plan.subscription.id, today: today)
                    } label: {
                        Text.shell("Payments")
                    }
                    .accessibilityIdentifier("native.subscription.payments")
                }
            }
        }

        private var course: NativeChargeCourse? {
            NativeChargeCourse.value(
                plan,
                unpaid: ledger.book.flatMap { NativeSubscriptionPayment.due(plan, book: $0, on: today)?.day },
                on: today)
        }

        @ViewBuilder private var due: some View {
            if let book = ledger.book, let due = NativeSubscriptionPayment.due(plan, book: book, on: today),
                let currency = due.amount?.currency ?? plan.terms(on: due.day)?.currency
            {
                Section {
                    LabeledContent {
                        if let amount = due.amount { NativePlanAmount(value: amount) }
                    } label: {
                        Text.shell("Not paid yet")
                        Text.shell("Due \(NativePlanText.day(due.day, locale: locale))")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.subscription.due")
                    if !hidden {
                        Button {
                            paying = .init(owner: plan.subscription.id, due: due, currency: currency)
                        } label: {
                            Text.shell("Mark as paid")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.subscription.markPaid")
                        .nativeWriteControl()
                    }
                }
            }
        }

        @ViewBuilder private func hero(_ charge: EstimateRange) -> some View {
            if let low = charge.low, let high = charge.high, low != high {
                HStack(spacing: 4) {
                    NativePlanAmount(value: low, meaning: .cost, today: today)
                    Text(verbatim: "–")
                    NativePlanAmount(value: high, meaning: .cost, today: today)
                }
                .font(Lumen.figureFont(28, weight: .semibold, relativeTo: .title2))
                .accessibilityIdentifier("native.subscription.hero")
            } else if let target = charge.target {
                LumenMoneyText(
                    money: target, size: .hero, time: figures.text(target, on: today, as: .cost, estimated: false)
                )
                .accessibilityIdentifier("native.subscription.hero")
            } else {
                Text.shell("Charge amount is unknown").font(Font.allo(.body, weight: .medium))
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
                    Text(verbatim: NativePlanText.day(day, locale: locale)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Trial ends")
                }
                .accessibilityElement(children: .combine)
            case .accessEnds(let day):
                LabeledContent {
                    Text(verbatim: NativePlanText.day(day, locale: locale)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Access ends")
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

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
            LumenList {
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
                if let today = ledger.financialDay(referenceDate) { groups(today) }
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
            let numbers = NativePlanNumbers(hidden ? ledger.book?.planning : nil)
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
                            NativeSubscriptionRow(
                                plan: plan,
                                name: hidden
                                    ? numbers.subscription(plan.subscription.id, locale: locale)
                                    : plan.subscription.name, today: today)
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
            guard let chosen = start, let day = ledger.financialDay(referenceDate) else { return }
            start = nil
            editor = .init(original: nil, spaceID: ledger.spaceID, day: day, start: chosen)
        }
    }
#endif
