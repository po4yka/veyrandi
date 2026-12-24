#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    @MainActor @Observable
    final class NativePlanFundingSubmission {
        let ledger: NativeLedgerSession
        private(set) var pending: NativePlanFundingPrepared?
        private(set) var failure: NativeLedgerSession.Failure?

        init(ledger: NativeLedgerSession) { self.ledger = ledger }

        func hold(_ prepared: NativePlanFundingPrepared) {
            if pending == nil { pending = prepared }
        }

        func submit(at instant: Date) async -> Bool {
            guard let pending else { return false }
            let saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: instant)
            failure = saved ? nil : ledger.failure
            if saved { self.pending = nil }
            return saved
        }

        func reviewAgain() async -> Bool {
            guard let review = pending else { return true }
            let outcome = await ledger.abandonReviewedCommand(
                operationID: review.command.identity.operationID,
                payloadDigest: review.command.identity.payloadDigest, expectedBasis: review.expectedBasis)
            switch outcome {
            case .discarded:
                pending = nil
                failure = nil
                return true
            case .saved:
                pending = nil
                failure = nil
                return false
            case .blocked:
                failure = ledger.failure ?? .unknownOutcome
                return false
            }
        }
    }

    struct NativePlanFundingSheet: View {
        let plan: NativePlan
        let figures: NativePlanFigures?
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.locale) var locale
        @State var amount = ""
        @State var releasing = false
        @State var releaseCurrency: Currency?
        @State var message: LocalizedStringKey?
        @State var submission: NativePlanFundingSubmission?

        init(plan: NativePlan, figures: NativePlanFigures?, locale: Locale) {
            self.plan = plan
            self.figures = figures
        }

        var balances: [Money] {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                let currency = plan.currency ?? figures?.cost.currency
            else { return [] }
            do {
                return try NativePlanFundingPreparation.heldBalances(
                    plan, currency: currency, read: read, cutoff: today)
            } catch { return [] }
        }

        var currency: Currency? {
            if releasing, let held = releaseCurrency ?? balances.first?.currency { return held }
            return plan.currency ?? figures?.cost.currency
        }

        var unassigned: Money? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                let currency
            else { return nil }
            return NativePlanFundingPreparation.unassigned(read: read, cutoff: today, currency: currency)
        }

        var entered: Money? {
            guard let currency else { return nil }
            return LocalizedMoneyInput.money(amount, currency: currency, locale: locale)
        }

        private func draftValues() -> [AnyHashable] {
            [amount, releasing, releaseCurrency as AnyHashable]
        }

        var body: some View {
            NativePlanEditor(
                draft: draftValues,
                title: "Set aside money", message: message,
                canSave: entered.map { $0.amount > .zero } == true && !ledger.isSaving, save: save
            ) {
                if currency == nil {
                    Text.shell("Set a price first, so the plan has a currency.")
                }
                Section {
                    row("Still to pay", figures?.stillToPay, id: "still")
                    ForEach(figures?.inactivePayments ?? []) {
                        NativeInactiveLinkRow(title: "Payment not counted", link: $0)
                    }
                    row("Money set aside", figures?.assigned, id: "assigned")
                    row("Shortage", figures?.shortage, id: "shortage")
                    row("Available", unassigned, id: "available")
                    ForEach(balances, id: \.currency.code) { held in
                        row("Set aside for this plan", held, id: "held")
                    }
                }
                fundingAction
            }
        }

        private var fundingAction: some View {
            Section {
                Picker(selection: $releasing) {
                    LumenWords("Set aside").tag(false)
                    LumenWords("Free up").tag(true)
                } label: {
                    Text.shell("Action")
                }
                .lumenSegmentedPicker()
                .accessibilityIdentifier("native.plan.funding.mode")
                if releasing, balances.count > 1 {
                    LumenPicker(selection: $releaseCurrency) {
                        ForEach(balances, id: \.currency.code) { held in
                            Text(verbatim: held.currency.code).tag(Optional(held.currency))
                        }
                    } label: {
                        Text.shell("Currency")
                    }
                    .onAppear { releaseCurrency = releaseCurrency ?? balances.first?.currency }
                }
                NativeLifeAmountField(title: "Amount", text: $amount, identifier: "native.plan.funding.amount")
                    .onChange(of: currency) { _, _ in amount = "" }
            } footer: {
                if !releasing, let entered, let left = figures?.stillToPay, entered.amount > left.amount {
                    Text.shell("This is more than the plan needs. The extra stays set aside until you free it up.")
                        .accessibilityIdentifier("native.plan.funding.extra")
                } else {
                    Text.shell("Expected income and credit are not counted.")
                }
            }
        }

        func row(_ title: LocalizedStringKey, _ value: Money?, id: String) -> some View {
            LabeledContent {
                if let value { NativePlanAmount(value: value) } else { Text.shell("Unknown") }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.plan.funding.\(id)")
        }

        func save() async -> Bool {
            guard let entered, let today = ledger.financialDay(referenceDate) else { return false }
            let model = submission ?? NativePlanFundingSubmission(ledger: ledger)
            submission = model
            let instant = ledger.instant(referenceDate)
            let context = NativePlanFundingContext(
                cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID, at: instant)
            if model.pending == nil {
                do {
                    if !releasing, let read = ledger.financialRead,
                        let owner = try NativePlanFundingPreparation.owner(
                            plan, read: read, deviceID: ledger.deviceID, at: instant)
                    {
                        guard await ledger.commitOnce(owner, expectedBasis: read.basis, at: instant) else {
                            return false
                        }
                    }
                    guard let read = ledger.financialRead else { return false }
                    let prepared =
                        releasing
                        ? try NativePlanFundingPreparation.release(
                            plan, amount: entered, read: read, context: context)
                        : try NativePlanFundingPreparation.assign(
                            plan, amount: entered, source: .pool, read: read, context: context)
                    model.hold(prepared)
                } catch DomainValidationError.outOfRange {
                    message =
                        releasing ? "That is more than is set aside for the plan." : "That is more than is available."
                    return false
                } catch {
                    message = "Enter a valid amount."
                    return false
                }
            }
            message = nil
            if await model.submit(at: ledger.instant(referenceDate)) { return true }
            if model.failure != .unknownOutcome, await model.reviewAgain() {
                message = "The numbers changed. Check them and save again."
            }
            return false
        }
    }

#endif
