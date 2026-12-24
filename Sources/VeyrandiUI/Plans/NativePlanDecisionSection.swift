#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativePlanDecisionSheet: Identifiable {
        case check
        case decide(NativePurchaseWait)

        var id: String {
            switch self {
            case .check: "check"
            case .decide(let wait): "decide.\(wait.id.uuidString)"
            }
        }
    }

    struct NativePlanDecisionSection: View {
        let plan: NativePlan
        let wait: NativePurchaseWait?
        @Binding var sheet: NativePlanDecisionSheet?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        var body: some View {
            Section {
                if let wait {
                    facts(wait)
                    if wait.outcome == nil || wait.outcome == .skipped || wait.outcome == .bought(event: nil)
                        || wait.outcome == .removed
                    {
                        if wait.outcome == .bought(event: nil) {
                            action("Add a record", id: "native.plan.decision.addRecord") { sheet = .decide(wait) }
                        } else {
                            action(
                                wait.outcome == nil ? "Decide now" : "Change decision",
                                id: "native.plan.decision.decide"
                            ) { sheet = .decide(wait) }
                        }
                    }
                } else if !plan.archived {
                    action("Check a purchase", id: "native.plan.decision.check") { sheet = .check }
                }
            } header: {
                Text.shell("Purchase decision")
            }
        }

        private func action(_ title: LocalizedStringKey, id: String, _ run: @escaping () -> Void) -> some View {
            Button(action: run) {
                Text.shell(title)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier(id)
        }

        @ViewBuilder private func facts(_ wait: NativePurchaseWait) -> some View {
            row(
                "Plan status", value: NativeWaitStatusText(wait: wait, now: ledger.now()),
                id: "native.plan.decision.status")
            row("Last price", value: Text(verbatim: text.money(wait.price)).monospacedDigit(), id: nil)
            if wait.tierDays > 0 {
                row("Wait started", value: Text(verbatim: text.instant(wait.startedAt)), id: nil)
                row("Wait ends", value: Text(verbatim: text.instant(wait.endsAt)), id: nil)
            }
            if let start = wait.desireAtStart {
                row("Desire at the start", value: Text(verbatim: String(start)), id: nil)
            }
            if let now = wait.desireAtDecision {
                row("Desire at the decision", value: Text(verbatim: String(now)), id: nil)
            }
            if !hidden, let variance = variance(wait) {
                row(
                    "Difference from the last price", value: Text(verbatim: text.signed(variance)).monospacedDigit(),
                    id: "native.plan.decision.variance")
            }
        }

        private func row(_ title: LocalizedStringKey, value: some View, id: String?) -> some View {
            LabeledContent {
                value
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(id ?? "")
        }

        private func variance(_ wait: NativePurchaseWait) -> Money? {
            guard case .bought(let event?) = wait.outcome,
                let actual = ledger.book?.events.first(where: { $0.id == event })?.components
                    .first(where: { $0.purpose == .expense })?.amount
            else { return nil }
            return NativeWaitDecisions.varianceIfAvailable(wait, actual: actual)
        }
    }

    struct NativeWaitStatusText: View {
        let wait: NativePurchaseWait
        let now: Date

        var body: some View {
            switch wait.outcome {
            case .bought: Text.shell("Bought")
            case .skipped: Text.shell("Skipped")
            case .removed: Text.shell("Removed")
            case nil:
                if wait.status(at: now) == .readyToDecide {
                    Text.shell("Ready to decide")
                } else {
                    Text.shell("\(wait.daysLeft(at: now)) days left")
                }
            }
        }
    }
#endif
