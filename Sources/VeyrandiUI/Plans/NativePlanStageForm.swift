#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanStageForm: View {
        let plan: NativePlan
        let stage: NativePlanStage?
        let deposit: Bool
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var name: String
        @State private var kind: NativePlanStageKind
        @State private var amount: String
        @State private var currency: Currency?
        @State private var due: FinancialDate?
        @State private var refundable: Bool
        @State private var booked: Bool
        @State private var note: String
        @State private var message: LocalizedStringKey?
        @State private var removing = false

        init(plan: NativePlan, stage: NativePlanStage?, deposit: Bool, locale: Locale) {
            self.plan = plan
            self.stage = stage
            self.deposit = deposit
            _name = State(initialValue: stage?.name ?? "")
            _kind = State(initialValue: stage?.kind ?? (deposit ? .deposit : .payment))
            _amount = State(initialValue: stage.map { NativePlanText.input($0.amount, locale: locale) } ?? "")
            _currency = State(
                initialValue: stage?.amount.currency ?? plan.stages.first?.amount.currency ?? plan.currency)
            _due = State(initialValue: stage?.dueDate)
            _refundable = State(initialValue: stage?.refundable ?? deposit)
            _booked = State(initialValue: stage?.bookingNote != nil)
            _note = State(initialValue: stage?.bookingNote ?? "")
        }

        private var hasPayments: Bool { plan.payments.contains { $0.stage == stage?.id && stage != nil } }

        private var dated: Binding<Bool> {
            Binding(
                get: { due != nil },
                set: { due = $0 ? ledger.financialDay(referenceDate) : nil })
        }

        private var dueDay: Binding<Date> {
            Binding(
                get: { due.flatMap(NativeFinancialDay.display) ?? ledger.now() },
                set: { due = NativeFinancialDay.from($0) })
        }

        private func draftValues() -> [AnyHashable] {
            [name, kind, amount, currency as AnyHashable, due as AnyHashable, refundable, booked, note]
        }

        var body: some View {
            NativePlanEditor(
                draft: draftValues,
                title: stage == nil ? (deposit ? "Add a deposit" : "Add a payment stage") : "Edit stage",
                message: message,
                canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty && !amount.isEmpty
                    && life?.isSaving == false,
                save: save
            ) {
                detailsSection
                optionsSection
                removeSection
            }
        }

        @ViewBuilder private var detailsSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.plan.stage.name")
                LumenPicker(selection: $kind) {
                    ForEach(NativePlanStageKind.allCases, id: \.self) {
                        Text.shell(LocalizedStringKey(NativePlanText.stageKind($0))).tag($0)
                    }
                } label: {
                    Text.shell("Stage type")
                }
                NativeLifeAmountField(title: "Amount", text: $amount, identifier: "native.plan.stage.amount")
                if plan.stages.isEmpty || plan.stages == [stage].compactMap({ $0 }) {
                    NativePlanCurrencyPicker(selection: $currency, extra: currency) { amount = "" }
                }
                Toggle(isOn: dated) { Text.shell("Due date") }
                    .disabled(hasPayments)
                    .accessibilityIdentifier("native.plan.stage.dated")
                if due != nil {
                    DatePicker(selection: dueDay, displayedComponents: .date) { Text.shell("Date") }
                        .disabled(hasPayments)
                }
            }
        }

        @ViewBuilder private var optionsSection: some View {
            Section {
                Toggle(isOn: $refundable) { Text.shell("Refundable") }
                    .accessibilityIdentifier("native.plan.stage.refundable")
                Toggle(isOn: $booked) { Text.shell("Booked") }
                    .accessibilityIdentifier("native.plan.stage.booked")
                if booked {
                    TextField(text: $note) { Text.shell("Booking note").foregroundStyle(Lumen.secondaryInk) }
                        .accessibilityIdentifier("native.plan.stage.note")
                }
            } footer: {
                Text.shell("A refundable deposit counts as cash out, not as spending. Booked does not mean paid.")
            }
        }

        @ViewBuilder private var removeSection: some View {
            if stage != nil, !hasPayments {
                Section {
                    Button(role: .destructive) {
                        removing = true
                    } label: {
                        Text.shell("Remove stage")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.stage.remove")
                }
                .confirmationDialog(Text.shell("Remove stage"), isPresented: $removing) {
                    Button(role: .destructive) {
                        Task { await remove() }
                    } label: {
                        Text.shell("Remove stage")
                    }
                }
            }
        }

        private func save() async -> Bool {
            guard let life else { return false }
            guard let trimmed = NativeLifeFormat.name(name) else {
                message = "Enter a name of up to 80 characters."
                return false
            }
            let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !booked || !trimmedNote.isEmpty else {
                message = "Enter a booking note."
                return false
            }
            guard let currency, let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale),
                money.amount > .zero
            else {
                message = "Enter a valid amount."
                return false
            }
            message = nil
            let next = NativePlanStage(
                id: stage?.id ?? .init(), name: trimmed, kind: kind, amount: money, dueDate: due,
                refundable: refundable, bookingNote: booked ? trimmedNote : nil)
            return await life.updatePlan(plan.id, at: ledger.now()) { plan in
                if let index = plan.stages.firstIndex(where: { $0.id == next.id }) {
                    plan.stages[index] = next
                } else {
                    plan.stages.append(next)
                }
            }
        }

        private func remove() async {
            guard let life, let id = stage?.id else { return }
            let removed = await life.updatePlan(plan.id, at: ledger.now()) { plan in
                plan.stages.removeAll { $0.id == id }
                plan.waivedStages.remove(id)
                for index in plan.scenarios.indices { plan.scenarios[index].stageDates[id] = nil }
            }
            if removed { dismiss() } else { message = "Could not save" }
        }
    }
#endif
