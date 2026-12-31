#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBudgetEnvelopeSection: View {
        @Binding var envelopes: [NativeBudgetEnvelopeInput]
        @Binding var texts: [EntityID<BudgetRule>: String]
        var focused: FocusState<String?>.Binding
        @Binding var typedFields: Set<String>
        var reasons: [EntityID<BudgetRule>: String] = [:]
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Binding var choosing: Bool
        @State private var removing: NativeBudgetEnvelopeInput?
        @AccessibilityFocusState private var spoken: String?

        static func rowID(_ category: EntityID<VeyrandiCore.Category>) -> String {
            "native.budget.envelope." + category.rawValue.uuidString
        }

        static func fieldID(_ category: EntityID<VeyrandiCore.Category>) -> String { rowID(category) + ".limit" }

        var body: some View {
            Section {
                ForEach(envelopes, id: \.ruleID) { envelope in row(envelope) }
                Button {
                    choosing = true
                } label: {
                    Label {
                        Text.shell("Add an envelope")
                    } icon: {
                        Image(systemName: "plus")
                    }
                }
                .accessibilityFocused($spoken, equals: "native.budget.envelope.add")
                .accessibilityIdentifier("native.budget.envelope.add").nativeWriteControl()
            } header: {
                Text.shell("Envelopes")
            }
        }

        private func row(_ envelope: NativeBudgetEnvelopeInput) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                limitRow(envelope)
                if let reason = reasons[envelope.ruleID] {
                    Text(verbatim: reason).font(Font.allo(.footnote))
                        .foregroundStyle(Color("OverviewNegative", bundle: .presentation))
                        .accessibilityIdentifier(Self.rowID(envelope.categoryID) + ".reason")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityFocused($spoken, equals: Self.rowID(envelope.categoryID))
            .accessibilityIdentifier(Self.rowID(envelope.categoryID))
        }

        private func limitRow(_ envelope: NativeBudgetEnvelopeInput) -> some View {
            HStack {
                NativeBudgetMoneyField(
                    label: Text(verbatim: name(envelope.categoryID)),
                    text: Binding(
                        get: { texts[envelope.ruleID] ?? "" }, set: { texts[envelope.ruleID] = $0 }),
                    identifier: Self.fieldID(envelope.categoryID), focused: focused, typedFields: $typedFields)
                Button(role: .destructive) {
                    removing = envelope
                } label: {
                    Image(systemName: "minus.circle").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text.shell("Remove \(name(envelope.categoryID)) envelope"))
                .accessibilityIdentifier(Self.rowID(envelope.categoryID) + ".remove")
                .confirmationDialog(
                    Text.shell("Remove this envelope?"),
                    isPresented: Binding(
                        get: { removing == envelope }, set: { if !$0, removing == envelope { removing = nil } }),
                    titleVisibility: .visible
                ) {
                    Button(role: .destructive) {
                        remove(envelope)
                    } label: {
                        Text.shell("Remove envelope")
                    }
                    .accessibilityIdentifier("native.budget.envelope.remove.confirm")
                    Button(role: .cancel) {
                    } label: {
                        Text.shell("Cancel")
                    }
                } message: {
                    Text.shell("The limit is removed. Your records and categories stay.")
                }
            }
        }

        private func name(_ category: EntityID<VeyrandiCore.Category>) -> String {
            let name =
                ledger.book?.catalog.categories.first { $0.id == category }?.name
                ?? envelopes.first { $0.categoryID == category }?.newCategoryName ?? ""
            return NativeNameMask.name(name, hidden: hidden)
        }

        private func remove(_ envelope: NativeBudgetEnvelopeInput) {
            guard let index = envelopes.firstIndex(of: envelope) else { return }
            envelopes.remove(at: index); texts[envelope.ruleID] = nil
            typedFields.remove(Self.fieldID(envelope.categoryID))
            if focused.wrappedValue == Self.fieldID(envelope.categoryID) { focused.wrappedValue = nil }
            let next = index < envelopes.count ? envelopes[index] : envelopes.last
            spoken = next.map { Self.rowID($0.categoryID) } ?? "native.budget.envelope.add"
        }
    }

    struct NativeBudgetEnvelopeChooser: ViewModifier {
        @Binding var choosing: Bool
        @Binding var envelopes: [NativeBudgetEnvelopeInput]
        @Binding var texts: [EntityID<BudgetRule>: String]
        var focused: FocusState<String?>.Binding
        @Environment(NativeLedgerSession.self) private var ledger

        func body(content: Content) -> some View {
            content.sheet(isPresented: $choosing) {
                NativeBudgetEnvelopeCategoryPicker(options: available, taken: takenNames) {
                    add($0)
                } create: {
                    addTyped($0)
                }
            }
        }

        private var available: [NativeBudgetEnvelopeCategories.Option] {
            guard let read = ledger.financialRead else { return [] }
            return NativeBudgetEnvelopeCategories.available(read: read, excluding: Set(envelopes.map(\.categoryID)))
        }

        private var takenNames: Set<String> {
            let saved = ledger.book?.catalog.categories.filter { $0.metadata.state.isActive }.map(\.name) ?? []
            return Set((saved + envelopes.compactMap(\.newCategoryName)).map { $0.caseKey })
        }

        private func addTyped(_ name: String) {
            let envelope = NativeBudgetEnvelopeInput(categoryID: .init(), newCategoryName: name)
            envelopes.append(envelope); texts[envelope.ruleID] = ""
            focused.wrappedValue = NativeBudgetEnvelopeSection.fieldID(envelope.categoryID)
        }

        private func add(_ category: EntityID<VeyrandiCore.Category>) {
            guard !envelopes.contains(where: { $0.categoryID == category }) else { return }
            let envelope = NativeBudgetEnvelopeInput(categoryID: category)
            envelopes.append(envelope); texts[envelope.ruleID] = ""
            focused.wrappedValue = NativeBudgetEnvelopeSection.fieldID(category)
        }

    }

    struct NativeBudgetEnvelopeCategoryPicker: View {
        let options: [NativeBudgetEnvelopeCategories.Option]
        var taken: Set<String> = []
        let choose: (EntityID<VeyrandiCore.Category>) -> Void
        let create: (String) -> Void
        @Environment(\.dismiss) private var dismiss
        @State private var typed = ""

        private var typedName: String? {
            let name = typed.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, name.count <= 80, !taken.contains(name.caseKey),
                !options.contains(where: { $0.name.caseKey == name.caseKey })
            else { return nil }
            return name
        }

        private static func label(_ name: String) -> some View {
            Label {
                Text(verbatim: name).foregroundStyle(Color.primary)
            } icon: {
                Image(systemName: "circle").foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
            }
        }

        var body: some View {
            NavigationStack {
                LumenList {
                    Section {
                        TextField(text: $typed) { Text.shell("New category").foregroundStyle(Lumen.secondaryInk) }
                            .accessibilityIdentifier("native.budget.envelope.category.new")
                        Button {
                            if let typedName { create(typedName); dismiss() }
                        } label: {
                            Text.shell("Add category")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(typedName == nil)
                        .accessibilityIdentifier("native.budget.envelope.category.create")
                    }
                    if options.isEmpty {
                        Text.shell("All categories have an envelope.")
                            .accessibilityIdentifier("native.budget.envelope.category.empty")
                    }
                    ForEach(options, id: \.id) { option in
                        Button {
                            choose(option.id); dismiss()
                        } label: {
                            Self.label(option.name)
                        }
                        .accessibilityIdentifier("native.budget.envelope.category." + option.id.rawValue.uuidString)
                    }
                }
                .lumenSheetTitle("Choose a category")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
            }
        }
    }
#endif
