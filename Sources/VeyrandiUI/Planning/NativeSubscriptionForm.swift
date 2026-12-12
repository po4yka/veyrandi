#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @State private var drafts = NativeCurrencyDraft<(String, String, String)>()
        @State private var initial: NativeSubscriptionFields
        @State private var fields: NativeSubscriptionFields
        @State private var submission: NativeSubscriptionSubmission?
        @State private var invalid = false
        @State private var discard = false
        @FocusState private var focus: String?
        @State private var operationID = UUID()
        private let inputLocale: Locale

        init(
            original: SubscriptionPlan?, spaceID: SpaceID, day: FinancialDate, locale: Locale,
            start: NativeSubscriptionStart? = nil, reactivate: Bool = false
        ) {
            var fields = NativeSubscriptionFields(original: original, spaceID: spaceID, day: day, locale: locale)
            switch start {
            case .service(let service, let name): fields.apply(service); fields.name = name
            case .custom(let name): fields.name = name
            case nil: break
            }
            if reactivate { fields.startReactivation() }
            _fields = State(initialValue: fields)
            _initial = State(initialValue: fields)
            inputLocale = locale
        }

        private var title: LocalizedStringKey {
            if fields.reactivating { return "Reactivate subscription" }
            return fields.original == nil ? "New subscription" : "Edit subscription"
        }
        private var dirty: Bool { fields != initial || submission?.pending != nil }
        var body: some View {
            NavigationStack {
                LumenForm { formContents }
                    .id(submission?.saved == true ? "saved" : submission?.pending == nil ? "editor" : "review")
                    .accessibilityIdentifier("native.subscription.form")
                    .safeAreaBar(edge: .bottom) { footer }
                    .navigationTitle(Text.shell(title))
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        if focus != nil {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    focus = nil
                                } label: {
                                    Text.shell("Done")
                                }
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                                .accessibilityIdentifier("native.subscription.inputDone")
                            }
                        }
                        if submission?.saved != true {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    if dirty { discard = true } else { dismiss() }
                                } label: {
                                    Text.shell("Cancel")
                                }.disabled(submission?.canClose == false)
                            }
                        }
                    }
            }
            .onChange(of: fields) { invalid = false }
            .onChange(of: fields.currency) { old, new in
                focus = nil
                (fields.amount, fields.lowest, fields.highest) = drafts.change(
                    from: old, to: new, current: (fields.amount, fields.lowest, fields.highest), empty: ("", "", ""))
            }
            .interactiveDismissDisabled(submission?.saved != true && (dirty || submission?.canClose == false))
            .alert(Text.shell("Discard these changes?"), isPresented: $discard) {
                Button(role: .destructive) {
                    Task { if await submission?.reviewAgain() != false { dismiss() } }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }
        @ViewBuilder private var failure: some View {
            if let failure = submission?.failure {
                Section {
                    Text.shell(
                        failure == .unknownOutcome
                            ? "The save outcome is unknown. Retry the original command or check its outcome."
                            : "Check the subscription fields and current source. Your entries remain available.")
                }.accessibilityIdentifier("native.subscription.failure")
            }
        }
        @ViewBuilder private var formContents: some View {
            if submission?.saved == true, let accepted = submission?.accepted {
                Section { Text.shell("Saved").accessibilityIdentifier("native.subscription.saved") }
                NativeSubscriptionFacts(
                    plan: accepted, scope: "native.subscription", calculation: calculation(accepted))
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }.accessibilityIdentifier("native.subscription.done")
            } else if let prepared = submission?.pending {
                Section {
                    Text(verbatim: shell.space.name)
                    Text.shell(
                        "Changes affect local tracking only."
                    )
                    Text.shell(
                        "Merchant cancellation and automatic payments are separate."
                    )
                }
                if let original = prepared.review.original {
                    Section { Text.shell("Original subscription") }
                    NativeSubscriptionFacts(
                        plan: original, scope: "native.subscription.original", calculation: prepared.originalCalculation
                    )
                }
                NativeSubscriptionReviewClock(review: prepared.review)
                Section { Text.shell("Proposed subscription") }
                NativeSubscriptionFacts(
                    plan: prepared.plan, scope: "native.subscription.proposed", calculation: prepared.calculation)
                if submission?.canClose == true {
                    Button {
                        Task { if await submission?.reviewAgain() == true { operationID = UUID() } }
                    } label: {
                        Text.shell("Change review")
                    }
                }
            } else {
                NativeSubscriptionEditorFields(fields: $fields, focus: $focus, now: ledger.now(), invalid: invalid)
                NativeSubscriptionProfileFields(fields: $fields)
            }
        }
        @ViewBuilder private var footer: some View {
            if submission?.saved != true {
                VStack(spacing: 8) {
                    failure
                    if invalid {
                        Text.shell(
                            fields.inputIssue(locale: inputLocale)
                                ?? "Check the renewal dates and subscription details."
                        )
                        .font(.footnote)
                    }
                    Button {
                        act()
                    } label: {
                        Text.shell(
                            submission?.pending == nil
                                ? "Review changes"
                                : submission?.failure == nil ? "Save subscription" : "Retry original save"
                        )
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }.lumenPrimaryAction().disabled(
                        ledger.isLoading || ledger.isSaving || submission?.isSubmitting == true
                    )
                    .accessibilityIdentifier("native.subscription.save")
                }.padding()
            }
        }
    }

    extension NativeSubscriptionForm {
        private func act() {
            if let submission, submission.pending != nil {
                let instant = ledger.instant(referenceDate)
                Task { await submission.submit(at: instant) }; return
            }
            if fields.inputIssue(locale: inputLocale) != nil {
                invalid = true
                if fields.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    focus = "native.subscription.name"
                } else if fields.currency != nil && !fields.chargeIsValid(locale: inputLocale) {
                    focus = fields.priceVaries && !fields.amount.isEmpty ? nil : "native.subscription.amount"
                } else {
                    focus = nil
                }
                return
            }
            guard let read = ledger.financialRead, let cutoff = ledger.financialDay(referenceDate) else {
                invalid = true; return
            }
            do {
                focus = nil
                let instant = ledger.instant(referenceDate)
                let plan = try fields.plan(locale: inputLocale, at: instant)
                let review = try NativeSubscriptionPreparation.prepare(
                    .init(
                        proposed: plan, original: fields.original, operationID: operationID, cutoff: cutoff,
                        timeZoneIdentifier: TimeZone.current.identifier),
                    read: read, deviceID: ledger.deviceID, at: instant)
                let model = NativeSubscriptionSubmission(ledger: ledger)
                guard model.prepare(review) else { invalid = true; return }
                submission = model; invalid = false
            } catch { invalid = true }
        }
        private func calculation(_ plan: SubscriptionPlan) -> FinancialCalculationResult<SubscriptionCostCalculation>? {
            guard let read = ledger.financialRead, let cutoff = ledger.financialDay(referenceDate) else {
                return nil
            }
            return NativeSubscriptionPreparation.calculationIfAvailable(plan, read: read, cutoff: cutoff)
        }
    }
#endif
