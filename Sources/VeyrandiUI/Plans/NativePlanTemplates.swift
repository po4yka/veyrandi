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
                $0.name.caseKey == name.trimmingCharacters(in: .whitespaces).caseKey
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
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.amountsHidden) private var hidden
        @ScaledMetric(relativeTo: .body) private var markWidth = NativePlanThreadFigure.row
        @State private var deleting: NativePlanTemplate?
        @State private var naming: NativePlan?
        @State private var retry: NativeLifeRetry?

        var body: some View {
            NavigationStack {
                LumenList {
                    if templates.isEmpty {
                        Text.shell("No templates yet").accessibilityIdentifier("native.plans.templates.none")
                            .lumenOpenRows()
                        if writable, !plans.isEmpty { sources }
                    }
                    ForEach(templates) { template in
                        NavigationLink {
                            summary(template)
                        } label: {
                            stencil(template.name, kind: template.kind)
                        }
                        .accessibilityIdentifier("native.plans.template.\(template.name)")
                    }
                }
                .lumenSheetTitle("Templates")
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
                .sheet(item: $naming) { NativePlanTemplateNameSheet(plan: $0) }
            }
        }

        private var sources: some View {
            Section {
                ForEach(plans) { plan in
                    Button {
                        naming = plan
                    } label: {
                        stencil(plan.name, kind: plan.kind)
                    }
                    .disabled(life?.isSaving != false)
                    .accessibilityIdentifier("native.plans.templates.source.\(plan.name)")
                }
            } header: {
                Text.shell("Save as template")
            }
        }

        private func stencil(_ name: String, kind: PlanKind) -> some View {
            HStack(spacing: 12) {
                if !textSize.isAccessibilitySize {
                    NativePlanThread(route: .init(kind), origin: 12, end: 12, width: markWidth, lit: 0, stencil: true)
                        .frame(width: markWidth, height: 24)
                }
                Text(verbatim: NativeNameMask.name(name, hidden: hidden))
            }
        }

        private var plans: [NativePlan] { (life?.book?.plans ?? []).filter { !$0.archived } }

        private var templates: [NativePlanTemplate] { life?.book?.planTemplates ?? [] }

        private var deletingShown: Binding<Bool> {
            Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })
        }

        private func summary(_ template: NativePlanTemplate) -> some View {
            LumenList {
                facts(template)
                actions(template)
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(template.name, hidden: hidden)))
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
                        let name = NativeNameMask.name(cost.name, hidden: hidden)
                        Text(verbatim: cost.quantity > 1 ? "\(name) × \(cost.quantity)" : name)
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
                if let note = NativeNameMask.note(template.note, hidden: hidden) { Text(verbatim: note) }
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
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plans.template.use").nativeWriteControl()
                Button(role: .destructive) {
                    deleting = template
                } label: {
                    Text.shell("Delete template")
                }
                .buttonStyle(.actionCapsule)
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
