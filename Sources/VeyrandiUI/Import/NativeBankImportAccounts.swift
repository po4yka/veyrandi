#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBankImportAccounts: View {
        @Bindable var session: NativeBankImportSession
        let plans: [NativeImportAccountPlan]

        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            ForEach(plans) { plan in
                Section {
                    LumenPicker(selection: edit(plan, \.choice)) {
                        Text.shell("Create account").tag(NativeImportAccountChoice.create)
                        if session.settings.target != nil {
                            Text.shell("Import into the target account").tag(NativeImportAccountChoice.target)
                        }
                        Text.shell("Skip these rows").tag(NativeImportAccountChoice.skip)
                    } label: {
                        Text(verbatim: NativeNameMask.name(plan.sourceName, hidden: hidden))
                    }
                    .accessibilityIdentifier("native.import.plan.\(plan.key)")
                    if plan.choice == .create {
                        TextField(text: edit(plan, \.name)) {
                            Text.shell("Account name").foregroundStyle(Lumen.secondaryInk)
                        }
                        .accessibilityIdentifier("native.import.plan.name.\(plan.key)")
                        LumenPicker(selection: edit(plan, \.type)) {
                            ForEach(AccountType.allCases, id: \.self) { type in
                                Text.shell(LocalizedStringKey(type.titleKey)).tag(type)
                            }
                        } label: {
                            Text.shell("Account type")
                        }
                        LabeledContent {
                            Text(verbatim: plan.currency?.code ?? "").foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Currency")
                        }
                    }
                } header: {
                    Text.shell("New account")
                } footer: {
                    footer(plan)
                }
            }
        }

        @ViewBuilder private func footer(_ plan: NativeImportAccountPlan) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell("\(plan.rowCount) records")
                if plan.choice == .create {
                    if !plan.nameIsValid {
                        Text.shell("Use another name. It is empty, longer than 40 characters, or already used.")
                    }
                    if !plan.typeRecognized {
                        Text.shell("Type not recognised. Check it.")
                    }
                    if plan.currency == nil {
                        Text.shell("Choose a currency column or the currency of rows without a currency.")
                    }
                }
            }
        }

        private func edit<Value>(
            _ plan: NativeImportAccountPlan, _ path: WritableKeyPath<NativeImportAccountEdit, Value>
        ) -> Binding<Value> {
            Binding(
                get: { session.accountEdit(for: plan)[keyPath: path] },
                set: { value in session.editAccount(plan) { $0[keyPath: path] = value } })
        }
    }

    struct NativeBankImportCatalog: View {
        let preview: NativeImportPreview
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !preview.createdCategories.isEmpty || !preview.keptCategories.isEmpty {
                Section {
                    if !preview.createdGroups.isEmpty {
                        LabeledContent {
                            Text(
                                preview.createdGroups.map { NativeNameMask.name($0, hidden: hidden) },
                                format: .list(type: .and)
                            ).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("New groups")
                        }
                    }
                    ForEach(preview.createdCategories) { plan in
                        LabeledContent {
                            Text(verbatim: NativeNameMask.name(plan.group ?? "", hidden: hidden)).foregroundStyle(
                                Lumen.secondaryInk)
                        } label: {
                            Text(verbatim: NativeNameMask.name(plan.name, hidden: hidden))
                        }
                    }
                } header: {
                    Text.shell("New categories")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if !preview.keptCategories.isEmpty {
                            Text.shell("Groups apply to new categories only.")
                        }
                        ForEach(preview.createdCategories.filter { !$0.otherGroups.isEmpty }) { plan in
                            let name = NativeNameMask.name(plan.name, hidden: hidden)
                            let groups = plan.otherGroups.map { NativeNameMask.name($0, hidden: hidden) }
                                .formatted(.list(type: .and).locale(locale))
                            Text.shell("The file also names \(name) under \(groups). It becomes one category.")
                        }
                    }
                }
            }
        }
    }
#endif
