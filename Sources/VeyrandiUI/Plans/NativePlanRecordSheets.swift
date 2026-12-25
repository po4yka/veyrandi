#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanRecordSheet: View {
        let plan: NativePlan
        let stage: EntityID<PaymentStage>?
        let role: NativePlanPaymentRole
        @Environment(\.nativeLifeSession) var life
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.locale) var locale
        @Environment(\.amountsHidden) private var hidden
        @State var chosen: EntityID<LedgerEvent>?
        @State var amount = ""
        @State var selectedStage: EntityID<PaymentStage>?
        @State var message: LocalizedStringKey?

        init(plan: NativePlan, stage: EntityID<PaymentStage>?, role: NativePlanPaymentRole, locale: Locale) {
            self.plan = plan
            self.stage = stage
            self.role = role
            _selectedStage = State(initialValue: stage)
            let left = stage.flatMap { id in plan.stages.first { $0.id == id } }
            _amount = State(initialValue: left.map { NativePlanText.input($0.amount, locale: locale) } ?? "")
        }

        var candidates: [NativeWaitCandidate] {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate), let life = life?.book
            else { return [] }
            return NativePlanRecords.candidates(
                plan: plan, book: life, read: book, stage: selectedStage, role: role, today: today)
        }

        var title: String.LocalizationValue {
            switch role {
            case .payment: "Record payment"
            case .depositReturned: "The deposit came back"
            case .depositRetained: "Part of the deposit was retained"
            }
        }

        private func draftValues() -> [AnyHashable] {
            [chosen as AnyHashable, amount, selectedStage as AnyHashable]
        }

        private func name(_ candidate: NativeWaitCandidate) -> String {
            candidate.payee.map { NativeNameMask.name($0, hidden: hidden) }
                ?? NativePlanText.day(candidate.day, locale: locale)
        }

        var body: some View {
            NativePlanEditor(
                draft: draftValues,
                title: title, message: message,
                canSave: chosen != nil && !amount.isEmpty && life?.isSaving == false, save: save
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
                                Text(verbatim: name(candidate))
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
                    NativeLifeAmountField(title: "Amount", text: $amount, identifier: "native.plan.record.amount")
                    let payable = plan.stages.filter { !plan.waivedStages.contains($0.id) }
                    if role == .payment, !payable.isEmpty {
                        LumenPicker(selection: $selectedStage) {
                            Text.shell("No stage").tag(EntityID<PaymentStage>?.none)
                            ForEach(payable) {
                                Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                            }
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

        func save() async -> Bool {
            guard let life, let read = ledger.financialRead, let today = ledger.financialDay(referenceDate)
            else { return false }
            guard let chosen, let event = read.ledger.events.first(where: { $0.id == chosen }),
                let candidate = candidates.first(where: { $0.event == chosen }),
                let money = LocalizedMoneyInput.money(amount, currency: candidate.amount.currency, locale: locale)
            else {
                message = "Enter a valid amount."
                return false
            }
            let instant = ledger.instant(referenceDate)
            let context = NativePlanFundingContext(
                cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID, at: instant)
            do {
                let link = try NativePlanRecords.link(
                    .init(event, amount: money, stage: selectedStage, role: role), plan: plan,
                    plans: life.book?.plans ?? [plan], read: read, context: context)
                message = nil
                let funding = link.command.map { NativePlanFundingPrepared(command: $0, expectedBasis: read.basis) }
                return await life.savePlan(
                    link.plan, replacing: plan, funding: funding, ledger: ledger, at: instant)
            } catch DomainValidationError.outOfRange {
                message = "That is more than the record has left."
                return false
            } catch {
                message = "Enter a valid amount."
                return false
            }
        }
    }

    struct NativePlanStatusSheet: View {
        let plan: NativePlan
        let status: NativePlanStatus
        let figures: NativePlanFigures?
        @Environment(\.nativeLifeSession) var life
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @State var reason = ""
        @State var release = true
        @State var message: LocalizedStringKey?

        var title: String.LocalizationValue {
            switch status {
            case .onHold: "Put on hold"
            case .cancelled: "Cancel plan"
            default: plan.status == .onHold ? "Resume" : "Reopen"
            }
        }

        var held: [Money]? {
            guard let read = ledger.financialRead, let currency = plan.currency ?? figures?.cost.currency,
                let today = ledger.financialDay(referenceDate)
            else { return nil }
            do {
                return try NativePlanFundingPreparation.heldBalances(
                    plan, currency: currency, read: read, cutoff: today)
            } catch { return nil }
        }

        private func draftValues() -> [AnyHashable] {
            [reason, release]
        }

        var body: some View {
            NativePlanEditor(
                draft: draftValues, title: title, message: message, canSave: life?.isSaving == false,
                save: save
            ) {
                Section {
                    TextField(text: $reason) { Text.shell("Reason (optional)").foregroundStyle(Lumen.secondaryInk) }
                        .accessibilityIdentifier("native.plan.status.reason")
                } footer: {
                    if status == .cancelled {
                        Text.shell("Payments and deposits stay on record. Cancelling reverses no charge.")
                    } else if plan.status == .cancelled || plan.status == .completed {
                        Text.shell("Reopening creates no payment and sets aside no money.")
                    }
                }
                if status == .cancelled, let held, !held.isEmpty {
                    Section {
                        Toggle(isOn: $release) {
                            LabeledContent {
                                ForEach(held, id: \.currency.code) { NativePlanAmount(value: $0) }
                            } label: {
                                Text.shell("Free up money set aside")
                            }
                        }
                        .accessibilityIdentifier("native.plan.status.release")
                    }
                }
            }
        }

        func save() async -> Bool {
            guard let life else { return false }
            let note = reason.trimmingCharacters(in: .whitespacesAndNewlines)
            guard note.count <= 200 else {
                message = "Enter a reason of up to 200 characters."
                return false
            }
            message = nil
            let instant = ledger.instant(referenceDate)
            let next: NativePlan
            do {
                next = try NativePlanLifecycle.transition(
                    plan, to: status, reason: note.isEmpty ? nil : note, at: instant)
            } catch { return false }
            var funding: NativePlanFundingPrepared?
            if status == .cancelled, release, let held, !held.isEmpty {
                guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate)
                else { return false }
                let context = NativePlanFundingContext(
                    cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID,
                    at: instant)
                do {
                    funding = try NativePlanFundingPreparation.releaseBalances(
                        plan, amounts: held, read: read, context: context)
                } catch { return false }
            }
            return await life.savePlan(next, replacing: plan, funding: funding, ledger: ledger, at: instant)
        }
    }
#endif
