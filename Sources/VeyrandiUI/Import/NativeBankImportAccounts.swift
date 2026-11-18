#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One block for each Account value that matches no open account: create it, import into the target, or skip.
    struct NativeBankImportAccounts: View {
        @Bindable var session: NativeBankImportSession
        let plans: [NativeImportAccountPlan]

        var body: some View {
            ForEach(plans) { plan in
                Section {
                    Picker(selection: edit(plan, \.choice)) {
                        Text.shell("Create account").tag(NativeImportAccountChoice.create)
                        if session.settings.target != nil {
                            Text.shell("Import into the target account").tag(NativeImportAccountChoice.target)
                        }
                        Text.shell("Skip these rows").tag(NativeImportAccountChoice.skip)
                    } label: {
                        Text(verbatim: plan.sourceName)
                    }
                    .accessibilityIdentifier("native.import.plan.\(plan.key)")
                    if plan.choice == .create {
                        TextField(text: edit(plan, \.name)) { Text.shell("Account name") }
                            .accessibilityIdentifier("native.import.plan.name.\(plan.key)")
                        Picker(selection: edit(plan, \.type)) {
                            ForEach(AccountType.allCases, id: \.self) { type in
                                Text.shell(LocalizedStringKey(type.rawValue.capitalized)).tag(type)
                            }
                        } label: {
                            Text.shell("Account type")
                        }
                        LabeledContent {
                            Text(verbatim: plan.currency?.code ?? "")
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
                get: {
                    let current =
                        session.settings.accountEdits[plan.key]
                        ?? .init(name: plan.name, type: plan.type, choice: plan.choice)
                    return current[keyPath: path]
                },
                set: { value in
                    var current =
                        session.settings.accountEdits[plan.key]
                        ?? .init(name: plan.name, type: plan.type, choice: plan.choice)
                    current[keyPath: path] = value
                    session.settings.accountEdits[plan.key] = current
                })
        }
    }

    /// The groups and categories that the import creates. Existing categories keep their group.
    struct NativeBankImportCatalog: View {
        let preview: NativeImportPreview
        @Environment(\.locale) private var locale

        var body: some View {
            if !preview.createdCategories.isEmpty || !preview.keptCategories.isEmpty {
                Section {
                    if !preview.createdGroups.isEmpty {
                        LabeledContent {
                            Text(preview.createdGroups, format: .list(type: .and))
                        } label: {
                            Text.shell("New groups")
                        }
                    }
                    ForEach(preview.createdCategories) { plan in
                        LabeledContent {
                            Text(verbatim: plan.group ?? "")
                        } label: {
                            Text(verbatim: plan.name)
                        }
                    }
                } header: {
                    Text.shell("New categories")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if !preview.keptCategories.isEmpty {
                            Text.shell("Groups apply to new categories only.")
                        }
                        // A category name is unique, so one name under two groups makes one category.
                        ForEach(preview.createdCategories.filter { !$0.otherGroups.isEmpty }) { plan in
                            let groups = plan.otherGroups.formatted(.list(type: .and).locale(locale))
                            Text.shell("The file also names \(plan.name) under \(groups). It becomes one category.")
                        }
                    }
                }
            }
        }
    }
#endif
