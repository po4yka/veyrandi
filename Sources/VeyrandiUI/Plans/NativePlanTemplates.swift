#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanTemplateNameSheet: View {
        let plan: NativePlan
        @Environment(\.nativeLifeSession) private var life
        @State private var name: String
        @State private var message: LocalizedStringKey?

        init(plan: NativePlan) {
            self.plan = plan
            _name = State(initialValue: plan.name)
        }

        private func draftValues() -> [AnyHashable] {
            [name]
        }

        var body: some View {
            NativePlanEditor(
                draft: draftValues,
                title: "Save as template", message: message,
                canSave: !name.trimmingCharacters(in: .whitespaces).isEmpty, save: save
            ) {
                Section {
                    TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                        .accessibilityIdentifier("native.plan.template.name")
                } footer: {
                    Text.shell("Dates, links, money set aside and history are not saved in a template.")
                }
            }
        }

        private func save() async -> Bool {
            guard let life else { return false }
            if life.book?.planTemplates.contains(where: {
                $0.name.lowercased() == name.trimmingCharacters(in: .whitespaces).lowercased()
            }) == true {
                message = "A template with this name exists."
                return false
            }
            message = nil
            let plan = plan
            let name = name
            return await life.update { try NativePlanTemplates.save(plan, name: name, in: &$0) }
        }
    }

    struct NativePlanTemplatesSheet: View {
        let use: (NativePlan) -> Void
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var deleting: NativePlanTemplate?
        @State private var retry: NativeLifeRetry?

        var body: some View {
            NavigationStack {
                LumenList {
                    if templates.isEmpty {
                        Text.shell("No templates yet").accessibilityIdentifier("native.plans.templates.none")
                    }
                    ForEach(templates) { template in
                        NavigationLink {
                            summary(template)
                        } label: {
                            Text(verbatim: template.name)
                        }
                        .accessibilityIdentifier("native.plans.template.\(template.name)")
                    }
                }
                .navigationTitle(Text.shell("Templates"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                    }
                }
                .confirmationDialog(
                    Text.shell("Delete this template?"), isPresented: deletingShown, presenting: deleting
                ) { template in
                    Button(role: .destructive) {
                        Task { await delete(template) }
                    } label: {
                        Text.shell("Delete template")
                    }
                }
                .nativeLifeWriteFailure($retry, session: life)
            }
        }

        private var templates: [NativePlanTemplate] { life?.book?.planTemplates ?? [] }

        private var deletingShown: Binding<Bool> {
            Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })
        }

        private func summary(_ template: NativePlanTemplate) -> some View {
            LumenList {
                facts(template)
                actions(template)
            }
            .navigationTitle(Text(verbatim: template.name))
        }

        private func facts(_ template: NativePlanTemplate) -> some View {
            Section {
                LabeledContent {
                    Text.shell(LocalizedStringKey(NativePlanText.kind(template.kind))).foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Plan type")
                }
                ForEach(template.costs) { cost in
                    LabeledContent {
                        if let price = cost.price {
                            NativePlanAmount(value: price)
                        } else {
                            Text.shell("Price not set")
                        }
                    } label: {
                        Text(verbatim: cost.quantity > 1 ? "\(cost.name) × \(cost.quantity)" : cost.name)
                    }
                }
                if let estimate = template.estimate {
                    LabeledContent {
                        NativePlanAmount(value: estimate)
                    } label: {
                        Text.shell("Estimate")
                    }
                }
                LabeledContent {
                    Text.shell(LocalizedStringKey(NativePlanText.priority(template.priority))).foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Priority")
                }
                if let note = template.note { Text(verbatim: note) }
            }
        }

        private func actions(_ template: NativePlanTemplate) -> some View {
            Section {
                Button {
                    if let plan = NativePlanTemplates.created(from: template, at: ledger.now()) {
                        dismiss()
                        use(plan)
                    }
                } label: {
                    Text.shell("Use")
                }
                .accessibilityIdentifier("native.plans.template.use").nativeWriteControl()
                Button(role: .destructive) {
                    deleting = template
                } label: {
                    Text.shell("Delete template")
                }
                .disabled(life?.isSaving != false)
                .accessibilityIdentifier("native.plans.template.delete").nativeWriteControl()
            }
        }

        private func delete(_ template: NativePlanTemplate) async {
            guard let life else { return }
            let id = template.id
            retry = await life.write { $0.planTemplates.removeAll { $0.id == id } }
        }
    }
#endif
