#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One reviewed plan command. A retry sends the same command, so an unknown outcome cannot apply it twice.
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

        /// Clears a held command when the ledger confirms that it did not apply, so the user can review again.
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

    /// Assign and release money for a plan. A zero or empty amount changes nothing; expected money never counts.
    struct NativePlanFundingSheet: View {
        let plan: NativePlan
        let figures: NativePlanFigures?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var amount = ""
        @State private var releasing = false
        @State private var message: LocalizedStringKey?
        @State private var submission: NativePlanFundingSubmission?

        init(plan: NativePlan, figures: NativePlanFigures?, locale: Locale) {
            self.plan = plan
            self.figures = figures
        }

        private var currency: Currency? { plan.currency ?? figures?.cost.currency }

        private var held: Money? {
            guard let read = ledger.financialRead, let currency else { return nil }
            return try? NativePlanFundingPreparation.held(plan, currency: currency, read: read)
        }

        private var unassigned: Money? {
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

        private var entered: Money? {
            guard let currency else { return nil }
            return try? LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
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
                    TextField(text: $amount) { Text.shell("Amount") }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.plan.funding.amount")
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

        private func row(_ title: LocalizedStringKey, _ value: Money?, id: String) -> some View {
            LabeledContent {
                if let value { NativePlanAmount(value: value) } else { Text.shell("Unknown") }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.plan.funding.\(id)")
        }

        private func save() async -> Bool {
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

    /// Links one confirmed record to a plan, with the share of it that belongs to this plan.
    struct NativePlanRecordSheet: View {
        let plan: NativePlan
        let stage: EntityID<PaymentStage>?
        let role: NativePlanPaymentRole
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var chosen: EntityID<LedgerEvent>?
        @State private var amount = ""
        @State private var selectedStage: EntityID<PaymentStage>?
        @State private var message: LocalizedStringKey?
        /// A consumed-funding command that already applied, so a retry saves only the link.
        @State private var pendingLink: NativePlan?

        init(plan: NativePlan, stage: EntityID<PaymentStage>?, role: NativePlanPaymentRole, locale: Locale) {
            self.plan = plan
            self.stage = stage
            self.role = role
            _selectedStage = State(initialValue: stage)
            let left = stage.flatMap { id in plan.stages.first { $0.id == id } }
            _amount = State(initialValue: left.map { NativePlanText.input($0.amount, locale: locale) } ?? "")
        }

        private var candidates: [NativeWaitCandidate] {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate), let life = life?.book
            else { return [] }
            return NativePlanRecords.candidates(plan: plan, book: life, read: book, role: role, today: today)
        }

        private var title: LocalizedStringKey {
            switch role {
            case .payment: "Record payment"
            case .depositReturned: "The deposit came back"
            case .depositRetained: "Part of the deposit was retained"
            }
        }

        var body: some View {
            NativePlanEditor(
                title: title, message: message,
                canSave: (chosen != nil || pendingLink != nil) && !amount.isEmpty && life?.isSaving == false, save: save
            ) {
                Section {
                    if candidates.isEmpty {
                        Text.shell("There is no confirmed record to link yet.")
                            .accessibilityIdentifier("native.plan.record.none")
                    }
                    ForEach(candidates) { candidate in
                        Button {
                            chosen = candidate.event
                            amount = NativePlanText.input(candidate.amount, locale: locale)
                        } label: {
                            LabeledContent {
                                NativePlanAmount(value: candidate.amount)
                            } label: {
                                Text(verbatim: candidate.payee ?? NativePlanText.day(candidate.day, locale: locale))
                                if candidate.event == chosen { Text.shell("Selected") }
                            }
                        }
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("native.plan.record.candidate")
                    }
                } header: {
                    Text.shell("Record")
                }
                Section {
                    TextField(text: $amount) { Text.shell("Amount") }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.plan.record.amount")
                    if role == .payment, !plan.stages.isEmpty {
                        Picker(selection: $selectedStage) {
                            Text.shell("No stage").tag(EntityID<PaymentStage>?.none)
                            ForEach(plan.stages) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                        } label: {
                            Text.shell("Payment stage")
                        }
                        .accessibilityIdentifier("native.plan.record.stage")
                    }
                } footer: {
                    Text.shell("The record keeps its own amount. This links part of it to the plan.")
                }
            }
        }

        private func save() async -> Bool {
            guard let life, let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate)
            else { return false }
            if let pendingLink { return await write(pendingLink) }
            guard let chosen, let event = read.ledger.events.first(where: { $0.id == chosen }),
                let part = event.components.first,
                let money = try? LocalizedMoneyInput.parse(amount, currency: part.amount.currency, locale: locale)
            else {
                message = "Enter a valid amount."
                return false
            }
            let instant = NativeFinancialDay.instant(referenceDate)
            let context = NativePlanFundingContext(
                cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID, at: instant)
            do {
                let link = try NativePlanRecords.link(
                    .init(event, amount: money, stage: selectedStage, role: role), plan: plan,
                    plans: life.book?.plans ?? [plan], read: read, context: context)
                message = nil
                if let command = link.command {
                    guard await ledger.commitOnce(command, expectedBasis: read.basis, at: instant) else { return false }
                }
                pendingLink = link.plan
                return await write(link.plan)
            } catch DomainValidationError.outOfRange {
                message = "That is more than the record has left."
                return false
            } catch {
                message = "Enter a valid amount."
                return false
            }
        }

        private func write(_ value: NativePlan) async -> Bool {
            guard let life else { return false }
            return await life.updatePlan(plan.id) { $0.payments = value.payments }
        }
    }

    /// Changes the status of a plan with an optional reason. A cancel offers to release held money, and keeps
    /// every payment and deposit.
    struct NativePlanStatusSheet: View {
        let plan: NativePlan
        let status: NativePlanStatus
        let figures: NativePlanFigures?
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var reason = ""
        @State private var release = true
        @State private var message: LocalizedStringKey?
        @State private var released = false

        private var title: LocalizedStringKey {
            switch status {
            case .onHold: "Put on hold"
            case .cancelled: "Cancel plan"
            default: plan.status == .onHold ? "Resume" : "Reopen"
            }
        }

        private var held: Money? {
            guard let read = ledger.financialRead, let currency = plan.currency ?? figures?.cost.currency
            else { return nil }
            return (try? NativePlanFundingPreparation.held(plan, currency: currency, read: read))
                .flatMap { $0.amount.isZero ? nil : $0 }
        }

        var body: some View {
            NativePlanEditor(title: title, message: message, canSave: life?.isSaving == false, save: save) {
                Section {
                    TextField(text: $reason) { Text.shell("Reason (optional)") }
                        .accessibilityIdentifier("native.plan.status.reason")
                } footer: {
                    if status == .cancelled {
                        Text.shell("Payments and deposits stay on record. Cancelling reverses no charge.")
                    } else if plan.status == .cancelled || plan.status == .completed {
                        Text.shell("Reopening creates no payment and assigns no money.")
                    }
                }
                if status == .cancelled, let held {
                    Section {
                        Toggle(isOn: $release) {
                            LabeledContent {
                                NativePlanAmount(value: held)
                            } label: {
                                Text.shell("Release held money")
                            }
                        }
                        .accessibilityIdentifier("native.plan.status.release")
                    }
                }
            }
        }

        private func save() async -> Bool {
            guard let life else { return false }
            let note = reason.trimmingCharacters(in: .whitespacesAndNewlines)
            guard note.count <= 200 else {
                message = "Enter a reason of up to 200 characters."
                return false
            }
            message = nil
            if status == .cancelled, release, !released, let held, let read = ledger.financialRead,
                let today = NativeFinancialDay.current(referenceDate)
            {
                let instant = NativeFinancialDay.instant(referenceDate)
                let context = NativePlanFundingContext(
                    cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID,
                    at: instant)
                guard
                    let prepared = try? NativePlanFundingPreparation.release(
                        plan, amount: held, read: read, context: context),
                    await ledger.commitOnce(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
                else { return false }
                released = true
            }
            let status = status
            return await life.updatePlan(plan.id) { value in
                value = try NativePlanLifecycle.transition(
                    value, to: status, reason: note.isEmpty ? nil : note, at: NativeFinancialDay.instant(referenceDate))
            }
        }
    }
#endif
