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
        @State var message: LocalizedStringKey?
        @State var submission: NativePlanFundingSubmission?

        init(plan: NativePlan, figures: NativePlanFigures?, locale: Locale) {
            self.plan = plan
            self.figures = figures
        }

        var currency: Currency? { plan.currency ?? figures?.cost.currency }

        var held: Money? {
            guard let read = ledger.financialRead, let currency else { return nil }
            return try? NativePlanFundingPreparation.held(plan, currency: currency, read: read)
        }

        var unassigned: Money? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                let currency
            else { return nil }
            var records = FundingRecords()
            records.targets = read.ledger.planning.targets
            records.allocations = read.ledger.planning.allocations
            records.uses = read.ledger.planning.uses
            guard let captured = try? read.fundingRead(cutoff: today, reportingCurrency: currency, records: records)
            else { return nil }
            return (try? FundingEngine.evaluate(read: captured, currentReadBasis: read.basis))?.unassigned
        }

        var entered: Money? {
            guard let currency else { return nil }
            return LocalizedMoneyInput.amount(amount, currency: currency, locale: locale)
        }

        var body: some View {
            NativePlanEditor(
                title: "Assign money", message: message,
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
                    row("Assigned", figures?.assigned, id: "assigned")
                    row("Shortage", figures?.shortage, id: "shortage")
                    row("Available", unassigned, id: "available")
                    if let held, !held.amount.isZero { row("Held for this plan", held, id: "held") }
                }
                Section {
                    Picker(selection: $releasing) {
                        Text.shell("Assign").tag(false)
                        Text.shell("Release").tag(true)
                    } label: {
                        Text.shell("Action")
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("native.plan.funding.mode")
                    NativeLifeAmountField(title: "Amount", text: $amount, identifier: "native.plan.funding.amount")
                } footer: {
                    if !releasing, let entered, let left = figures?.stillToPay, entered.amount > left.amount {
                        Text.shell("This is more than the plan needs. The extra stays reserved until you release it.")
                            .accessibilityIdentifier("native.plan.funding.extra")
                    } else {
                        Text.shell("Expected income and credit are not counted.")
                    }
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
            guard let entered, let today = NativeFinancialDay.current(referenceDate) else { return false }
            let model = submission ?? NativePlanFundingSubmission(ledger: ledger)
            submission = model
            let instant = NativeFinancialDay.instant(referenceDate)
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
                    message = releasing ? "That is more than the plan holds." : "That is more than is available."
                    return false
                } catch {
                    message = "Enter a valid amount."
                    return false
                }
            }
            message = nil
            if await model.submit(at: NativeFinancialDay.instant(referenceDate)) { return true }
            if model.failure != .unknownOutcome, await model.reviewAgain() {
                message = "The numbers changed. Check them and save again."
            }
            return false
        }
    }

#endif
