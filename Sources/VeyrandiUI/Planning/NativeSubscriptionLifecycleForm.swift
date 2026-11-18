#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum SubscriptionLifecycleChoice: String, CaseIterable {
        case pause = "Pause local renewals", resume = "Resume local renewals", end = "End local tracking"
        case archive = "Archive local tracking", restore = "Restore local tracking"
        case cancel = "Cancel subscription", keep = "Keep subscription", delete = "Delete permanently"
    }

    /// When a cancel ends local tracking.
    enum SubscriptionCancelEnd: String, CaseIterable {
        case periodEnd = "End of the period", today = "Today", date = "On a date"
    }
    struct NativeSubscriptionLifecycleForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let original: SubscriptionPlan
        let choice: SubscriptionLifecycleChoice
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @State private var start: FinancialDate
        @State private var end: FinancialDate
        @State private var operationID = UUID()
        @State private var submission: NativeSubscriptionSubmission?
        @State private var invalid = false
        @State private var discard = false
        @State private var cancelEnd: SubscriptionCancelEnd
        @State private var undoing: NativeSubscriptionSubmission?
        @State private var undoFailed = false
        /// The day before the next charge: access lasts through the paid period. Nil when no charge is left.
        private let periodEnd: FinancialDate?

        init(original: SubscriptionPlan, choice: SubscriptionLifecycleChoice, day: FinancialDate) {
            self.original = original; self.choice = choice
            _start = State(initialValue: day); _end = State(initialValue: max(day, original.horizon.end))
            // A charge today starts a paid period, so access lasts until the day before the charge after today.
            let next = try? NativeSubscriptionStatus.nextCharge(original, after: day)
            periodEnd = next.flatMap { try? $0.adding(days: -1) }.map { max($0, day) }
            _cancelEnd = State(initialValue: next == nil ? .today : .periodEnd)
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
                if choice == .cancel {
                    Text.shell("Veyrandi stops tracking. It does not cancel the service with the provider.")
                } else {
                    Text.shell(
                        "Merchant cancellation and automatic payments are separate."
                    )
                }
                if choice == .delete {
                    Text.shell("The subscription is deleted. Recorded payments stay.")
                }
            }
            if submission?.saved == true, let accepted = submission?.accepted {
                Text.shell(undoing?.saved == true ? "Change undone" : "Saved")
                    .accessibilityIdentifier("native.subscription.saved")
                NativeSubscriptionFacts(
                    plan: undoing?.accepted ?? accepted, scope: "native.subscription",
                    calculation: calculation(undoing?.accepted ?? accepted))
                if choice != .delete, undoing?.saved != true,
                    NativeSubscriptionEditing.canUndo(accepted, restoring: original)
                {
                    Button {
                        undo(accepted)
                    } label: {
                        Text.shell("Undo")
                    }
                    .disabled(undoing?.isSubmitting == true || ledger.isSaving)
                    .accessibilityIdentifier("native.subscription.undo")
                    if undoing?.failure != nil || undoFailed {
                        Text.shell("Could not undo. The saved change stays.")
                    }
                }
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
                    if choice == .cancel {
                        Picker(selection: $cancelEnd) {
                            ForEach(SubscriptionCancelEnd.allCases, id: \.self) { option in
                                if option != .periodEnd || periodEnd != nil {
                                    Text.shell(LocalizedStringKey(option.rawValue)).tag(option)
                                }
                            }
                        } label: {
                            Text.shell("Tracking ends")
                        }
                        .accessibilityIdentifier("native.subscription.cancel.end")
                        if cancelEnd == .date {
                            DatePicker(selection: date($start), displayedComponents: .date) {
                                Text.shell("Last day")
                            }
                        } else {
                            LabeledContent {
                                Text(verbatim: NativePlanText.day(cancelDay, locale: locale))
                            } label: {
                                Text.shell("Last day")
                            }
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
                let action = try lifecycleAction()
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
    }

    extension NativeSubscriptionLifecycleForm {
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
        /// The last day of local tracking that the cancel choice gives.
        private var cancelDay: FinancialDate {
            switch cancelEnd {
            case .periodEnd: periodEnd ?? start
            case .today: NativeFinancialDay.current(referenceDate) ?? start
            case .date: start
            }
        }
        private func lifecycleAction() throws -> NativeSubscriptionLifecycle {
            switch choice {
            case .pause: .pause(try .init(start: start, end: end))
            case .resume: .resume(start)
            case .end: .end(start)
            case .archive: .archive
            case .restore: .restore
            case .cancel: .cancel(cancelDay)
            case .keep: .keep
            case .delete: .delete
            }
        }

        /// Saves the plan as it was before this change, on top of the saved revision.
        private func undo(_ accepted: SubscriptionPlan) {
            guard let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate) else {
                return
            }
            let instant = NativeFinancialDay.instant(referenceDate)
            // A failed undo keeps its command. A retry sends that command again; only a conflict, which the store
            // can never apply, is taken back and prepared again from the current read.
            if let model = undoing, model.pending != nil {
                undoFailed = false
                Task {
                    guard model.failure == .conflict else { return await model.submit(at: instant) }
                    guard await model.reviewAgain() else { return }
                    undoing = nil
                    undo(accepted)
                }
                return
            }
            do {
                let plan = try NativeSubscriptionEditing.undo(accepted, restoring: original, at: instant)
                let review = try NativeSubscriptionPreparation.prepare(
                    .init(
                        proposed: plan, original: accepted, operationID: UUID(), cutoff: cutoff,
                        timeZoneIdentifier: TimeZone.current.identifier), read: read,
                    deviceID: ledger.deviceID, at: instant)
                let model = undoing ?? NativeSubscriptionSubmission(ledger: ledger)
                guard model.prepare(review) else {
                    undoFailed = true
                    return
                }
                undoing = model
                Task { await model.submit(at: instant) }
            } catch {
                undoFailed = true
            }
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
