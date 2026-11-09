#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum SubscriptionLifecycleChoice: String, CaseIterable {
        case pause = "Pause local renewals", resume = "Resume local renewals", end = "End local tracking"
        case archive = "Archive local tracking", restore = "Restore local tracking"
    }
    struct NativeSubscriptionLifecycleForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let original: SubscriptionPlan
        let choice: SubscriptionLifecycleChoice
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @State private var start: FinancialDate
        @State private var end: FinancialDate
        @State private var operationID = UUID()
        @State private var submission: NativeSubscriptionSubmission?
        @State private var invalid = false
        @State private var discard = false

        init(original: SubscriptionPlan, choice: SubscriptionLifecycleChoice, day: FinancialDate) {
            self.original = original; self.choice = choice
            _start = State(initialValue: day); _end = State(initialValue: max(day, original.horizon.end))
        }
        var body: some View {
            NavigationStack {
                Form { formContents }
                    .accessibilityIdentifier("native.subscription.lifecycle.form")
                    .id(submission?.saved == true ? "saved" : submission?.pending == nil ? "editor" : "review")
                    .safeAreaInset(edge: .bottom) { footer }
                    .navigationTitle(Text.shell(LocalizedStringKey(choice.rawValue))).toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        if submission?.saved != true {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    discard = true
                                } label: {
                                    Text.shell("Cancel")
                                }.disabled(submission?.canClose == false)
                            }
                        }
                    }
            }
            .interactiveDismissDisabled(submission?.saved != true)
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $discard) {
                Button(role: .destructive) {
                    Task { if await submission?.reviewAgain() != false { dismiss() } }
                } label: {
                    Text.shell("Discard changes")
                }
            }
        }
        @ViewBuilder private var formContents: some View {
            Section {
                Text(verbatim: shell.space.name)
                Text.shell(
                    "Changes affect local tracking only."
                )
                Text.shell(
                    "Merchant cancellation and automatic payments are separate."
                )
            }
            if submission?.saved == true, let accepted = submission?.accepted {
                Text.shell("Saved").accessibilityIdentifier("native.subscription.saved")
                NativeSubscriptionFacts(
                    plan: accepted, scope: "native.subscription", calculation: calculation(accepted))
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }.accessibilityIdentifier("native.subscription.done")
            } else {
                if submission?.pending == nil {
                    if choice == .pause || choice == .resume || choice == .end {
                        DatePicker(selection: date($start), displayedComponents: .date) {
                            Text.shell(choice == .end ? "Track through" : "Apply from")
                        }
                    }
                    if choice == .pause {
                        DatePicker(selection: date($end), displayedComponents: .date) {
                            Text.shell("Pause through")
                        }
                    }
                    Text.shell("Original subscription")
                    NativeSubscriptionFacts(
                        plan: original, scope: "native.subscription.original", calculation: calculation(original))
                } else if let review = submission?.pending {
                    if let original = review.review.original {
                        Text.shell("Original subscription")
                        NativeSubscriptionFacts(
                            plan: original, scope: "native.subscription.original",
                            calculation: review.originalCalculation)
                    }
                    NativeSubscriptionReviewClock(review: review.review)
                    Text.shell("Proposed subscription")
                    NativeSubscriptionFacts(
                        plan: review.plan, scope: "native.subscription.proposed", calculation: review.calculation)
                }
                if invalid || submission?.failure != nil {
                    Text.shell(
                        submission?.failure == .unknownOutcome
                            ? "The save outcome is unknown. Retry the original command or check its outcome."
                            : "Check the subscription fields and current source. Your entries remain available."
                    )
                }
                if submission?.pending != nil, submission?.canClose == true {
                    Button {
                        Task { if await submission?.reviewAgain() == true { operationID = UUID() } }
                    } label: {
                        Text.shell("Change review")
                    }
                }
            }
        }
        @ViewBuilder private var footer: some View {
            if submission?.saved != true {
                VStack(spacing: 8) {
                    if invalid || submission?.failure != nil {
                        Text.shell(
                            submission?.failure == .unknownOutcome
                                ? "The save outcome is unknown. Retry the original command or check its outcome."
                                : "Check the subscription fields and current source. Your entries remain available."
                        ).font(.footnote)
                    }
                    Button {
                        act()
                    } label: {
                        Text.shell(
                            submission?.pending == nil
                                ? "Review changes"
                                : submission?.failure == nil ? "Save tracking changes" : "Retry original save"
                        )
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette)).frame(
                            maxWidth: .infinity, minHeight: 44)
                    }.buttonStyle(.borderedProminent).disabled(
                        ledger.isSaving || ledger.isLoading || submission?.isSubmitting == true
                    )
                    .accessibilityIdentifier("native.subscription.lifecycle.save")
                }.padding().background(.background)
            }
        }
        private func act() {
            if let submission, submission.pending != nil {
                let instant = NativeFinancialDay.instant(referenceDate)
                Task { await submission.submit(at: instant) }; return
            }
            guard let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate) else {
                invalid = true; return
            }
            do {
                // The example book reads a fixed day, so its instant follows that day.
                let instant = NativeFinancialDay.instant(referenceDate)
                let action: NativeSubscriptionLifecycle =
                    switch choice {
                    case .pause: .pause(try .init(start: start, end: end))
                    case .resume: .resume(start)
                    case .end: .end(start)
                    case .archive: .archive
                    case .restore: .restore
                    }
                let plan = try NativeSubscriptionEditing.lifecycle(original, action: action, at: instant)
                let review = try NativeSubscriptionPreparation.prepare(
                    .init(
                        proposed: plan, original: original, operationID: operationID, cutoff: cutoff,
                        timeZoneIdentifier: TimeZone.current.identifier), read: read,
                    deviceID: ledger.deviceID, at: instant)
                let model = NativeSubscriptionSubmission(ledger: ledger)
                guard model.prepare(review) else { invalid = true; return }
                submission = model; invalid = false
            } catch { invalid = true }
        }
        private func date(_ value: Binding<FinancialDate>) -> Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(value.wrappedValue) ?? Date() },
                set: { if let day = NativeFinancialDay.from($0) { value.wrappedValue = day } })
        }
        private func calculation(_ plan: SubscriptionPlan) -> FinancialCalculationResult<SubscriptionCostCalculation>? {
            guard let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate) else {
                return nil
            }
            return try? NativeSubscriptionPreparation.evaluate(plan, read: read, cutoff: cutoff)
        }
    }
#endif
