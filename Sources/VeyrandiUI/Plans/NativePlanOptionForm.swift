#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanOptionForm: View {
        let plan: NativePlan
        let option: NativePlanOption?
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var name: String
        @State private var message: LocalizedStringKey?
        @State private var addingCost: NativePlanCost??
        @State private var removing = false

        init(plan: NativePlan, option: NativePlanOption?) {
            self.plan = plan
            self.option = option
            _name = State(initialValue: option?.name ?? "")
        }

        private var current: NativePlanOption? {
            life?.book?.plans.first { $0.id == plan.id }?.options.first { $0.id == option?.id }
        }

        private func draftValues() -> [AnyHashable] {
            [name]
        }

        var body: some View {
            NativePlanEditor(
                draft: draftValues,
                title: option == nil ? "Add an option" : "Edit option", message: message,
                canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty && life?.isSaving == false, save: save
            ) {
                nameSection
                currentSections
            }
            .sheet(
                isPresented: Binding(get: { addingCost != nil }, set: { if !$0 { addingCost = nil } })
            ) {
                NativePlanCostForm(
                    plan: plan, cost: addingCost.flatMap { $0 }, option: option?.id, locale: locale)
            }
        }

        @ViewBuilder private var nameSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.plan.option.name")
            }
        }

        @ViewBuilder private var currentSections: some View {
            if let current {
                Section {
                    ForEach(current.costs) { cost in
                        Button {
                            addingCost = .some(cost)
                        } label: {
                            LabeledContent {
                                if let price = cost.price {
                                    NativePlanAmount(value: price)
                                } else {
                                    Text.shell("Price not set")
                                }
                            } label: {
                                Text(verbatim: NativeNameMask.name(cost.name, hidden: hidden))
                                Text.shell(LocalizedStringKey(NativePlanText.frequency(cost.frequency)))
                            }
                        }
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("native.plan.option.cost.\(cost.name)")
                    }
                    Button {
                        addingCost = .some(nil)
                    } label: {
                        Text.shell("Add a cost")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.option.cost.add")
                } header: {
                    Text.shell("Costs")
                }
                Section {
                    Button(role: .destructive) {
                        removing = true
                    } label: {
                        Text.shell("Remove option")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.option.remove")
                    .disabled(life?.isSaving != false)
                }
                .confirmationDialog(Text.shell("Remove option"), isPresented: $removing) {
                    Button(role: .destructive) {
                        Task { await remove() }
                    } label: {
                        Text.shell("Remove option")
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
            message = nil
            let id = option?.id
            return await life.updatePlan(plan.id, at: ledger.now()) { plan in
                if let id {
                    if let index = plan.options.firstIndex(where: { $0.id == id }) {
                        plan.options[index].name = trimmed
                    }
                } else {
                    plan.options.append(.init(name: trimmed))
                }
            }
        }

        private func remove() async {
            guard let life, let id = option?.id else { return }
            let removed = await life.updatePlan(plan.id, at: ledger.now()) { plan in
                plan.options.removeAll { $0.id == id }
                if plan.selectedOption == id { plan.selectedOption = nil }
                for index in plan.scenarios.indices where plan.scenarios[index].option == id {
                    plan.scenarios[index].option = nil
                }
            }
            if removed { dismiss() } else { message = "Could not save" }
        }
    }
#endif
